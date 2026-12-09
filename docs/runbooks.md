# Compatibility work and runbooks

## 8. Developer compatibility work

1. **.NET Framework 4.8**: recompile every assembly against SE reference assemblies. Run the .NET API Portability Analyzer (ApiPort) on custom DLLs for removed/changed APIs.
2. **Removed/deprecated SharePoint APIs**: build against SE `Microsoft.SharePoint.dll`; fix compile errors. Review release notes of each version hop for removed features (see Microsoft Learn: "What's deprecated or removed from SharePoint Server").
3. **Replace** `.asmx` calls with REST/CSOM.
4. **Package** farm solutions again (`.wsp`) and test deployment on the SE farm; custom features may need `Compatibility Level` settings 15 (2013 mode) vs 16.
5. **Identity changes** from §1 and §4.
6. Add automated unit/integration tests for identity-sensitive code paths (normalisation function, user lookup, permission checks) so the later ADFS step is protected.

## 9. Production conversion runbook (summary)

1. Freeze changes on the web app. Announce downtime (use rehearsal timing + 50%).
2. Full SQL backup of content DBs, config DB, service app DBs. Test-restore one.
3. Run §3.3 snapshot → `before-prod.csv`.
4. `Convert-SPWebApplication ...` (§6).
5. Set cache accounts and policies (§3.2). `iisreset`.
6. Run §7 smoke tests and the critical manual tests. Run snapshot → `after-prod.csv`, diff.
7. Go / no-go. **Rollback**: restore content DB backups and re-create the web application in classic mode (conversion cannot be reversed in place). Keep backups until sign-off.
8. Monitor ULS and helpdesk for 1–2 weeks.

## 10. Version hop (database attach)

1. Build the 2019 farm (patched), then SE farm. Create web applications **claims-based** with matching URLs and the same managed paths. Deploy solutions (compiled for the right version).
2. On the SQL side: copy the 2013 content DB `.bak`, restore, run `Test-SPContentDatabase` on the new farm and fix.
3. `Mount-SPContentDatabase -Name <db> -WebApplication <url>` on 2019, wait for upgrade, verify. Then repeat the hop to SE.
4. Service data (managed metadata, user profiles, search) is rebuilt or restored per service application: plan separately.
5. Test with the §7 suite on each farm.
6. Exact prerequisites (SQL version, Windows version, supported upgrade sources) must be checked in current Microsoft documentation for the SE version in use.

## 11. Cut-over and decommission

- DNS/load balancer switch from old to new farm, lower TTL beforehand. AAMs / host names unchanged if possible so links keep working.
- Final incremental: freeze → backup → restore → mount last delta → switch.
- Keep the old farm read-only for a defined period (e.g. 30 days) with its network isolated.
- Remove: SPNs for old servers, service accounts, scheduled tasks, firewall rules, backup jobs, monitoring. Retain backups per retention policy. Then delete VMs.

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
