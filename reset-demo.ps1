# Life Tag – wipe the local demo database (all scans, chats, accounts) and go back to the fresh demo data.
# Stop the server first (Ctrl+C in its window), run this, then start-offline-demo.ps1 again.
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$db = Join-Path $root 'Backend\LifeTag.Api\lifetag-offline.db'
Get-Process -Name 'LifeTag.Api' -ErrorAction SilentlyContinue | Stop-Process -Force
Remove-Item "$db*" -Force -ErrorAction SilentlyContinue
Write-Host 'Demo data reset. Run start-offline-demo.ps1 to start again.' -ForegroundColor Green
