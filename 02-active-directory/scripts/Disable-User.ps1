#Requires -Modules ActiveDirectory
#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Offboarding: disable accounts, remove group memberships, move to OU=Disabled-Users.

.DESCRIPTION
    For every username:
      1. removes the user from all groups (Domain Users stays as the primary group)
      2. writes date, operator, requester and reason into the Description attribute
      3. disables the account (Disable-ADAccount)
      4. moves the account to OU=Disabled-Users
      5. logs everything to logs\offboarding-yyyyMMdd.log
    Accounts are disabled, not deleted, so data and SIDs are preserved.
    The user's home folder is NOT deleted.

.EXAMPLE
    .\Disable-User.ps1 -Username an.nguyen,linh.le -RequestedBy "HR - Ms. A" -Reason "Resigned"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string[]]$Username,
    [Parameter(Mandatory)][string]$RequestedBy,
    [string]$Reason = 'Offboarding',
    [string]$LogDir = (Join-Path $PSScriptRoot '..\logs')
)

$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
$LogDir   = (Resolve-Path -Path $LogDir).Path
$LogFile  = Join-Path $LogDir ('offboarding-{0}.log' -f (Get-Date -Format 'yyyyMMdd'))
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

$domainDN   = (Get-ADDomain).DistinguishedName
$disabledOU = "OU=Disabled-Users,$domainDN"
$protected  = 'administrator', 'guest', 'krbtgt'

try { $null = Get-ADOrganizationalUnit -Identity $disabledOU }
catch { throw "OU not found: $disabledOU. Create it first." }

Write-Log 'INFO' "START offboarding | users=$($Username -join ',') | requestedBy=$RequestedBy | reason=$Reason"
$done = 0; $skipped = 0; $failed = 0

foreach ($name in $Username) {
    $sam = ("$name").Trim().ToLower()
    try {
        if ($protected -contains $sam) { throw "Refusing to disable protected account '$sam'" }

        $u = Get-ADUser -Filter "SamAccountName -eq '$sam'" -Properties MemberOf, Enabled
        if (-not $u) { throw 'User not found' }

        if ((-not $u.Enabled) -and ($u.DistinguishedName -like "*,$disabledOU")) {
            Write-Log 'SKIP' "$sam is already offboarded"
            $skipped++
            continue
        }

        $oldOU = ($u.DistinguishedName -split ',', 2)[1]

        # 1. remove from groups
        $removed = @()
        foreach ($groupDN in $u.MemberOf) {
            $g = Get-ADGroup -Identity $groupDN
            Remove-ADGroupMember -Identity $g -Members $u -Confirm:$false
            $removed += $g.SamAccountName
        }

        # 2. note in Description
        $note = 'Disabled {0} by {1}; requested by {2}; reason: {3}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm'), $Operator, $RequestedBy, $Reason
        Set-ADUser -Identity $u.DistinguishedName -Description $note

        # 3. disable
        Disable-ADAccount -Identity $u.DistinguishedName

        # 4. move (last, because the DN changes)
        Move-ADObject -Identity $u.DistinguishedName -TargetPath $disabledOU

        Write-Log 'OK' "OFFBOARDED $sam | from=$oldOU | groups removed=$($removed -join ',') | requestedBy=$RequestedBy"
        $done++
    }
    catch {
        Write-Log 'ERROR' "$sam | $($_.Exception.Message)"
        $failed++
    }
}

Write-Log 'INFO' "SUMMARY offboarded=$done skipped=$skipped failed=$failed"
Write-Host "`nDone. Log file: $LogFile" -ForegroundColor Cyan
