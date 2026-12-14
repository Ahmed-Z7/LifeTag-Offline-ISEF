# Only needed after changing the React code in Frontend/: rebuilds it into Backend/LifeTag.Api/wwwroot.
# Needs Node.js 20+ and internet for the first npm install.
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location (Join-Path $root 'Frontend')
npm install
npm run build:offline
