#Requires -Version 4.0
<#
.SYNOPSIS
  Object-cache accounts, web application policies and search default content access account. These must be claims-formatted after conversion.
.NOTES
  Part of the SharePoint 2013 migration guidelines (README.md).
  Run in the SharePoint Management Shell on a SharePoint server.
  Read-only: makes no changes.
#>
Add-PSSnapin Microsoft.SharePoint.PowerShell -ErrorAction SilentlyContinue

foreach ($wa in Get-SPWebApplication) {
  "{0}" -f $wa.Url
  "  portalsuperuseraccount   : " + $wa.Properties["portalsuperuseraccount"]
  "  portalsuperreaderaccount : " + $wa.Properties["portalsuperreaderaccount"]
  $wa.Policies | Select-Object UserName, DisplayName, @{n='Roles';e={($_.PolicyRoleBindings | ForEach-Object Name) -join ','}}
}
# Crawl account
(New-Object Microsoft.Office.Server.Search.Administration.Content (Get-SPEnterpriseSearchServiceApplication)).DefaultGatheringAccount
