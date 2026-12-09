#Requires -Version 3.0
<#
.SYNOPSIS
  Diff two permission snapshots. Empty output means identical.
.NOTES
  Part of the SharePoint 2013 migration guidelines (GUIDELINES.md).
  Run in the SharePoint Management Shell on a SharePoint server.
  Read-only: makes no changes.
#>
param(
  [Parameter(Mandatory)][string]$Before,
  [Parameter(Mandatory)][string]$After
)
$d = Compare-Object (Get-Content $Before | Sort-Object) (Get-Content $After | Sort-Object)
if ($d) { $d } else { 'Snapshots identical.' }
