# Scripts

Companion scripts for [README.md](../README.md). Run PowerShell scripts in the **SharePoint Management Shell** on a SharePoint 2013 server (farm admin / shell admin rights).

> **PowerShell 4.0 compatible** (Windows Server 2012 R2 default). Checked statically with PSScriptAnalyzer's `PSUseCompatibleSyntax`/`PSUseCompatibleCommands` against the Windows Server 2012 R2 / PowerShell 4.0 profile (see `PSScriptAnalyzerSettings.psd1`). Not executed on a real 4.0 host: confirm on your farm.

> Scripts were written from knowledge of the SharePoint 2013 object model and have **not** been run against a real farm. Test each one on a non-production farm first. Scripts marked **CHANGES DATA** modify the farm: use a restored test copy only.

| Script | Purpose | Changes data | Guideline section |
|---|---|---|---|
| [inventory/Get-FarmInventory.ps1](inventory/Get-FarmInventory.ps1) | Servers, web apps, auth mode per zone, AAMs | No | §2.1 |
| [inventory/Get-ContentDbHealth.ps1](inventory/Get-ContentDbHealth.ps1) | Content DB size, `Test-SPContentDatabase` | No | §2.2 |
| [inventory/Get-SiteCollections.ps1](inventory/Get-SiteCollections.ps1) | Site collections, size, owner, last change | No | §2.3 |
| [inventory/Get-Customisations.ps1](inventory/Get-Customisations.ps1) | Solutions, features, timer jobs, service apps | No | §2.4 |
| [inventory/Get-ListInventory.ps1](inventory/Get-ListInventory.ps1) | Workflows, event receivers, InfoPath (slow) | No | §2.5 |
| [identity/Get-UserFormats.ps1](identity/Get-UserFormats.ps1) | Users in classic vs claims format | No | §3.1 |
| [identity/Get-SpecialAccounts.ps1](identity/Get-SpecialAccounts.ps1) | Cache accounts, policies, crawl account | No | §3.2 |
| [identity/Set-CacheAccounts.ps1](identity/Set-CacheAccounts.ps1) | Set cache accounts to claims format | **Yes** | §3.2 |
| [identity/Export-PermissionSnapshot.ps1](identity/Export-PermissionSnapshot.ps1) | Normalised permission snapshot | No | §3.3 |
| [identity/Compare-PermissionSnapshots.ps1](identity/Compare-PermissionSnapshots.ps1) | Diff two snapshots | No | §3.3 |
| [scan/Scan-Code.sh](scan/Scan-Code.sh), [scan/Scan-Code.ps1](scan/Scan-Code.ps1) | Find identity-sensitive code patterns | No | §4.1 |
| [sql/Find-IdentityColumns.sql](sql/Find-IdentityColumns.sql) | Find columns that may hold login names (own DBs only) | No | §4.2 |
| [migration/Invoke-ClaimsConversion.ps1](migration/Invoke-ClaimsConversion.ps1) | Convert web app to Windows claims | **Yes, one-way** | §6, §9 |
| [test/Test-SharePointIdentity.ps1](test/Test-SharePointIdentity.ps1) | REST smoke test of identity and visibility | No | §7.1 |
| [test/Get-RecentUlsErrors.ps1](test/Get-RecentUlsErrors.ps1) | Recent ULS errors | No | §7.2 |
| [snippets/ClaimsHelpers.cs](snippets/ClaimsHelpers.cs) | C# claim decoding examples | n/a | §1.1 |

## Typical order

1. `inventory/*` and `identity/Get-*` on production (read-only) to build the inventory.
2. `scan/*` and `sql/*` over code and custom databases.
3. On the test farm: `Export-PermissionSnapshot` → `Invoke-ClaimsConversion` → `Set-CacheAccounts` → `Export-PermissionSnapshot` → `Compare-PermissionSnapshots`; then `test/*`.
