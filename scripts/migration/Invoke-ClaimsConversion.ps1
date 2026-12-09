#Requires -Version 3.0
<#
.SYNOPSIS
  Convert a classic-mode web application to Windows claims, retaining permissions.
.NOTES
  Part of the SharePoint 2013 migration guidelines (GUIDELINES.md).
  Run in the SharePoint Management Shell on a SharePoint server.
  ** CHANGES DATA: run on a restored TEST farm first, never on production first. **
  One-way: rollback = restore database backups and recreate the web application in classic mode.
  Take and test SQL backups first. Afterwards run Set-CacheAccounts.ps1, then the permission snapshot diff.
#>
param([Parameter(Mandatory)][string]$Url)
Add-PSSnapin Microsoft.SharePoint.PowerShell -ErrorAction SilentlyContinue

# 1. Convert, retaining permissions
Convert-SPWebApplication -Identity $Url -From Legacy -To Claims -RetainPermissions -Force

# 2. Show authentication provider (NTLM/Kerberos; Kerberos needs correct SPNs)
Get-SPAuthenticationProvider -WebApplication $Url -Zone Default

# 3. Restart IIS
iisreset

'Next: set cache accounts (identity\Set-CacheAccounts.ps1), run smoke tests, take permission snapshot and compare.'
