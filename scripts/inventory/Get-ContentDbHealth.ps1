#Requires -Version 4.0
<#
.SYNOPSIS
  Content database size and Test-SPContentDatabase output per database.
.NOTES
  Part of the SharePoint 2013 migration guidelines (README.md).
  Run in the SharePoint Management Shell on a SharePoint server.
  Read-only: makes no changes.
#>
param([string]$OutDir = 'C:\inv')
Add-PSSnapin Microsoft.SharePoint.PowerShell -ErrorAction SilentlyContinue
$o = $OutDir; New-Item $o -ItemType Directory -Force | Out-Null

Get-SPContentDatabase | Select-Object Name, @{n='WebApp';e={$_.WebApplication.Url}},
  CurrentSiteCount, @{n='SizeGB';e={[math]::Round($_.DiskSizeRequired/1GB,2)}},
  NeedsUpgrade, Server |
  Export-Csv "$o\contentdbs.csv" -NoTypeInformation

# Health check: errors here must be fixed BEFORE migration
foreach ($db in Get-SPContentDatabase) {
  Test-SPContentDatabase -Name $db.Name -WebApplication $db.WebApplication.Url |
    Out-File "$o\testdb-$($db.Name).txt"
}
