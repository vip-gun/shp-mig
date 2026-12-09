# SharePoint 2013 → SE: Guidelines, Inventory Exercises and Test Scripts

## Purpose and scope

Practical guide for retiring a SharePoint Server 2013 farm (Windows Server 2012 R2 VMs) and moving its content and customisations to a supported, fully on-premise platform. It covers the change from Windows (classic) authentication to claims authentication, inventory exercises, test scripts and runbooks. It is written to be shared and stands on its own.

### Background

- SharePoint 2013 (support ended 2023-04-11) and Windows Server 2012 R2 (support ended 2023-10-10) no longer receive security patches.
- SharePoint Server 2016 and 2019 left support in 2026-07, so they are only intermediate steps.
- Classic-mode Windows authentication does not exist in SharePoint 2016 and later. Web applications must use **claims** authentication.

### Design decisions this guide is built on

| Topic | Decision |
|---|---|
| Hosting | Everything on-premise (no SharePoint Online) |
| Target | SharePoint Server Subscription Edition (SE) |
| Route | 2013 → 2019 (transit farm, database attach) → SE. No direct upgrade from 2013 to SE |
| Authentication | Windows claims against on-prem Active Directory (same login experience as today) |
| ADFS / SAML | Available on-prem, but **not** part of the first migration. Code must stay ready for it |
| MFA | Not required for now |
| Order of work | Convert to Windows claims on 2013 first, then do the version hop |

> **Verify before relying on it:** support dates, SE prerequisites and supported upgrade sources come from general knowledge. Check them against current Microsoft documentation.

> All scripts are read-only unless marked **[CHANGES DATA]**. Run PowerShell on a SharePoint server in the **SharePoint Management Shell** (or after `Add-PSSnapin Microsoft.SharePoint.PowerShell`) as the farm account or a user with `shell admin` rights. **Run destructive steps only on a restored test copy, never on production first.** Scripts are written from knowledge of the SP2013 API but not run against your farm: test each on a non-production farm first.

---

## 0. Phases

| # | Phase | Output |
|---|---|---|
| 1 | Inventory (§2, §3) | CSV reports, list of customisations and integrations |
| 2 | Stored-identity and code scan (§4) | List of code and data that breaks under claims |
| 3 | Test farm from restored production backup (§5) | Isolated clone to experiment on |
| 4 | Claims conversion rehearsal + validation (§6, §7) | Pass/fail evidence, permission diff |
| 5 | Fix code, retest (§8) | Compatible code base |
| 6 | Production conversion to Windows claims (§9) | Prod on claims, still 2013 |
| 7 | Transit farm 2019 and SE farm, DB attach (§10) | Content on SE |
| 8 | Cut-over, decommission 2012 R2 VMs (§11) | Old VMs retired |

Converting to claims **before** the version hop means the hop does not mix two risks.

---

## 1. Rules for developers (summary)

1. Never use `DOMAIN\user` as a key, in code, config or data. Use SID, UPN or email.
2. Never parse or string-compare login names. Normalise first (§1.1) or use `SPClaimProviderManager`.
3. Read identity from `ClaimsPrincipal` / `ClaimsIdentity`. `WindowsIdentity` may be null under SAML and is easy to misuse under Windows claims.
4. Avoid depending on Kerberos delegation (double hop). If a downstream system needs the user's identity, pass it explicitly and use a service account for the call.
5. Service-to-service calls use a dedicated service account with explicit permissions, not impersonation of whoever happens to be logged in.
6. Don't hard-code URLs (alternate access mappings change at migration).
7. Compile against .NET Framework 4.8 for SE and test (§8).

### 1.1 Claim format cheat sheet

| Form | Example | Meaning |
|---|---|---|
| Classic | `CONTOSO\jdoe` | Windows classic mode (today) |
| Windows claims user | `i:0#.w\|contoso\jdoe` | After conversion |
| Windows claims group | `c:0+.w\|s-1-5-21-...` | After conversion (SID) |
| ADFS/SAML user (later) | `i:05:t\|adfs\|jdoe@contoso.com` | Depends on identity claim chosen |
| System account | `SHAREPOINT\system` | Unchanged |

C# helpers (full-trust code):

Script: [scripts/snippets/ClaimsHelpers.cs](scripts/snippets/ClaimsHelpers.cs)

---

## 2. Inventory exercises: farm

All scripts are in [scripts/](scripts/) (see [scripts/README.md](scripts/README.md)). Each inventory script takes `-OutDir` (default `C:\inv`) and writes CSV files that can be attached to the assessment. Run them in order.

