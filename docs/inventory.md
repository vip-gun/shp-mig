# Inventory exercises

## 2. Inventory exercises: farm

All scripts are in [scripts/]({{ repo_blob }}/scripts/) (see [scripts/README.md]({{ repo_blob }}/scripts/README.md)). Each inventory script takes `-OutDir` (default `C:\inv`) and writes CSV files that can be attached to the assessment. Run them in order.

### 2.1 Farm, servers, web applications, authentication

Script: [scripts/inventory/Get-FarmInventory.ps1]({{ repo_blob }}/scripts/inventory/Get-FarmInventory.ps1)

**Exercise:** for each row with `UsesClaims = False`, note owner and criticality. These are what must be converted.

### 2.2 Content databases, size, health

Script: [scripts/inventory/Get-ContentDbHealth.ps1]({{ repo_blob }}/scripts/inventory/Get-ContentDbHealth.ps1)

Typical findings: missing features/solutions, orphaned sites, missing assemblies, configuration errors. Collect them: each one is a migration task.

### 2.3 Site collections

Script: [scripts/inventory/Get-SiteCollections.ps1]({{ repo_blob }}/scripts/inventory/Get-SiteCollections.ps1)

**Exercise:** mark sites with no change for 2+ years. They are candidates to archive and not migrate.

### 2.4 Customisations

Script: [scripts/inventory/Get-Customisations.ps1]({{ repo_blob }}/scripts/inventory/Get-Customisations.ps1)

For each farm solution, record: purpose, source code location (yes/no), owner, assemblies, whether it touches user identities.

### 2.5 Workflows, InfoPath, event receivers (per list)

Script: [scripts/inventory/Get-ListInventory.ps1]({{ repo_blob }}/scripts/inventory/Get-ListInventory.ps1)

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

## 3. Inventory exercises: people, permissions and identities

### 3.1 How many users are in classic format?

Script: [scripts/identity/Get-UserFormats.ps1]({{ repo_blob }}/scripts/identity/Get-UserFormats.ps1)

**Exercise:** review users with empty email, orphaned accounts (no longer in AD), accounts from other domains/forests, and "Other" formats.

### 3.2 Special accounts that must be claims-formatted after conversion

These are the commonest cause of "it works but search and caching broke":

Script: [scripts/identity/Get-SpecialAccounts.ps1]({{ repo_blob }}/scripts/identity/Get-SpecialAccounts.ps1)

After conversion, set the cache accounts to claims format with the script below (the accounts also need Full Control / Full Read policies):

Script: [scripts/identity/Set-CacheAccounts.ps1]({{ repo_blob }}/scripts/identity/Set-CacheAccounts.ps1) **[CHANGES DATA]**
(Policy for these accounts must exist as Full Control / Full Read.)

### 3.3 Permission snapshot (before/after comparison)

This is the main acceptance test for conversion. It writes one row per *principal-to-role-per-securable object* and group membership, normalising the login so classic and claims outputs are comparable.

Script: [scripts/identity/Export-PermissionSnapshot.ps1]({{ repo_blob }}/scripts/identity/Export-PermissionSnapshot.ps1)

Usage: run the snapshot before conversion (`-File before.csv`) and after (`-File after.csv`), then compare (`-Before before.csv -After after.csv`):

Script: [scripts/identity/Compare-PermissionSnapshots.ps1]({{ repo_blob }}/scripts/identity/Compare-PermissionSnapshots.ps1)

Limitations (document in test report): item-level unique permissions are not included (add a `$l.Items` loop if required: slow), and SharePoint groups' membership is compared only through normalised members.
