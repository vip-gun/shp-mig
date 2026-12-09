#Requires -Version 3.0
<#
.SYNOPSIS
  Smoke test: who does SharePoint think I am, and what can I see? Run per URL/zone/host name and as several users.
.NOTES
  Part of the SharePoint 2013 migration guidelines (GUIDELINES.md).
  Run in the SharePoint Management Shell on a SharePoint server.
  Read-only: makes no changes.
  Expected after conversion: LoginName like i:0#.w|domain\user.
#>
param(
  [Parameter(Mandatory)][string]$BaseUrl,
  [System.Management.Automation.PSCredential]$Credential  # optional; default = current Windows identity
)
$h = @{ Accept = 'application/json;odata=verbose' }
$auth = if ($Credential) { @{ Credential = $Credential } } else { @{ UseDefaultCredentials = $true } }

'--- current user'
(Invoke-RestMethod "$BaseUrl/_api/web/currentuser" @auth -Headers $h).d | Select-Object Title, LoginName, Email

'--- visible lists'
(Invoke-RestMethod "$BaseUrl/_api/web/lists?`$select=Title,ItemCount" @auth -Headers $h).d.results | Select-Object Title, ItemCount