### 2.1 Farm, servers, web applications, authentication

Script: [scripts/inventory/Get-FarmInventory.ps1](scripts/inventory/Get-FarmInventory.ps1)

**Exercise:** for each row with `UsesClaims = False`, note owner and criticality. These are what must be converted.

### 2.2 Content databases, size, health

Script: [scripts/inventory/Get-ContentDbHealth.ps1](scripts/inventory/Get-ContentDbHealth.ps1)

Typical findings: missing features/solutions, orphaned sites, missing assemblies, configuration errors. Collect them: each one is a migration task.

### 2.3 Site collections

Script: [scripts/inventory/Get-SiteCollections.ps1](scripts/inventory/Get-SiteCollections.ps1)

**Exercise:** mark sites with no change for 2+ years. They are candidates to archive and not migrate.

### 2.4 Customisations

Script: [scripts/inventory/Get-Customisations.ps1](scripts/inventory/Get-Customisations.ps1)

For each farm solution, record: purpose, source code location (yes/no), owner, assemblies, whether it touches user identities.

### 2.5 Workflows, InfoPath, event receivers (per list)

Script: [scripts/inventory/Get-ListInventory.ps1](scripts/inventory/Get-ListInventory.ps1)

Also check by hand:
- SharePoint 2013 workflows run on **Workflow Manager**: `Get-WFFarm` on the workflow server. Note whether it's installed and what runs on it.
- SharePoint Designer workflows (2010 platform, per-site "Workflows" library).
- Whether the target supports them: record each workflow as *keep / rebuild / retire*.

### 2.6 Other features to confirm usage

| Feature | How to check | Decision needed |
|---|---|---|
| Excel Services, Access Services, Visio Services, PerformancePoint | Service application list (§2.4), usage reports | Keep on SE, replace, or retire (check SE support per feature) |
| Business Connectivity Services | `Get-SPBusinessDataCatalogMetadataObject` / BDC models | External systems, their credentials |
| Search | Search topology, custom result sources, crawled content sources | Rebuild or migrate search config |
| Managed Metadata, User Profile | Service apps; profile sync type | Backup/restore with the service DBs |
| Email-enabled libraries, alerts | Incoming email settings, outbound SMTP | Config on new farm |
| Secure Store | Target applications | Credential owners |

---

## 3. Inventory exercises: people, permissions and identities

### 3.1 How many users are in classic format?

Script: [scripts/identity/Get-UserFormats.ps1](scripts/identity/Get-UserFormats.ps1)

**Exercise:** review users with empty email, orphaned accounts (no longer in AD), accounts from other domains/forests, and "Other" formats.

### 3.2 Special accounts that must be claims-formatted after conversion

These are the commonest cause of "it works but search and caching broke":

Script: [scripts/identity/Get-SpecialAccounts.ps1](scripts/identity/Get-SpecialAccounts.ps1)

After conversion, set the cache accounts to claims format with the script below (the accounts also need Full Control / Full Read policies):

Script: [scripts/identity/Set-CacheAccounts.ps1](scripts/identity/Set-CacheAccounts.ps1) **[CHANGES DATA]**
(Policy for these accounts must exist as Full Control / Full Read.)

### 3.3 Permission snapshot (before/after comparison)

This is the main acceptance test for conversion. It writes one row per *principal-to-role-per-securable object* and group membership, normalising the login so classic and claims outputs are comparable.

Script: [scripts/identity/Export-PermissionSnapshot.ps1](scripts/identity/Export-PermissionSnapshot.ps1)

Usage: run the snapshot before conversion (`-File before.csv`) and after (`-File after.csv`), then compare (`-Before before.csv -After after.csv`):

Script: [scripts/identity/Compare-PermissionSnapshots.ps1](scripts/identity/Compare-PermissionSnapshots.ps1)

Limitations (document in test report): item-level unique permissions are not included (add a `$l.Items` loop if required: slow), and SharePoint groups' membership is compared only through normalised members.

---

## 4. Stored-identity and code scan

### 4.1 Source code and scripts

Search **all** repos, deployed assemblies' sources, scripts, scheduled tasks and config (including `web.config`, `.config`, `.ps1`, `.vbs`, `.bat`, `.sql`, `.aspx`, `.js`).

With ripgrep (`rg`):

Script: [scripts/scan/Scan-Code.sh](scripts/scan/Scan-Code.sh)

Windows PowerShell equivalent:

