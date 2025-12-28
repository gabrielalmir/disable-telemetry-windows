#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Disables Windows 11 Telemetry and Recall feature.
.DESCRIPTION
    This script disables Windows telemetry by setting AllowTelemetry to 0
    and disables the Windows Recall feature.
.NOTES
    Run with: irm https://your-url/disable-telemetry.ps1 | iex
    Requires Administrator privileges.
#>

$ErrorActionPreference = "Stop"

function Write-Status {
    param([string]$Message, [string]$Type = "Info")

    switch ($Type) {
        "Success" { Write-Host "[+] $Message" -ForegroundColor Green }
        "Error"   { Write-Host "[-] $Message" -ForegroundColor Red }
        "Warning" { Write-Host "[!] $Message" -ForegroundColor Yellow }
        default   { Write-Host "[*] $Message" -ForegroundColor Cyan }
    }
}

function Test-Admin {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Set-RegistryValue {
    param(
        [string]$Path,
        [string]$Name,
        [object]$Value,
        [string]$Type = "DWord"
    )

    try {
        if (-not (Test-Path $Path)) {
            New-Item -Path $Path -Force | Out-Null
            Write-Status "Created registry path: $Path"
        }
        Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type $Type -Force
        Write-Status "Set $Name = $Value at $Path" -Type "Success"
        return $true
    }
    catch {
        Write-Status "Failed to set $Name at $Path : $_" -Type "Error"
        return $false
    }
}

function Disable-Telemetry {
    Write-Host "`n=== Disabling Windows Telemetry ===" -ForegroundColor Magenta

    $telemetryKeys = @(
        @{
            Path  = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"
            Name  = "AllowTelemetry"
            Value = 0
        },
        @{
            Path  = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"
            Name  = "AllowDeviceNameInTelemetry"
            Value = 0
        },
        @{
            Path  = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection"
            Name  = "AllowTelemetry"
            Value = 0
        },
        @{
            Path  = "HKLM:\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Policies\DataCollection"
            Name  = "AllowTelemetry"
            Value = 0
        },
        @{
            Path  = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"
            Name  = "DoNotShowFeedbackNotifications"
            Value = 1
        },
        @{
            Path  = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"
            Name  = "DisableTelemetryOptInChangeNotification"
            Value = 1
        }
    )

    foreach ($key in $telemetryKeys) {
        Set-RegistryValue -Path $key.Path -Name $key.Name -Value $key.Value
    }

    # Disable telemetry services
    $telemetryServices = @(
        "DiagTrack",           # Connected User Experiences and Telemetry
        "dmwappushservice"     # Device Management Wireless Application Protocol (WAP) Push message
    )

    foreach ($service in $telemetryServices) {
        try {
            $svc = Get-Service -Name $service -ErrorAction SilentlyContinue
            if ($svc) {
                Stop-Service -Name $service -Force -ErrorAction SilentlyContinue
                Set-Service -Name $service -StartupType Disabled -ErrorAction Stop
                Write-Status "Disabled service: $service" -Type "Success"
            }
        }
        catch {
            Write-Status "Could not disable service $service : $_" -Type "Warning"
        }
    }

    # Disable scheduled tasks related to telemetry
    $telemetryTasks = @(
        "\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser",
        "\Microsoft\Windows\Application Experience\ProgramDataUpdater",
        "\Microsoft\Windows\Autochk\Proxy",
        "\Microsoft\Windows\Customer Experience Improvement Program\Consolidator",
        "\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip",
        "\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector",
        "\Microsoft\Windows\Feedback\Siuf\DmClient",
        "\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload"
    )

    foreach ($task in $telemetryTasks) {
        try {
            Disable-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue | Out-Null
            Write-Status "Disabled task: $task" -Type "Success"
        }
        catch {
            Write-Status "Could not disable task $task" -Type "Warning"
        }
    }
}

function Disable-WindowsRecall {
    Write-Host "`n=== Disabling Windows Recall ===" -ForegroundColor Magenta

    $recallKeys = @(
        @{
            Path  = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI"
            Name  = "DisableAIDataAnalysis"
            Value = 1
        },
        @{
            Path  = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI"
            Name  = "TurnOffWindowsCopilot"
            Value = 1
        },
        @{
            Path  = "HKCU:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI"
            Name  = "DisableAIDataAnalysis"
            Value = 1
        },
        @{
            Path  = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
            Name  = "EnableRecallOnDevice"
            Value = 0
        },
        @{
            Path  = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
            Name  = "EnableRecallOnDevice"
            Value = 0
        }
    )

    foreach ($key in $recallKeys) {
        Set-RegistryValue -Path $key.Path -Name $key.Name -Value $key.Value
    }

    # Try to disable Recall via DISM if available
    try {
        $recallFeature = Get-WindowsOptionalFeature -Online -FeatureName "Recall" -ErrorAction SilentlyContinue
        if ($recallFeature -and $recallFeature.State -eq "Enabled") {
            Write-Status "Attempting to disable Recall Windows feature..."
            Disable-WindowsOptionalFeature -Online -FeatureName "Recall" -NoRestart -ErrorAction Stop
            Write-Status "Disabled Recall Windows feature" -Type "Success"
        }
    }
    catch {
        Write-Status "Recall feature not found or could not be disabled via DISM (may not be installed)" -Type "Warning"
    }
}

function Show-Summary {
    Write-Host "`n========================================" -ForegroundColor Green
    Write-Host "  Configuration Complete!" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "`nChanges applied:"
    Write-Host "  - Windows Telemetry: Disabled (AllowTelemetry = 0)"
    Write-Host "  - Telemetry Services: Disabled"
    Write-Host "  - Telemetry Scheduled Tasks: Disabled"
    Write-Host "  - Windows Recall: Disabled"
    Write-Host "`nA system restart is recommended to apply all changes." -ForegroundColor Yellow

    $restart = Read-Host "`nWould you like to restart now? (y/N)"
    if ($restart -eq "y" -or $restart -eq "Y") {
        Write-Status "Restarting in 5 seconds..."
        Start-Sleep -Seconds 5
        Restart-Computer -Force
    }
}

# Main execution
Write-Host @"

 ____  _           _     _        _____    _                      _
|  _ \(_)___  __ _| |__ | | ___  |_   _|__| | ___ _ __ ___   ___| |_ _ __ _   _
| | | | / __|/ _` | '_ \| |/ _ \   | |/ _ \ |/ _ \ '_ ` _ \ / _ \ __| '__| | | |
| |_| | \__ \ (_| | |_) | |  __/   | |  __/ |  __/ | | | | |  __/ |_| |  | |_| |
|____/|_|___/\__,_|_.__/|_|\___|   |_|\___|_|\___|_| |_| |_|\___|\__|_|   \__, |
                                                                          |___/
                        Windows 11 Privacy Tool

"@ -ForegroundColor Cyan

if (-not (Test-Admin)) {
    Write-Status "This script requires Administrator privileges!" -Type "Error"
    Write-Status "Please run PowerShell as Administrator and try again." -Type "Error"
    exit 1
}

Write-Status "Running with Administrator privileges"

# Check Windows version
$osInfo = Get-CimInstance -ClassName Win32_OperatingSystem
Write-Status "Detected: $($osInfo.Caption) - Build $($osInfo.BuildNumber)"

try {
    Disable-Telemetry
    Disable-WindowsRecall
    Show-Summary
    Write-Host "`nScript executed successfully!" -ForegroundColor Green
    Write-Host "Exiting in 5 seconds..."
    Start-Sleep -Seconds 5
    exit 0
}
catch {
    Write-Status "An error occurred: $_" -Type "Error"
    Write-Host "`nScript failed to complete." -ForegroundColor Red
    Write-Host "Exiting in 5 seconds..."
    Start-Sleep -Seconds 5
    exit 1
}
