#Requires -Version 4.0
<#
.SYNOPSIS
  Per-list workflows, custom event receivers and InfoPath forms. Can be slow on large farms.
.NOTES
  Part of the SharePoint 2013 migration guidelines (README.md).
  Run in the SharePoint Management Shell on a SharePoint server.
  Read-only: makes no changes.
#>
param([string]$OutDir = 'C:\inv')
Add-PSSnapin Microsoft.SharePoint.PowerShell -ErrorAction SilentlyContinue
$o = $OutDir; New-Item $o -ItemType Directory -Force | Out-Null

$wf = New-Object System.Collections.ArrayList
$ev = New-Object System.Collections.ArrayList
$ip = New-Object System.Collections.ArrayList
foreach ($site in Get-SPSite -Limit All) {
  foreach ($web in $site.AllWebs) {
    foreach ($l in $web.Lists) {
      foreach ($a in $l.WorkflowAssociations) {
        [void]$wf.Add([pscustomobject]@{Web=$web.Url; List=$l.Title; Workflow=$a.Name; Enabled=$a.Enabled; Running=$a.RunningInstances})
      }
      foreach ($r in $l.EventReceivers) {
        if ($r.Assembly -notmatch '^Microsoft\.') {
          [void]$ev.Add([pscustomobject]@{Web=$web.Url; List=$l.Title; Type=$r.Type; Assembly=$r.Assembly; Class=$r.Class})
        }
      }
      if ($l.BaseTemplate -eq 'XMLForm' -or ($l.ContentTypes | Where-Object { $_.DocumentTemplate -match '\.xsn$' })) {
        [void]$ip.Add([pscustomobject]@{Web=$web.Url; List=$l.Title; Items=$l.ItemCount})
      }
    }
    $web.Dispose()
  }
  $site.Dispose()
}
$wf | Export-Csv "$o\workflows.csv" -NoTypeInformation
$ev | Export-Csv "$o\eventreceivers.csv" -NoTypeInformation
$ip | Export-Csv "$o\infopath.csv" -NoTypeInformation
Get-SPInfoPathFormTemplate | Select-Object Name, FormTemplateStatus | Export-Csv "$o\infopath-admin.csv" -NoTypeInformation
