#Requires -Version 4.0
<#
.SYNOPSIS
  Servers, web applications, authentication mode per zone, alternate access mappings.
.NOTES
  Part of the SharePoint 2013 migration guidelines (README.md).
  Run in the SharePoint Management Shell on a SharePoint server.
  Read-only: makes no changes.
#>
param([string]$OutDir = 'C:\inv')
Add-PSSnapin Microsoft.SharePoint.PowerShell -ErrorAction SilentlyContinue
$o = $OutDir; New-Item $o -ItemType Directory -Force | Out-Null


"Farm build: " + (Get-SPFarm).BuildVersion | Out-File "$o\farm.txt"
Get-SPServer | Select-Object Name, Role, Status | Export-Csv "$o\servers.csv" -NoTypeInformation

$rows = foreach ($wa in Get-SPWebApplication -IncludeCentralAdministration) {
  foreach ($zone in $wa.IisSettings.Keys) {
    $prov = Get-SPAuthenticationProvider -WebApplication $wa -Zone $zone
    [pscustomobject]@{
      WebApp         = $wa.Url
      Zone           = $zone
      UsesClaims     = $wa.UseClaimsAuthentication      # False = classic mode (needs conversion)
      Provider       = ($prov | ForEach-Object { $_.DisplayName }) -join ';'
      AppPool        = $wa.ApplicationPool.Username
      ContentDbCount = $wa.ContentDatabases.Count
    }
  }
}
$rows | Export-Csv "$o\webapps-auth.csv" -NoTypeInformation
Get-SPAlternateURL | Select-Object IncomingUrl, Zone, PublicUrl | Export-Csv "$o\aam.csv" -NoTypeInformation
