#!/usr/bin/env bash
# Dev tools for Rust, Python, Go and JS. macOS and Fedora. Safe to re-run.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
failed=()
try() { "$@" || failed+=("$*"); }

case "$(uname)" in
Darwin)
  rc="$HOME/.zshrc"; shell=zsh
  command -v brew >/dev/null || /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/opt/homebrew/bin/brew shellenv 2>/dev/null || /usr/local/bin/brew shellenv)"
  export HOMEBREW_NO_INSTALL_UPGRADE=1
  for f in git gh node python uv go rustup cmake gopls delve golangci-lint git-delta lazygit \
           shellcheck ripgrep fd fzf bat eza zoxide btop jq sqlite; do
    try brew install "$f"
  done
  # Skip apps that were installed by hand: brew refuses to overwrite them.
  [ -d "/Applications/Docker.app" ] || try brew install --cask docker-desktop
  [ -d "/Applications/Visual Studio Code.app" ] || try brew install --cask visual-studio-code
  [ -d "/Applications/Warp.app" ] || try brew install --cask warp
  try brew install --cask font-jetbrains-mono-nerd-font
  export PATH="$(brew --prefix rustup)/bin:$PATH"
  export PATH="$PATH:/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
  path_line="export PATH=\"$(brew --prefix rustup)/bin:\$HOME/go/bin:\$PATH\""
  ;;
Linux)
  grep -q '^ID=fedora' /etc/os-release || { echo "Only Fedora is supported on Linux." >&2; exit 1; }
  rc="$HOME/.bashrc"; shell=bash
  try sudo dnf install -y git gh nodejs npm python3 uv golang rustup gcc gcc-c++ make cmake clang \
    git-delta ShellCheck ripgrep fd-find fzf bat zoxide btop jq sqlite \
    moby-engine docker-compose curl unzip fontconfig
  if [ -d /run/systemd/system ]; then
    try sudo systemctl enable --now docker
    try sudo usermod -aG docker "$(id -un)"
  fi
  if ! command -v code >/dev/null; then
    try sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
    printf '%s\n' '[code]' 'name=Visual Studio Code' \
      'baseurl=https://packages.microsoft.com/yumrepos/vscode' 'enabled=1' 'gpgcheck=1' \
      'gpgkey=https://packages.microsoft.com/keys/microsoft.asc' |
      sudo tee /etc/yum.repos.d/vscode.repo >/dev/null
    try sudo dnf install -y code
  fi
  command -v warp-terminal >/dev/null ||
    try sudo dnf install -y "https://app.warp.dev/download?package=rpm$([ "$(uname -m)" = aarch64 ] && echo _arm64)"
  fonts="$HOME/.local/share/fonts/JetBrainsMonoNerd"
  if [ ! -d "$fonts" ]; then
    mkdir -p "$fonts"
    zip=$(mktemp)
    if curl -fsSL -o "$zip" https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip &&
      unzip -qo "$zip" -d "$fonts"; then fc-cache -f; else failed+=("Nerd Font"); rm -rf "$fonts"; fi
    rm -f "$zip"
  fi
  [ -x "$HOME/.cargo/bin/rustup" ] || try rustup-init -y --no-modify-path
  export PATH="$HOME/.cargo/bin:$HOME/go/bin:$PATH"
  # Not reliably packaged by Fedora, so built from source.
  export GOTOOLCHAIN=auto # these can need a newer Go than Fedora ships
  try go install golang.org/x/tools/gopls@latest
  try go install github.com/go-delve/delve/cmd/dlv@latest
  try go install github.com/golangci/golangci-lint/v2/cmd/golangci-lint@latest
  try go install github.com/jesseduffield/lazygit@latest
  command -v eza >/dev/null || try cargo install eza
  path_line='export PATH="$HOME/.cargo/bin:$HOME/go/bin:$PATH"'
  ;;
*) echo "Unsupported system. On Windows run dev/install.ps1." >&2; exit 1 ;;
esac

try rustup default stable
try rustup component add rust-analyzer rust-src clippy rustfmt

marker="# >>> dev tools >>>"
if ! grep -qF "$marker" "$rc" 2>/dev/null; then
  {
    echo; echo "$marker"; echo "$path_line"
    # Leave these alone if the file already sets them up.
    grep -q 'zoxide init' "$rc" 2>/dev/null || {
      echo "eval \"\$(zoxide init $shell)\""
      echo "alias ls='eza --group-directories-first'"
      echo "alias cat='bat -p'"
    }
    echo "# <<< dev tools <<<"
  } >> "$rc"
fi

try git config --global core.pager delta
try git config --global interactive.diffFilter 'delta --color-only'

try bash "$here/../vscode/install.sh"

if [ "${#failed[@]}" -gt 0 ]; then
  printf 'FAILED: %s\n' "${failed[@]}"
  exit 1
fi
echo "Done. Open a new terminal. On Fedora, log out and in to use docker without sudo."
