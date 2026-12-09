// Illustrative snippets for full-trust SharePoint code (not a complete project).
// Part of the SharePoint 2013 migration guidelines (GUIDELINES.md).

// Decode a claims login to the original account name
var mgr = Microsoft.SharePoint.Administration.Claims.SPClaimProviderManager.Local;
if (mgr != null && Microsoft.SharePoint.Administration.Claims.SPClaimProviderManager.IsEncodedClaim(login))
{
    var claim = mgr.DecodeClaim(login);           // claim.Value = "contoso\\jdoe" for Windows claims
    string account = claim.Value;
}

// Current identity as claims
var cp = System.Threading.Thread.CurrentPrincipal as System.Security.Claims.ClaimsPrincipal;
var upn = cp?.FindFirst(System.Security.Claims.ClaimTypes.Upn)?.Value;
