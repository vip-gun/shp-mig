<#
.SYNOPSIS
  Scan source/scripts/config for identity-sensitive patterns (GUIDELINES.md section 4.1). Read-only.
#>
param([string]$Path = '.', [string]$Out = 'C:\inv\code-scan.csv')
New-Item (Split-Path $Out) -ItemType Directory -Force | Out-Null
Get-ChildItem -Path $Path -Recurse -Include *.cs,*.vb,*.aspx,*.ascx,*.master,*.config,*.ps1,*.js,*.sql -File |
  Select-String -Pattern 'User\.Identity\.Name','LoginName','WindowsIdentity','NetworkCredential','DefaultCredentials','EnsureUser','_vti_bin','RunWithElevatedPrivileges' |
  Select Path, LineNumber, Line | Export-Csv $Out -NoTypeInformation
