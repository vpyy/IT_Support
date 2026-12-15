#Requires -Modules ActiveDirectory
#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Bulk onboarding: creates AD users from a CSV file.

.DESCRIPTION
    For every CSV row (FirstName,LastName,Username,Department,Title):
      - skips the row if the user already exists (duplicate check)
      - creates the user in OU=<Department> with a random temporary password
        and ChangePasswordAtLogon = true
      - adds the user to the security group GG-<Department> (created if missing)
      - creates the department share (NTFS permissions by group)
      - creates a personal home folder (NTFS permissions for the user only)
      - writes logs\onboarding-yyyyMMdd.log (NO passwords in the log)
    Temporary passwords are saved OUTSIDE the repo (default C:\LabSecrets).

.EXAMPLE
    .\New-BulkUsers.ps1
.EXAMPLE
    .\New-BulkUsers.ps1 -CsvPath ..\data\users-test.csv
#>
[CmdletBinding()]
param(
    [string]$CsvPath    = (Join-Path $PSScriptRoot '..\data\users-sample.csv'),
    [string]$LogDir     = (Join-Path $PSScriptRoot '..\logs'),
    [string]$SharesRoot = 'C:\Shares',
    [string]$SecretsDir = 'C:\LabSecrets',
    [string]$FileServer = $env:COMPUTERNAME
)

$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

# ---------- paths and logging ----------
$CsvPath = (Resolve-Path -Path $CsvPath).Path
New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
$LogDir = (Resolve-Path -Path $LogDir).Path
New-Item -ItemType Directory -Path $SecretsDir -Force | Out-Null

$LogFile  = Join-Path $LogDir ('onboarding-{0}.log' -f (Get-Date -Format 'yyyyMMdd'))
$PwdFile  = Join-Path $SecretsDir ('initial-passwords-{0}.csv' -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
$Operator = "$env:USERDOMAIN\$env:USERNAME"

function Write-Log {
    param([string]$Level, [string]$Message)
    $line = '{0} | {1,-5} | {2} | {3}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Level, $Operator, $Message
    Add-Content -Path $LogFile -Value $line -Encoding UTF8
    $color = 'Gray'
    if     ($Level -eq 'OK')    { $color = 'Green' }
    elseif ($Level -eq 'SKIP')  { $color = 'Yellow' }
    elseif ($Level -eq 'ERROR') { $color = 'Red' }
    Write-Host $line -ForegroundColor $color
}

# ---------- helpers ----------
function New-RandomPassword {
    param([int]$Length = 14)
    $upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ'
    $lower = 'abcdefghijkmnopqrstuvwxyz'
    $digit = '23456789'
    $sym   = '!@#$%^&*?'
    $all   = $upper + $lower + $digit + $sym
    $chars = @(
        ($upper.ToCharArray() | Get-Random),
        ($lower.ToCharArray() | Get-Random),
        ($digit.ToCharArray() | Get-Random),
        ($sym.ToCharArray()   | Get-Random)
    )
    $rest = 1..($Length - 4) | ForEach-Object { $all.ToCharArray() | Get-Random }
    $chars += $rest
    return (-join ($chars | Sort-Object { Get-Random }))
}

function Set-FolderAcl {
    # Removes inheritance and applies only the given grants (SIDs are written as *S-1-5-...)
    param([string]$Path, [string[]]$Grants)
    $icaclsArgs = @($Path, '/inheritance:r')
    foreach ($g in $Grants) { $icaclsArgs += '/grant'; $icaclsArgs += $g }
    & icacls.exe @icaclsArgs | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "icacls failed on $Path (exit code $LASTEXITCODE)" }
}

$SidAdmins = '*S-1-5-32-544'   # BUILTIN\Administrators
$SidSystem = '*S-1-5-18'       # SYSTEM
$SidAuth   = '*S-1-5-11'       # Authenticated Users

# ---------- domain info and file shares ----------
$domain   = Get-ADDomain
$domainDN = $domain.DistinguishedName
$upnSuffix = $domain.DNSRoot

$deptRoot = Join-Path $SharesRoot 'Departments'
$homeRoot = Join-Path $SharesRoot 'Home'
foreach ($p in @($SharesRoot, $deptRoot, $homeRoot)) {
    New-Item -ItemType Directory -Path $p -Force | Out-Null
}
if (-not (Get-SmbShare -Name 'Home' -ErrorAction SilentlyContinue)) {
    New-SmbShare -Name 'Home' -Path $homeRoot -FullAccess 'Everyone' | Out-Null
}
# Home root: users can only traverse; each user folder has its own ACL
Set-FolderAcl -Path $homeRoot -Grants @("${SidAdmins}:(OI)(CI)F", "${SidSystem}:(OI)(CI)F", "${SidAuth}:(RX)")

# ---------- department preparation (OU check, group, share) ----------
$deptCache = @{}

