#Requires -RunAsAdministrator

# Script to export Windows security policies
# Must be run as Administrator

$OutputFile = "secpol.txt"
$TempFile = "$env:TEMP\secpol.cfg"

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "  Windows Security Policies Export" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

# Check admin rights
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$isAdmin = $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host "[ERROR] Must be run as Administrator!" -ForegroundColor Red
    exit 1
}

Write-Host "[INFO] Admin check: OK" -ForegroundColor Green

# Export security policies
Write-Host "[INFO] Exporting security policies..." -ForegroundColor Yellow

$exportResult = secedit /export /cfg $TempFile 2>&1

if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] Failed to export policies" -ForegroundColor Red
    exit 1
}

Write-Host "[INFO] Export completed" -ForegroundColor Green

# Read and format results
Write-Host "[INFO] Processing data..." -ForegroundColor Yellow

if (Test-Path $TempFile) {
    $content = Get-Content $TempFile -Encoding Unicode
    
    # Create report header
    $report = @"
================================================================================
              WINDOWS SECURITY POLICIES REPORT
================================================================================
Computer: $env:COMPUTERNAME
Date and Time: $(Get-Date -Format "dd.MM.yyyy HH:mm:ss")
User: $env:USERNAME
OS: $((Get-CimInstance Win32_OperatingSystem).Caption)
================================================================================

"@

    # Add password policies
    $report += "`n=== PASSWORD POLICIES ===`n"
    
    $passwordPolicies = @{
        'MinimumPasswordLength' = 'Minimum password length'
        'PasswordComplexity' = 'Password complexity requirements'
        'MaximumPasswordAge' = 'Maximum password age (days)'
        'MinimumPasswordAge' = 'Minimum password age (days)'
        'PasswordHistorySize' = 'Password history size'
        'ClearTextPassword' = 'Store passwords using reversible encryption'
    }

    foreach ($line in $content) {
        foreach ($policy in $passwordPolicies.Keys) {
            if ($line -match "^$policy\s*=\s*(.+)$") {
                $value = $matches[1].Trim()
                $description = $passwordPolicies[$policy]
                
                if ($policy -eq 'PasswordComplexity' -or $policy -eq 'ClearTextPassword') {
                    $value = if ($value -eq '1') { 'Enabled' } else { 'Disabled' }
                }
                
                $report += "`n$description : $value"
            }
        }
    }

    # Add account lockout policies
    $report += "`n`n=== ACCOUNT LOCKOUT POLICIES ===`n"
    
    $lockoutPolicies = @{
        'LockoutBadCount' = 'Account lockout threshold (attempts)'
        'ResetLockoutCount' = 'Reset lockout counter after (minutes)'
        'LockoutDuration' = 'Account lockout duration (minutes)'
    }

    foreach ($line in $content) {
        foreach ($policy in $lockoutPolicies.Keys) {
            if ($line -match "^$policy\s*=\s*(.+)$") {
                $value = $matches[1].Trim()
                $description = $lockoutPolicies[$policy]
                
                if ($value -eq '0' -and $policy -eq 'LockoutBadCount') {
                    $value = 'Not set (lockout disabled)'
                } elseif ($value -eq '-1') {
                    $value = 'Indefinite'
                }
                
                $report += "`n$description : $value"
            }
        }
    }

    # Add full configuration
    $report += "`n`n=== FULL SECURITY POLICY CONFIGURATION ===`n"
    $report += $content -join "`n"

    # Save report
    $report | Out-File -FilePath $OutputFile -Encoding UTF8

    # Delete temp file
    Remove-Item $TempFile -Force

    Write-Host "`n[SUCCESS] Policies exported successfully!" -ForegroundColor Green
    Write-Host "[INFO] Results saved to: $OutputFile" -ForegroundColor Yellow
    
    # Display main policies in console
    Write-Host "`n========================================" -ForegroundColor Cyan
    Write-Host "  MAIN PASSWORD POLICIES" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    
    $report -split "`n" | Where-Object { 
        $_ -match "Minimum password length|Password complexity|Maximum password age" 
    } | ForEach-Object { Write-Host $_ -ForegroundColor Yellow }
    
    Write-Host "`nFull report in file: $OutputFile`n" -ForegroundColor Cyan

} else {
    Write-Host "[ERROR] Temp file not found" -ForegroundColor Red
    exit 1
}

Write-Host "========================================`n" -ForegroundColor Cyan
