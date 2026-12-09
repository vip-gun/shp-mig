#Requires -Version 3.0
<#
.SYNOPSIS
  Unexpected/High ULS entries from the last N minutes.
.NOTES
  Part of the SharePoint 2013 migration guidelines (GUIDELINES.md).
  Run in the SharePoint Management Shell on a SharePoint server.
  Read-only: makes no changes.
#>
param([int]$Minutes = 30)
Add-PSSnapin Microsoft.SharePoint.PowerShell -ErrorAction SilentlyContinue
Get-SPLogEvent -StartTime (Get-Date).AddMinutes(-$Minutes) |
  Where-Object { $_.Level -in 'Unexpected','High' } |
  Select-Object Timestamp, Area, Category, Message
