#Requires -Version 4.0
<#
.SYNOPSIS
  Users per site in classic vs Windows-claims format (run before and after conversion).
.NOTES
  Part of the SharePoint 2013 migration guidelines (README.md).
  Run in the SharePoint Management Shell on a SharePoint server.
  Read-only: makes no changes.
#>
param([string]$OutDir = 'C:\inv')
Add-PSSnapin Microsoft.SharePoint.PowerShell -ErrorAction SilentlyContinue
$o = $OutDir; New-Item $o -ItemType Directory -Force | Out-Null

$rows = foreach ($site in Get-SPSite -Limit All) {
  foreach ($web in $site.AllWebs) {
    foreach ($u in $web.SiteUsers) {
      [pscustomobject]@{ Site=$site.Url; Login=$u.LoginName; Name=$u.Name; Email=$u.Email; IsGroup=$u.IsDomainGroup }
    }
    $web.Dispose()
  }
  $site.Dispose()
}
$rows | Export-Csv "$o\users.csv" -NoTypeInformation
$rows | Group-Object { if ($_.Login -match '^i:0#\.w\|') {'WindowsClaims'} elseif ($_.Login -match '\\') {'Classic'} else {'Other'} } | Select-Object Name, Count
