#Requires -RunAsAdministrator

$OutputFile = "result.txt"

$customRules = @(
    "Block_http_conn",
    "Allow_rdp_conn",
    "Block_ftp_conn",
    "Block_ping_conn"
)

Write-Host "`nRetrieving firewall rules..." -ForegroundColor Yellow

$allRules = Get-NetFirewallRule
$rules = $allRules | Where-Object { $customRules -contains $_.DisplayName }

if ($rules.Count -eq 0) {
    Write-Host "ERROR: No custom rules found!" -ForegroundColor Red
    exit 1
}

$report = @"
================================================================================
                    WINDOWS FIREWALL RULES REPORT
================================================================================
Computer: $env:COMPUTERNAME
Date: $(Get-Date -Format "dd.MM.yyyy HH:mm:ss")
User: $env:USERNAME
================================================================================

Total Custom Rules: $($rules.Count)

================================================================================

"@

$ruleDetails = @()

foreach ($rule in $rules) {
    $portFilter = $rule | Get-NetFirewallPortFilter
    
    $protocol = if ($portFilter.Protocol) { $portFilter.Protocol } else { "Any" }
    $localPort = if ($portFilter.LocalPort) { $portFilter.LocalPort -join ',' } else { "Any" }
    $remotePort = if ($portFilter.RemotePort) { $portFilter.RemotePort -join ',' } else { "Any" }
    $enabled = if ($rule.Enabled -eq "True") { "Yes" } else { "No" }
    
    $ruleObj = [PSCustomObject]@{
        'Rule Name'    = $rule.DisplayName
        'Enabled'      = $enabled
        'Direction'    = $rule.Direction
        'Protocol'     = $protocol
        'Local Port'   = $localPort
        'Remote Port'  = $remotePort
        'Action'       = $rule.Action
        'Profile'      = $rule.Profile.ToString()
    }
    
    $ruleDetails += $ruleObj
}

$tableOutput = $ruleDetails | Format-Table -AutoSize | Out-String
$report += $tableOutput

$report += "`n`n"
$report += "=" * 80
$report += "`n                    DETAILED INFORMATION`n"
$report += "=" * 80
$report += "`n`n"

foreach ($rule in $rules) {
    $portFilter = $rule | Get-NetFirewallPortFilter
    
    $report += "Rule Name: $($rule.DisplayName)`n"
    $report += "-" * 80 + "`n"
    $report += "  Enabled:      $($rule.Enabled)`n"
    $report += "  Direction:    $($rule.Direction)`n"
    $report += "  Action:       $($rule.Action)`n"
    $report += "  Profile:      $($rule.Profile)`n"
    $report += "  Protocol:     $(if ($portFilter.Protocol) { $portFilter.Protocol } else { 'Any' })`n"
    $report += "  Local Port:   $(if ($portFilter.LocalPort) { $portFilter.LocalPort -join ',' } else { 'Any' })`n"
    $report += "  Remote Port:  $(if ($portFilter.RemotePort) { $portFilter.RemotePort -join ',' } else { 'Any' })`n"
    $report += "`n"
}

$report += "=" * 80
$report | Out-File -FilePath $OutputFile -Encoding UTF8

Write-Host "SUCCESS: Rules exported to $OutputFile" -ForegroundColor Green
$ruleDetails | Format-Table -AutoSize