Script: [scripts/scan/Scan-Code.ps1](scripts/scan/Scan-Code.ps1)

Triage table to fill (one row per hit):

| Pattern | Risk | Action |
|---|---|---|
| `User.Identity.Name` compared/stored | High: format changes | Normalise / use SID or UPN |
| `NetworkCredential`, `DefaultCredentials` | Medium: ok with Windows claims, breaks with SAML | Keep for now. Note for ADFS phase |
| `WindowsIdentity` impersonation / double hop | High with SAML, medium with Windows claims | Review per call path |
| Hard-coded `DOMAIN\user` strings | High | Move to config, normalise |
| `EnsureUser("DOMAIN\\x")` | Low: works with classic and claims in 2013 for Windows claims, but verify | Test in rehearsal |
| `RunWithElevatedPrivileges` | Info | Check that logic does not depend on login name |
| `.asmx` | Medium | Replace with REST/CSOM (deprecated) |

### 4.2 Identity data in databases (custom DBs, not SharePoint content DBs)

Never query the SharePoint content DBs directly (unsupported). For **your own** SQL databases:

Script: [scripts/sql/Find-IdentityColumns.sql](scripts/sql/Find-IdentityColumns.sql)

Then for each candidate: `SELECT TOP 20 col FROM tbl WHERE col LIKE '%\%'` to see if `DOMAIN\user` values exist. Record the tables, the number of rows and the fix (one-time update script to UPN/SID plus code change).

### 4.3 Integrations register (fill by interview)

| System | Direction | Auth used today | Uses user identity? | Service account? | Change needed |
|---|---|---|---|---|---|
| e.g. SSRS | SP → SSRS | Kerberos delegation | Yes | | |
| e.g. ETL/PowerShell | → SP | Stored creds | No | svc_etl | |
| e.g. Intranet app | → SP REST | Windows integrated | Yes | | |

Ask: who owns it, what breaks if SharePoint refuses it for 1 hour, is there source code, how is it scheduled.

---

## 5. Build the test farm (restored copy)

Purpose: isolated place to convert, break and retest without touching production.

1. Provision a single-server (or small) farm with the **same SP2013 build/CU** as production. Isolated network or at least no shared outbound mail/crawl/job access to prod systems. Disable outgoing mail and the workflow engine's external calls.
2. Restore content DB backups (SQL `.bak`) and **Mount-SPContentDatabase** into matching web applications. Use a test AD (or the same AD with test accounts) and the same URLs via hosts file.
3. Deploy farm solutions from the inventory.
4. Smoke-test as the baseline: run the §3.3 permission snapshot → `before.csv`, run the §7 test suite → baseline results.

---

## 6. Claims conversion rehearsal **[CHANGES DATA, test farm only]**

Script: [scripts/migration/Invoke-ClaimsConversion.ps1](scripts/migration/Invoke-ClaimsConversion.ps1) **[CHANGES DATA]**

Check afterwards:
- `(Get-SPWebApplication $url).UseClaimsAuthentication` is `True`.
- Site collection administrators, group members, people fields show correct names.
- Search crawl account and profile sync still authorised.
- Time how long the conversion took per size of content: this predicts the production downtime.

If users appear duplicated or unresolved, use `Move-SPUser -Identity <old> -NewAlias <new> -IgnoreSID` per user (see Microsoft docs) and record each case.

---

## 7. Validation test suite

### 7.1 Automated smoke tests (PowerShell)

Identity as seen by SharePoint (run as several different users with `runas`, and with `-Credential`):

Script: [scripts/test/Test-SharePointIdentity.ps1](scripts/test/Test-SharePointIdentity.ps1)

Run against **every URL, zone and host name** (including the ones used by integrations). Expected: HTTP 200, `LoginName` in `i:0#.w|domain\user` format for the same person who previously had `DOMAIN\user`.

Kerberos check (if Kerberos is configured): after a request, run `klist` on the client and confirm a ticket for `HTTP/<host>` exists; and `setspn -L <app pool account>` to confirm the SPNs.

Negative tests: a user with no access must receive 403; a disabled AD account must be rejected.

### 7.2 Functional checklist (manual, record pass/fail + screenshot)

