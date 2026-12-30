# Dev tools for Rust, Python, Go and JS on Windows. Safe to re-run.
# Run: powershell -ExecutionPolicy Bypass -File dev\install.ps1
$failed = @()
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Error "winget is required. Install 'App Installer' from the Microsoft Store."; exit 1
}

$packages = 'Git.Git', 'GitHub.cli', 'OpenJS.NodeJS', 'Python.Python.3.14', 'astral-sh.uv',
    'GoLang.Go', 'Rustlang.Rustup', 'Kitware.CMake', 'Docker.DockerDesktop',
    'Microsoft.VisualStudioCode', 'Warp.Warp', 'dandavison.delta', 'JesseDuffield.lazygit',
    'koalaman.shellcheck', 'BurntSushi.ripgrep.MSVC', 'sharkdp.fd', 'junegunn.fzf', 'sharkdp.bat',
    'eza-community.eza', 'ajeetdsouza.zoxide', 'aristocratos.btop4win', 'jqlang.jq', 'SQLite.SQLite',
    'GolangCI.golangci-lint', 'DEVCOM.JetBrainsMonoNerdFont'

foreach ($id in $packages) {
    winget list --exact --id $id --accept-source-agreements | Out-Null
    if ($LASTEXITCODE -eq 0) { continue }
    winget install --exact --id $id --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { $failed += $id }
}

# Rust on Windows links with the MSVC build tools.
winget list --exact --id Microsoft.VisualStudio.2022.BuildTools | Out-Null
if ($LASTEXITCODE -ne 0) {
    winget install --exact --id Microsoft.VisualStudio.2022.BuildTools --accept-package-agreements --accept-source-agreements --override "--passive --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
    if ($LASTEXITCODE -ne 0) { $failed += 'MSVC build tools' }
}

# Pick up the PATH entries the installers just added.
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
    [Environment]::GetEnvironmentVariable('Path', 'User') + ";$HOME\.cargo\bin;$HOME\go\bin"

rustup default stable
rustup component add rust-analyzer rust-src clippy rustfmt
if ($LASTEXITCODE -ne 0) { $failed += 'rust components' }
foreach ($tool in 'golang.org/x/tools/gopls@latest', 'github.com/go-delve/delve/cmd/dlv@latest') {
    go install $tool
    if ($LASTEXITCODE -ne 0) { $failed += $tool }
}

git config --global core.pager delta
git config --global interactive.diffFilter 'delta --color-only'

$marker = '# >>> dev tools >>>'
if (-not (Test-Path $PROFILE)) { New-Item -ItemType File -Force $PROFILE | Out-Null }
if (-not (Select-String -Path $PROFILE -SimpleMatch $marker -Quiet)) {
    Add-Content $PROFILE @'

# >>> dev tools >>>
Invoke-Expression (& { (zoxide init powershell | Out-String) })
Remove-Item Alias:ls, Alias:cat -Force -ErrorAction SilentlyContinue
function ls { eza --group-directories-first @args }
function cat { bat -p @args }
# <<< dev tools <<<
'@
}

& "$PSScriptRoot\..\vscode\install.ps1"
if ($LASTEXITCODE -ne 0) { $failed += 'VS Code profile' }

if ($failed) { $failed | ForEach-Object { Write-Host "FAILED: $_" }; exit 1 }
Write-Host 'Done. Restart Windows, then start Docker Desktop once.'