function Initialize-Department {
    param([string]$Dept)
    if ($deptCache.ContainsKey($Dept)) { return $deptCache[$Dept] }

    $ouDN = "OU=$Dept,$domainDN"
    try {
        $null = Get-ADOrganizationalUnit -Identity $ouDN
    }
    catch {
        Write-Log 'ERROR' "OU not found: $ouDN"
        $deptCache[$Dept] = $null
        return $null
    }

    $groupName = "GG-$Dept"
    if (-not (Get-ADGroup -Filter "SamAccountName -eq '$groupName'")) {
        New-ADGroup -Name $groupName -SamAccountName $groupName -GroupScope Global `
            -GroupCategory Security -Path $ouDN -Description "Department group - $Dept"
        Write-Log 'OK' "Created group $groupName in $ouDN"
    }
    $groupSid = (Get-ADGroup -Identity $groupName).SID.Value

    $path = Join-Path $deptRoot $Dept
    New-Item -ItemType Directory -Path $path -Force | Out-Null
    if (-not (Get-SmbShare -Name $Dept -ErrorAction SilentlyContinue)) {
        New-SmbShare -Name $Dept -Path $path -FullAccess 'Everyone' | Out-Null
        Write-Log 'OK' "Created share \\$FileServer\$Dept -> $path"
    }
    Set-FolderAcl -Path $path -Grants @("${SidAdmins}:(OI)(CI)F", "${SidSystem}:(OI)(CI)F", "*${groupSid}:(OI)(CI)M")

    $info = [pscustomobject]@{ OU = $ouDN; Group = $groupName }
    $deptCache[$Dept] = $info
    return $info
}

# ---------- read and validate CSV ----------
$rows = @(Import-Csv -Path $CsvPath)
if ($rows.Count -eq 0) { throw "CSV is empty: $CsvPath" }
$required = 'FirstName', 'LastName', 'Username', 'Department', 'Title'
$present  = $rows[0].PSObject.Properties.Name
$missing  = @($required | Where-Object { $present -notcontains $_ })
if ($missing.Count -gt 0) { throw "CSV is missing columns: $($missing -join ', ')" }

# ---------- main loop ----------
Write-Log 'INFO' "START onboarding | csv=$CsvPath | rows=$($rows.Count)"
$created = 0; $skipped = 0; $failed = 0
$pwList = New-Object System.Collections.Generic.List[object]

foreach ($r in $rows) {
    $sam = ("$($r.Username)").Trim().ToLower()
    try {
        $first = ("$($r.FirstName)").Trim()
        $last  = ("$($r.LastName)").Trim()
        $dept  = ("$($r.Department)").Trim()
        $title = ("$($r.Title)").Trim()

        if (-not ($sam -and $first -and $last -and $dept)) { throw 'Row has an empty required field' }
        if ($sam.Length -gt 20) { throw "Username longer than 20 characters: $sam" }

        # duplicate check
        if (Get-ADUser -Filter "SamAccountName -eq '$sam'") {
            Write-Log 'SKIP' "$sam already exists"
            $skipped++
            continue
        }

        $dinfo = Initialize-Department -Dept $dept
        if (-not $dinfo) { throw "Department/OU '$dept' is not available" }

        $plain  = New-RandomPassword
        $secure = ConvertTo-SecureString $plain -AsPlainText -Force
        $display = "$first $last"

        New-ADUser -Name $display -GivenName $first -Surname $last -DisplayName $display `
            -SamAccountName $sam -UserPrincipalName "$sam@$upnSuffix" `
            -Title $title -Department $dept `
            -Description ("Bulk-onboarded {0}" -f (Get-Date -Format 'yyyy-MM-dd')) `
            -Path $dinfo.OU -AccountPassword $secure -Enabled $true -ChangePasswordAtLogon $true `
            -HomeDrive 'H:' -HomeDirectory "\\$FileServer\Home\$sam"
        $pwList.Add([pscustomobject]@{ Username = $sam; TempPassword = $plain })

        Add-ADGroupMember -Identity $dinfo.Group -Members $sam

        $u = Get-ADUser -Identity $sam
        $userFolder = Join-Path $homeRoot $sam
        New-Item -ItemType Directory -Path $userFolder -Force | Out-Null
        Set-FolderAcl -Path $userFolder -Grants @("${SidAdmins}:(OI)(CI)F", "${SidSystem}:(OI)(CI)F", "*$($u.SID.Value):(OI)(CI)M")

        Write-Log 'OK' "CREATED $sam | OU=$($dinfo.OU) | group=$($dinfo.Group) | home=$userFolder"
        $created++
    }
    catch {
        Write-Log 'ERROR' "$sam | $($_.Exception.Message)"
        $failed++
    }
}

# ---------- save temporary passwords outside the repo ----------
if ($pwList.Count -gt 0) {
    $pwList | Export-Csv -Path $PwdFile -NoTypeInformation -Encoding UTF8
    & icacls.exe $PwdFile /inheritance:r /grant "${SidAdmins}:F" | Out-Null
    Write-Host "Temporary passwords saved to: $PwdFile (do NOT commit this file)" -ForegroundColor Cyan
}

Write-Log 'INFO' "SUMMARY created=$created skipped=$skipped failed=$failed"
Write-Host "`nDone. Log file: $LogFile" -ForegroundColor Cyan
