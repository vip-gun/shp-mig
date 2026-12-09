# Developer rules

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

Script: [scripts/snippets/ClaimsHelpers.cs]({{ repo_blob }}/scripts/snippets/ClaimsHelpers.cs)
