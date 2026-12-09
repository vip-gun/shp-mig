#Requires -Version 3.0
<#
.SYNOPSIS
  Set the object-cache super user/reader accounts to claims format.
.NOTES
  Part of the SharePoint 2013 migration guidelines (GUIDELINES.md).
  Run in the SharePoint Management Shell on a SharePoint server.
  ** CHANGES DATA: run on a restored TEST farm first, never on production first. **
  Policies granting these accounts Full Control / Full Read must also exist.
#>
param(
  [Parameter(Mandatory)][string]$WebApplicationUrl,
  [Parameter(Mandatory)][string]$SuperUser,   # e.g. contoso\sp_superuser
  [Parameter(Mandatory)][string]$SuperReader  # e.g. contoso\sp_superreader
)
Add-PSSnapin Microsoft.SharePoint.PowerShell -ErrorAction SilentlyContinue
$wa = Get-SPWebApplication $WebApplicationUrl
$wa.Properties["portalsuperuseraccount"]   = "i:0#.w|$SuperUser"
$wa.Properties["portalsuperreaderaccount"] = "i:0#.w|$SuperReader"
$wa.Update()
