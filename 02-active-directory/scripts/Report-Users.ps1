#Requires -Modules ActiveDirectory
<#
.SYNOPSIS
    Exports all AD users (status, OU, last logon) to logs\user-report-yyyyMMdd.csv.

.EXAMPLE
    .\Report-Users.ps1
.EXAMPLE
    .\Report-Users.ps1 -SearchBase "OU=IT,DC=lab,DC=local"
#>
[CmdletBinding()]
param(
    [string]$SearchBase,
    [string]$OutDir = (Join-Path $PSScriptRoot '..\logs')
)

$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
$OutDir = (Resolve-Path -Path $OutDir).Path
$outFile = Join-Path $OutDir ('user-report-{0}.csv' -f (Get-Date -Format 'yyyyMMdd'))

$params = @{
    Filter     = '*'
    Properties = 'Department', 'Title', 'Enabled', 'LockedOut', 'LastLogonDate', 'WhenCreated', 'Description'
}
if ($SearchBase) { $params.SearchBase = $SearchBase }

$users = Get-ADUser @params | Select-Object `
    Name, SamAccountName, Department, Title, Enabled, LockedOut,
    @{ n = 'LastLogon'; e = { if ($_.LastLogonDate) { $_.LastLogonDate.ToString('yyyy-MM-dd HH:mm') } else { 'Never' } } },
    @{ n = 'Created';   e = { $_.WhenCreated.ToString('yyyy-MM-dd HH:mm') } },
    @{ n = 'OU';        e = { ($_.DistinguishedName -split ',', 2)[1] } },
    Description

$users | Export-Csv -Path $outFile -NoTypeInformation -Encoding UTF8

Write-Host "`nUsers by OU:" -ForegroundColor Cyan
$users | Group-Object OU | Sort-Object Name | Format-Table Count, Name -AutoSize

$enabled  = @($users | Where-Object { $_.Enabled }).Count
$disabled = @($users | Where-Object { -not $_.Enabled }).Count
Write-Host "Total: $($users.Count) | Enabled: $enabled | Disabled: $disabled" -ForegroundColor Green
Write-Host "Report saved to: $outFile" -ForegroundColor Cyan
