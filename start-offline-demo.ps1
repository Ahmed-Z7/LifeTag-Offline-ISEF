# Life Tag – start the offline (no internet) demo server.
# Run:  right-click > "Run with PowerShell"   or   powershell -ExecutionPolicy Bypass -File .\start-offline-demo.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$api  = Join-Path $root 'Backend\LifeTag.Api'

if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) {
    Write-Host 'The .NET 8 SDK is not installed. Install it from https://dotnet.microsoft.com/download/dotnet/8.0 (needs internet once), then run this again.' -ForegroundColor Red
    Read-Host 'Press Enter to close'; exit 1
}

# Allow phones on the Wi-Fi to reach port 5094 (one time, needs administrator approval)
$rule = Get-NetFirewallRule -DisplayName 'Life Tag demo 5094' -ErrorAction SilentlyContinue
if (-not $rule) {
    Write-Host 'Adding a Windows Firewall rule for port 5094 (approve the administrator prompt)...' -ForegroundColor Yellow
    try {
        Start-Process powershell -Verb RunAs -Wait -ArgumentList '-NoProfile','-Command',
            "New-NetFirewallRule -DisplayName 'Life Tag demo 5094' -Direction Inbound -Protocol TCP -LocalPort 5094 -Action Allow -Profile Any | Out-Null"
    } catch {
        Write-Host 'Firewall rule not added. Phones may not connect until port 5094 is allowed.' -ForegroundColor Red
    }
}

Set-Location $api
Start-Job -ScriptBlock { Start-Sleep 12; Start-Process 'http://localhost:5094/demo-qr.html' } | Out-Null
Write-Host ''
Write-Host 'Starting Life Tag server... the QR code page opens in the browser in a few seconds.' -ForegroundColor Cyan
Write-Host 'Keep this window open during the demo. Press Ctrl+C to stop.' -ForegroundColor Cyan
dotnet run -c Release --no-launch-profile