| # | Test | Expected |
|---|---|---|
| 1 | Log in with 5 representative users (admin, power user, reader, user in nested AD group, user in other domain) | Correct name, correct permissions |
| 2 | Open a site shared only through an AD group | Access granted |
| 3 | Open a site shared with "All Authenticated Users" / "Everyone" | Same as before |
| 4 | People picker: search user, AD group, SharePoint group | Resolves; stored value displayed correctly |
| 5 | Existing items: Created By / Modified By, Person fields | Display names intact |
| 6 | Alerts: existing subscriptions fire | Email received |
| 7 | Workflows: start new, and check in-flight | Run to completion; assigned tasks go to correct users |
| 8 | Custom web parts and pages | No errors in ULS, identity-dependent features right |
| 9 | Event receivers and timer jobs | Run; check ULS and SQL side effects |
| 10 | Search: full crawl, search as user with limited access | Security trimming correct |
| 11 | User profile sync / MySite | Profiles linked to the right accounts |
| 12 | Office client: open/save from document library, WebDAV | Works without repeated prompts |
| 13 | Each integration in §4.3 | Works with test service account |
| 14 | Permission snapshot diff (§3.3) | Empty diff, or explained differences |
| 15 | Check ULS for `Claims`, `Access denied`, `401`, `Unexpected` | None unexplained |

ULS tip: [scripts/test/Get-RecentUlsErrors.ps1](scripts/test/Get-RecentUlsErrors.ps1) lists Unexpected/High entries from the last N minutes.

---

## 8. Developer compatibility work

1. **.NET Framework 4.8**: recompile every assembly against SE reference assemblies. Run the .NET API Portability Analyzer (ApiPort) on custom DLLs for removed/changed APIs.
2. **Removed/deprecated SharePoint APIs**: build against SE `Microsoft.SharePoint.dll`; fix compile errors. Review release notes of each version hop for removed features (see Microsoft Learn: "What's deprecated or removed from SharePoint Server").
3. **Replace** `.asmx` calls with REST/CSOM.
4. **Package** farm solutions again (`.wsp`) and test deployment on the SE farm; custom features may need `Compatibility Level` settings 15 (2013 mode) vs 16.
5. **Identity changes** from §1 and §4.
6. Add automated unit/integration tests for identity-sensitive code paths (normalisation function, user lookup, permission checks) so the later ADFS step is protected.

---

## 9. Production conversion runbook (summary)

1. Freeze changes on the web app. Announce downtime (use rehearsal timing + 50%).
2. Full SQL backup of content DBs, config DB, service app DBs. Test-restore one.
3. Run §3.3 snapshot → `before-prod.csv`.
4. `Convert-SPWebApplication ...` (§6).
5. Set cache accounts and policies (§3.2). `iisreset`.
6. Run §7 smoke tests and the critical manual tests. Run snapshot → `after-prod.csv`, diff.
7. Go / no-go. **Rollback**: restore content DB backups and re-create the web application in classic mode (conversion cannot be reversed in place). Keep backups until sign-off.
8. Monitor ULS and helpdesk for 1–2 weeks.

---

## 10. Version hop (database attach)

1. Build the 2019 farm (patched), then SE farm. Create web applications **claims-based** with matching URLs and the same managed paths. Deploy solutions (compiled for the right version).
2. On the SQL side: copy the 2013 content DB `.bak`, restore, run `Test-SPContentDatabase` on the new farm and fix.
3. `Mount-SPContentDatabase -Name <db> -WebApplication <url>` on 2019, wait for upgrade, verify. Then repeat the hop to SE.
4. Service data (managed metadata, user profiles, search) is rebuilt or restored per service application: plan separately.
5. Test with the §7 suite on each farm.
6. Exact prerequisites (SQL version, Windows version, supported upgrade sources) must be checked in current Microsoft documentation for the SE version in use.

---

## 11. Cut-over and decommission

- DNS/load balancer switch from old to new farm, lower TTL beforehand. AAMs / host names unchanged if possible so links keep working.
- Final incremental: freeze → backup → restore → mount last delta → switch.
- Keep the old farm read-only for a defined period (e.g. 30 days) with its network isolated.
- Remove: SPNs for old servers, service accounts, scheduled tasks, firewall rules, backup jobs, monitoring. Retain backups per retention policy. Then delete VMs.

---

## 12. Deliverables checklist

- [ ] CSV inventory pack from §2 and §3
- [ ] Code-scan triage (§4.1) and DB identity findings (§4.2)
- [ ] Integrations register (§4.3)
- [ ] Test farm built and baseline results (§5)
- [ ] Conversion rehearsal report with timing and permission diff (§6, §7)
- [ ] Code fixes merged, retested (§8)
- [ ] Production runbook approved, rollback tested (§9)
- [ ] 2019 and SE farms built, hop rehearsed (§10)
- [ ] Decommission plan signed off (§11)
