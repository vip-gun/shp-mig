#Requires -Version 3.0
<#
.SYNOPSIS
  Farm solutions, custom features, sandboxed solutions, custom timer jobs, service applications.
.NOTES
  Part of the SharePoint 2013 migration guidelines (GUIDELINES.md).
  Run in the SharePoint Management Shell on a SharePoint server.
  Read-only: makes no changes.
#>
param([string]$OutDir = 'C:\inv')
Add-PSSnapin Microsoft.SharePoint.PowerShell -ErrorAction SilentlyContinue
$o = $OutDir; New-Item $o -ItemType Directory -Force | Out-Null

# Farm solutions (full trust)
Get-SPSolution | Select Name, Deployed, ContainsGlobalAssembly, ContainsWebApplicationResource,
  @{n='WebApps';e={($_.DeployedWebApplications | % Url) -join ';'}} |
  Export-Csv "$o\solutions.csv" -NoTypeInformation

# Features that come from solutions (i.e. custom)
Get-SPFeature | ? { $_.SolutionId -ne [guid]::Empty } |
  Select DisplayName, Scope, SolutionId | Export-Csv "$o\custom-features.csv" -NoTypeInformation

# Sandboxed solutions
Get-SPSite -Limit All | % { Get-SPUserSolution -Site $_ -ErrorAction SilentlyContinue |
  Select @{n='Site';e={$_.Site}}, Name, Status } | Export-Csv "$o\sandbox.csv" -NoTypeInformation

# Custom timer jobs (assembly not from Microsoft)
Get-SPTimerJob | ? { $_.GetType().Assembly.FullName -notmatch '^Microsoft\.' } |
  Select Name, TypeName, Schedule | Export-Csv "$o\custom-timerjobs.csv" -NoTypeInformation

# Alternate: services
Get-SPServiceApplication | Select TypeName, Name, Status | Export-Csv "$o\serviceapps.csv" -NoTypeInformation
