# Disable Telemetry Windows

A PowerShell script to disable Windows 11 telemetry and the Windows Recall feature.

## Quick Install

**Run in PowerShell as Administrator:**

```powershell
irm https://raw.githubusercontent.com/gabrielalmir/disable-telemetry-windows/main/disable-telemetry.ps1 | iex
```

## How to Run as Administrator

### Option 1: Open PowerShell as Admin
1. Press `Win + X`
2. Select **Windows Terminal (Admin)** or **PowerShell (Admin)**
3. Run the command above

### Option 2: From Start Menu
1. Search for **PowerShell** in Start Menu
2. Right-click and select **Run as Administrator**
3. Run the command above

### Option 3: Using the script file
```powershell
Start-Process powershell -Verb RunAs -ArgumentList "-ExecutionPolicy Bypass -File .\disable-telemetry.ps1"
```

## What It Does

### Telemetry
- Sets `AllowTelemetry` to 0 in registry
- Disables telemetry services (DiagTrack, dmwappushservice)
- Disables telemetry scheduled tasks
- Disables feedback notifications

### Windows Recall
- Disables AI data analysis via registry
- Sets `EnableRecallOnDevice` to 0
- Attempts to disable Recall via Windows Optional Features

## Manual Usage

```powershell
# Clone the repository
git clone https://github.com/gabrielalmir/disable-telemetry-windows.git

# Run the script as Administrator
.\disable-telemetry.ps1
```

## Requirements

- Windows 11
- PowerShell 5.1 or later
- Administrator privileges

## License

MIT License - see [LICENSE](LICENSE) for details.
