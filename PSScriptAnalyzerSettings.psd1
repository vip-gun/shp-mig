# PSScriptAnalyzer settings: scripts must run on Windows PowerShell 4.0
# (the version shipped with Windows Server 2012 R2, where SharePoint 2013 runs).
@{
  IncludeDefaultRules = $true
  Rules = @{
    PSUseCompatibleSyntax = @{
      Enable         = $true
      TargetVersions = @('4.0')
    }
    PSUseCompatibleCommands = @{
      Enable         = $true
      # Windows Server 2012 R2, Windows PowerShell 4.0
      TargetProfiles = @('win-8_x64_6.3.9600.0_4.0_x64_4.0.30319.42000_framework')
      # SharePoint cmdlets come from the SharePoint snap-in, not from the OS profile
      IgnoreCommands = @(
        'Add-PSSnapin',
        'Get-SPAlternateURL','Get-SPAuthenticationProvider','Get-SPContentDatabase','Get-SPEnterpriseSearchServiceApplication',
        'Get-SPFarm','Get-SPFeature','Get-SPInfoPathFormTemplate','Get-SPLogEvent','Get-SPServer','Get-SPServiceApplication',
        'Get-SPSite','Get-SPSolution','Get-SPTimerJob','Get-SPUserSolution','Get-SPWebApplication',
        'Convert-SPWebApplication','Test-SPContentDatabase'
      )
    }
    PSUseCompatibleTypes = @{
      Enable         = $true
      TargetProfiles = @('win-8_x64_6.3.9600.0_4.0_x64_4.0.30319.42000_framework')
      # SharePoint / Office Server types are not in the OS profile
      IgnoreTypes    = @()
    }
  }
}
