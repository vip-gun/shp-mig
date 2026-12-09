#Requires -Version 4.0
<#
.SYNOPSIS
  Permission snapshot (web and list level, SharePoint group members) with normalised principals so classic and claims runs are comparable.
.NOTES
  Part of the SharePoint 2013 migration guidelines (README.md).
  Run in the SharePoint Management Shell on a SharePoint server.
  Read-only: makes no changes.
  Item-level unique permissions are not included.
#>
param([string]$File = "C:\inv\perms-$(Get-Date -Format yyyyMMdd-HHmm).csv")
Add-PSSnapin Microsoft.SharePoint.PowerShell -ErrorAction SilentlyContinue
New-Item (Split-Path $File) -ItemType Directory -Force | Out-Null

function Normalize([string]$login, [bool]$isGroup) {
  if ($login -match '^c:0\+\.w\|(s-1-.+)$') { return $matches[1].ToUpper() }     # windows claims group -> SID
  if ($login -match '^i:0#\.w\|(.+)$')      { return $matches[1].ToLower() }     # windows claims user
  if ($login -match '^c:0\(\.s\|true$')     { return 'everyone' }                # all users (windows)
  if ($login -match '^c:0!\.s\|windows$')   { return 'all authenticated (windows)' }
  if ($login -match '\\') {
    if ($isGroup) { try { return (New-Object Security.Principal.NTAccount($login)).Translate([Security.Principal.SecurityIdentifier]).Value } catch { Write-Verbose "Could not resolve $login to a SID: $($_.Exception.Message)" } }
    return $login.ToLower()
  }
  return $login.ToLower()
}

function Write-RoleAssignmentRow($securable, $label, $web) {
  foreach ($ra in $securable.RoleAssignments) {
    $m = $ra.Member
    $isSpGroup = $m -is [Microsoft.SharePoint.SPGroup]
    $who = if ($isSpGroup) { 'SPGROUP:' + $m.Name } else { Normalize $m.LoginName $m.IsDomainGroup }
    $roles = ($ra.RoleDefinitionBindings | ForEach-Object Name | Sort-Object) -join '|'
    "{0},{1},{2},{3}" -f $web.Url, $label, $who, $roles
    if ($isSpGroup) { foreach ($gu in $m.Users) { "{0},GROUPMEMBER:{1},{2}," -f $web.Url, $m.Name, (Normalize $gu.LoginName $gu.IsDomainGroup) } }
  }
}


"Web,Object,Principal,Roles" | Out-File $File
foreach ($site in Get-SPSite -Limit All) {
  foreach ($web in $site.AllWebs) {
    if ($web.HasUniqueRoleAssignments) { Write-RoleAssignmentRow -securable $web -label 'WEB' -web $web | Out-File $File -Append }
    foreach ($l in $web.Lists) {
      if ($l.HasUniqueRoleAssignments) { Write-RoleAssignmentRow -securable $l -label ("LIST:" + $l.Title) -web $web | Out-File $File -Append }
    }
    $web.Dispose()
  }
  $site.Dispose()
}
"Written $File"
