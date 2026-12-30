# fedora-kde-rice

Monochrome, OLED-friendly KDE Plasma setup for Fedora 44 KDE.

![Desktop](screenshots/desktop.png)

```bash
git clone https://github.com/ACS-lessgo/fedora-kde-rice.git && cd fedora-kde-rice
./install.sh     # as your user, inside Plasma; asks for sudo
```

Log out and back in afterwards.

## What it sets up
Monochrome colors, JetBrains Mono, grey app icons, monochrome Konsole, monochrome Zen browser (if installed and opened once), auto-hiding island panel, video wallpaper on
desktop and lock screen, still image on the login screen, audio visualizer, YoRHa HUD, binary
clock, Meta+M to minimize, Kando's KWin integration.

It **replaces your panels**. Old settings are copied to `~/rice-backup-<date>/`.

## Not automated
- Installing your apps. Pinned apps that are missing are skipped.
- Kando itself: install it, fill in the placeholders below, then import `assets/kando-menu.json`. Pick the
  **Rice Mono** menu theme in Kando settings (installed by the script).
- After a Plasma/KWin upgrade, re-run `install.sh` to rebuild the compiled plugins.
- New apps show colored icons until you run `python3 grey-icons.py` again.

## Fill in your own details

`assets/kando-menu.json` (edit before importing into Kando, or change the items inside Kando):

| Placeholder | Replace with |
|---|---|
| `YOUR_GITHUB_USERNAME` | GitHub user name |
| `YOUR_YOUTUBE_HANDLE` | YouTube handle, without `@` |
| `YOUR_LASTFM_USERNAME` | last.fm user name |
| `YOUR_HOMELAB_ADDRESS` | host and port of your home server, or delete the Homelab item |
| `YOUR_PROJECTS_DIR` | projects folder, relative to your home folder |
| `PROJECT_1`, `PROJECT_2`, `PROJECT_3` | folder names inside it |

`assets/launchers.txt` (before running `install.sh`): apps pinned to the panel, one per line, for
example `applications:org.mozilla.firefox.desktop`. File names are in `/usr/share/applications`.

The Kando menu also expects Brave, Warp, Discord, Obsidian, Cider, VS Code and DBeaver. Edit or
delete the items for apps you do not use.

## Credits
Panel presets from the original rice. Panel Colorizer and Kurve by luisbocanegra, YoRHa HUD by
AxZoRos, KWin integration by the Kando project, wallpaper from desktophut.com. Wallpaper and HUD copies are
in `assets/`; they belong to their authors.

## Claude Code setup
My [Claude Code](https://claude.com/claude-code) settings, plugins and rules. Works on Linux and macOS,
and is separate from the desktop rice above.

```bash
git clone https://github.com/ACS-lessgo/fedora-kde-rice.git && cd fedora-kde-rice
bash claude/install.sh
claude   # then /login
```

1. Installs Claude Code if it is missing.
2. Replaces `~/.claude/settings.json` (the old one is saved as `settings.json.bak`).
3. Adds the plugin marketplaces and installs the plugins. Any `FAILED:` line names one that did not.
4. Copies the Python, TypeScript and Vue rules from [ECC](https://github.com/affaan-m/ECC).

Some plugin hooks need Node.js. Plugins install at their latest versions and belong to their authors.
Login, chat history and memory are not included.

## VS Code setup
A `Dev` profile for Rust, Python, Go and JS/Vue: Monochrome Dark, grey Material icons. Works on Linux
and macOS, and is separate from the desktop rice above.

```bash
git clone https://github.com/ACS-lessgo/fedora-kde-rice.git && cd fedora-kde-rice
bash vscode/install.sh
```

It creates the profile if needed, installs `vscode/extensions.txt` and replaces the profile's
`settings.json` (the old one is saved as `settings.json.bak`). Other profiles are not touched.

Install these yourself:
- [JetBrains Mono Nerd Font](https://www.nerdfonts.com/font-downloads)
- Rust: `rustup component add rust-analyzer rust-src clippy rustfmt`
- Go: `gopls`, `delve`, `golangci-lint` (v2)
- `shellcheck`

## Dev tools
Installs Rust, Python, Go and JS tooling, Docker, VS Code with the `Dev` profile above, Warp and CLI
utilities. Safe to re-run; `FAILED:` lines name what did not install.

```bash
bash dev/install.sh                                        # macOS or Fedora
powershell -ExecutionPolicy Bypass -File dev\install.ps1   # Windows
```

It also adds `zoxide`, `ls` and `cat` shortcuts to your shell startup file and sets `delta` as the git
pager. It does not set your git name or email, or log you in to `gh`.
