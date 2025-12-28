# Disable Telemetry Windows

A PowerShell script to disable Windows 11 telemetry and the Windows Recall feature.

## Quick Install

Run in PowerShell as Administrator:

```powershell
irm https://raw.githubusercontent.com/gabrielalmir/disable-telemetry-windows/main/disable-telemetry.ps1 | iex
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
