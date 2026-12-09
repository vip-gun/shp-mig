# SharePoint 2013 → SE migration guide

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
