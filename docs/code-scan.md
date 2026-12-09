# Stored-identity and code scan


### 4.1 Source code and scripts

Search **all** repos, deployed assemblies' sources, scripts, scheduled tasks and config (including `web.config`, `.config`, `.ps1`, `.vbs`, `.bat`, `.sql`, `.aspx`, `.js`).

With ripgrep (`rg`):

Script: [scripts/scan/Scan-Code.sh]({{ repo_blob }}/scripts/scan/Scan-Code.sh)

Windows PowerShell equivalent:

Script: [scripts/scan/Scan-Code.ps1]({{ repo_blob }}/scripts/scan/Scan-Code.ps1)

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

Script: [scripts/sql/Find-IdentityColumns.sql]({{ repo_blob }}/scripts/sql/Find-IdentityColumns.sql)

Then for each candidate: `SELECT TOP 20 col FROM tbl WHERE col LIKE '%\%'` to see if `DOMAIN\user` values exist. Record the tables, the number of rows and the fix (one-time update script to UPN/SID plus code change).

### 4.3 Integrations register (fill by interview)

| System | Direction | Auth used today | Uses user identity? | Service account? | Change needed |
|---|---|---|---|---|---|
| e.g. SSRS | SP → SSRS | Kerberos delegation | Yes | | |
| e.g. ETL/PowerShell | → SP | Stored creds | No | svc_etl | |
| e.g. Intranet app | → SP REST | Windows integrated | Yes | | |

Ask: who owns it, what breaks if SharePoint refuses it for 1 hour, is there source code, how is it scheduled.
