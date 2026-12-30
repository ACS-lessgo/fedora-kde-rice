#!/usr/bin/env bash
# Creates the "Dev" VS Code profile from this folder. Linux and macOS.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)

command -v code >/dev/null || { echo "'code' is not on PATH. Install VS Code first." >&2; exit 1; }
command -v python3 >/dev/null || { echo "python3 is required." >&2; exit 1; }

case "$(uname)" in
  Darwin) user="$HOME/Library/Application Support/Code/User" ;;
  *) user="${XDG_CONFIG_HOME:-$HOME/.config}/Code/User" ;;
esac

profile_dir() {
  python3 - "$user/globalStorage/storage.json" <<'PY' 2>/dev/null || true
import json, sys
for p in json.load(open(sys.argv[1])).get("userDataProfiles", []):
    if p["name"] == "Dev":
        print(p["location"])
PY
}

dir=$(profile_dir)
if [ -z "$dir" ]; then
  # VS Code only creates a profile by opening a window with it.
  code --profile Dev
  for _ in $(seq 30); do
    sleep 1
    dir=$(profile_dir)
    [ -n "$dir" ] && break
  done
fi
[ -n "$dir" ] || { echo "Could not create the Dev profile." >&2; exit 1; }

failed=0
while read -r ext; do
  code --profile Dev --install-extension "$ext" </dev/null || { echo "FAILED: $ext"; failed=1; }
done < "$here/extensions.txt"

settings="$user/profiles/$dir/settings.json"
mkdir -p "$(dirname "$settings")"
if [ -f "$settings" ]; then cp "$settings" "$settings.bak"; fi
cp "$here/settings.json" "$settings"
echo "Done. Dev profile is ready."
exit "$failed"
