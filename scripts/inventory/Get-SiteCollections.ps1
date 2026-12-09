#Requires -Version 3.0
<#
.SYNOPSIS
  Site collection list with size, owner, last modification.
.NOTES
  Part of the SharePoint 2013 migration guidelines (GUIDELINES.md).
  Run in the SharePoint Management Shell on a SharePoint server.
  Read-only: makes no changes.
#>
param([string]$OutDir = 'C:\inv')
Add-PSSnapin Microsoft.SharePoint.PowerShell -ErrorAction SilentlyContinue
$o = $OutDir; New-Item $o -ItemType Directory -Force | Out-Null

Get-SPSite -Limit All | Select Url, @{n='Db';e={$_.ContentDatabase.Name}},
  @{n='StorageMB';e={[math]::Round($_.Usage.Storage/1MB)}},
  @{n='Owner';e={$_.Owner.LoginName}}, @{n='Webs';e={$_.AllWebs.Count}},
  LastContentModifiedDate |
  Export-Csv "$o\sites.csv" -NoTypeInformation
