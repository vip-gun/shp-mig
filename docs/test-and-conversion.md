# Test farm, conversion and validation

## 5. Build the test farm (restored copy)

Purpose: isolated place to convert, break and retest without touching production.

1. Provision a single-server (or small) farm with the **same SP2013 build/CU** as production. Isolated network or at least no shared outbound mail/crawl/job access to prod systems. Disable outgoing mail and the workflow engine's external calls.
2. Restore content DB backups (SQL `.bak`) and **Mount-SPContentDatabase** into matching web applications. Use a test AD (or the same AD with test accounts) and the same URLs via hosts file.
3. Deploy farm solutions from the inventory.
4. Smoke-test as the baseline: run the §3.3 permission snapshot → `before.csv`, run the §7 test suite → baseline results.

## 6. Claims conversion rehearsal **[CHANGES DATA, test farm only]**

Script: [scripts/migration/Invoke-ClaimsConversion.ps1]({{ repo_blob }}/scripts/migration/Invoke-ClaimsConversion.ps1) **[CHANGES DATA]**

Check afterwards:
- `(Get-SPWebApplication $url).UseClaimsAuthentication` is `True`.
- Site collection administrators, group members, people fields show correct names.
- Search crawl account and profile sync still authorised.
- Time how long the conversion took per size of content: this predicts the production downtime.

If users appear duplicated or unresolved, use `Move-SPUser -Identity <old> -NewAlias <new> -IgnoreSID` per user (see Microsoft docs) and record each case.

## 7. Validation test suite

### 7.1 Automated smoke tests (PowerShell)

Identity as seen by SharePoint (run as several different users with `runas`, and with `-Credential`):

Script: [scripts/test/Test-SharePointIdentity.ps1]({{ repo_blob }}/scripts/test/Test-SharePointIdentity.ps1)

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

ULS tip: [scripts/test/Get-RecentUlsErrors.ps1]({{ repo_blob }}/scripts/test/Get-RecentUlsErrors.ps1) lists Unexpected/High entries from the last N minutes.
