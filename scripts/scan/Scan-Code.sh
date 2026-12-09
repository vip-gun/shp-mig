#!/usr/bin/env bash
# Scan source/scripts/config for identity-sensitive patterns (see GUIDELINES.md section 4.1).
# Usage: ./Scan-Code.sh [path]   (requires ripgrep)
set -euo pipefail
rg -n -i --glob '!*.dll' \
  -e 'User\.Identity\.Name' -e 'SPUser\b.*LoginName|\.LoginName' \
  -e 'WindowsIdentity' -e 'WindowsPrincipal' -e 'NetworkCredential' \
  -e 'DefaultCredentials|DefaultNetworkCredentials|UseDefaultCredentials' \
  -e 'EnsureUser|AllUsers\[|SiteUsers\[|Users\[' \
  -e 'GetFullNameFromLogin|SPUtility\.Get.*Login' \
  -e '_vti_bin/.*\.asmx' -e 'ClientContext' \
  -e '[A-Za-z0-9_-]+\\\\[A-Za-z0-9._-]+' \
  -e 'i:0#\.w|c:0\+\.w' -e 'Impersonat' -e 'RunWithElevatedPrivileges' \
  "${1:-.}"
