<#
.SYNOPSIS
    Generates data\users-sample.csv with 50 FAKE users (test data only).
.NOTES
    Columns: FirstName,LastName,Username,Department,Title
    Departments: Accounting 12, HR 10, IT 12, Reception 16
#>
[CmdletBinding()]
param(
    [string]$OutPath = (Join-Path $PSScriptRoot '..\data\users-sample.csv')
)

$firsts = 'An','Binh','Chi','Dung','Giang','Hai','Hanh','Hieu','Hoa','Hung',
          'Khanh','Lan','Linh','Long','Mai','Minh','Nam','Ngoc','Phuong','Quang',
          'Son','Thao','Trang','Tuan','Vy'
$lasts  = 'Nguyen','Tran','Le','Pham','Hoang','Huynh','Vo','Dang','Bui','Do'

$titles = @{
    Accounting = 'Accountant','Cashier'
    HR         = 'HR Specialist','Recruiter'
    IT         = 'Support Technician','System Administrator'
    Reception  = 'Receptionist','Concierge'
}

# 25 first names x 10 last names: i % 25 and i % 10 give 50 unique combinations
$rows = for ($i = 0; $i -lt 50; $i++) {
    if     ($i -lt 12) { $dept = 'Accounting' }
    elseif ($i -lt 22) { $dept = 'HR' }
    elseif ($i -lt 34) { $dept = 'IT' }
    else               { $dept = 'Reception' }

    $first = $firsts[$i % $firsts.Count]
    $last  = $lasts[$i % $lasts.Count]

    [pscustomobject]@{
        FirstName  = $first
        LastName   = $last
        Username   = ('{0}.{1}' -f $first, $last).ToLower()
        Department = $dept
        Title      = $titles[$dept][$i % 2]
    }
}

$dir = Split-Path $OutPath -Parent
New-Item -ItemType Directory -Path $dir -Force | Out-Null
$rows | Export-Csv -Path $OutPath -NoTypeInformation -Encoding UTF8

Write-Host "Created $OutPath with $($rows.Count) rows." -ForegroundColor Green
