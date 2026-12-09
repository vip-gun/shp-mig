#!/usr/bin/env bash
# Guard: farm-modifying or network commands may only appear in explicitly allowed scripts.
# Anything else in scripts/ must stay read-only. Edit the allowlist deliberately, in a reviewed PR.
set -euo pipefail
cd "$(dirname "$0")/../.."

# file -> allowed pattern (portable: works with bash 3.2 on macOS too)
allowed_for() {
  case "$1" in
    scripts/migration/Invoke-ClaimsConversion.ps1) echo 'Convert-SPWebApplication|iisreset' ;;
    scripts/identity/Set-CacheAccounts.ps1)        echo '\.Update\(\)' ;;
    scripts/test/Test-SharePointIdentity.ps1)      echo 'Invoke-RestMethod' ;;
    *) echo '' ;;
  esac
}

# Commands that change the farm, run arbitrary code, or touch the network
DANGEROUS='Convert-SP|Set-SP|Remove-|Move-SP|New-SP|Mount-SP|Dismount-SP|Add-SP|Install-SP|Uninstall-SP|Update-SP|Restart-|Stop-|Start-Process|iisreset|\.Update\(\)|\.Delete\(|\.Recycle\(|Invoke-Expression|\biex\b|Invoke-WebRequest|Invoke-RestMethod|DownloadString|DownloadFile|Net\.WebClient|EncodedCommand|-enc\b|ConvertTo-SecureString|Password'

fail=0
while IFS= read -r f; do
  # drop comment-only lines
  hits=$(grep -nE "$DANGEROUS" "$f" | grep -vE '^[0-9]+:[[:space:]]*(#|--|//)' || true)
  [ -z "$hits" ] && continue
  allow="$(allowed_for "$f")"
  if [ -n "$allow" ]; then
    hits=$(printf '%s\n' "$hits" | grep -vE "$allow" || true)
  fi
  if [ -n "$hits" ]; then
    echo "::error file=$f::Unexpected write/network command(s):"
    printf '%s\n' "$hits"
    fail=1
  fi
done < <(find scripts -type f \( -name '*.ps1' -o -name '*.sh' -o -name '*.sql' \) | sort)

# SQL must be read-only
if grep -rniE '\b(insert|update|delete|drop|alter|truncate|exec|merge)\b' scripts --include='*.sql' | grep -vE ':\s*--'; then
  echo "::error::SQL scripts must be read-only"; fail=1
fi

[ "$fail" -eq 0 ] && echo "Write-command guard: OK"
exit "$fail"
