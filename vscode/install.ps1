# Creates the "Dev" VS Code profile from this folder. Windows.
if (-not (Get-Command code -ErrorAction SilentlyContinue)) {
    Write-Error "'code' is not on PATH. Install VS Code first."; exit 1
}
$user = "$env:APPDATA\Code\User"

function Get-ProfileDir {
    $storage = "$user\globalStorage\storage.json"
    if (Test-Path $storage) {
        ((Get-Content $storage -Raw | ConvertFrom-Json).userDataProfiles | Where-Object name -eq 'Dev').location
    }
}

$dir = Get-ProfileDir
if (-not $dir) {
    # VS Code only creates a profile by opening a window with it.
    code --profile Dev
    foreach ($i in 1..30) { Start-Sleep 1; $dir = Get-ProfileDir; if ($dir) { break } }
}
if (-not $dir) { Write-Error 'Could not create the Dev profile.'; exit 1 }

$failed = 0
foreach ($ext in Get-Content "$PSScriptRoot\extensions.txt") {
    code --profile Dev --install-extension $ext
    if ($LASTEXITCODE -ne 0) { Write-Host "FAILED: $ext"; $failed = 1 }
}

$settings = "$user\profiles\$dir\settings.json"
New-Item -ItemType Directory -Force (Split-Path $settings) | Out-Null
if (Test-Path $settings) { Copy-Item $settings "$settings.bak" -Force }
Copy-Item "$PSScriptRoot\settings.json" $settings -Force
Write-Host 'Done. Dev profile is ready.'
exit $failed
