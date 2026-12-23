#!/usr/bin/env python3
"""Build the 'Grey' icon theme: greyscale copies of every installed app's icon.

Safe to re-run after installing new apps.
"""
import pathlib
import re
import subprocess

H = pathlib.Path.home()
USER_APPS = H / ".local/share/applications"
THEME = H / ".local/share/icons/Grey"
OUT = THEME / "apps"
APP_DIRS = [
    USER_APPS,
    H / ".local/share/flatpak/exports/share/applications",
    pathlib.Path("/var/lib/flatpak/exports/share/applications"),
    pathlib.Path("/var/lib/snapd/desktop/applications"),
    pathlib.Path("/usr/share/applications"),
]
ICON_DIRS = [
    H / ".local/share/icons/hicolor",
    H / ".local/share/flatpak/exports/share/icons/hicolor",
    pathlib.Path("/var/lib/flatpak/exports/share/icons/hicolor"),
    pathlib.Path("/usr/share/icons/hicolor"),
    pathlib.Path("/usr/share/pixmaps"),
]


def size(path):
    if path.suffix == ".svg":
        return 10000
    match = re.search(r"/(\d+)x\d+/", str(path))
    return int(match[1]) if match else 1


def grey(src, name):
    cmd = ["magick", "-background", "none", "-density", "384", str(src), "-resize", "256x256",
           "-colorspace", "Gray", "-colorspace", "sRGB", f"PNG32:{OUT / (name + '.png')}"]
    return subprocess.run(cmd, capture_output=True).returncode == 0


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    index = {}
    for root in ICON_DIRS:
        for p in root.rglob("*"):
            if p.suffix in (".png", ".svg", ".xpm") and (p.stem not in index or size(p) > size(index[p.stem])):
                index[p.stem] = p
    for p in pathlib.Path("/usr/share/icons/breeze/apps/48").glob("*.svg"):
        index.setdefault(p.stem, p)

    done = 0
    seen = set()  # first .desktop file of a name wins, same order KDE uses
    for directory in APP_DIRS:
        for f in directory.glob("*.desktop"):
            if f.name in seen:
                continue
            seen.add(f.name)
            text = f.read_text(errors="ignore")
            match = re.search(r"^Icon=(.+)$", text, re.M)
            if not match:
                continue
            icon = match[1].strip()
            if icon.startswith("/"):
                # themes cannot override absolute paths: point a user copy of the launcher at a grey icon
                name = "grey-" + f.stem
                if pathlib.Path(icon).exists() and grey(icon, name):
                    USER_APPS.mkdir(parents=True, exist_ok=True)
                    (USER_APPS / f.name).write_text(text.replace(match[0], "Icon=" + name))
                    (USER_APPS / f.name).chmod(0o755)
                    done += 1
            elif icon in index and grey(index[icon], icon):
                done += 1

    start = pathlib.Path("/usr/share/icons/hicolor/scalable/apps/start-here.svg")
    if start.exists():
        grey(start, "grey-launcher")
    # the Desktop folder icon has fixed colors, so it needs its own grey copy
    desktop = pathlib.Path("/usr/share/icons/breeze-dark/places/64/user-desktop.svg")
    (THEME / "places").mkdir(exist_ok=True)
    if desktop.exists():
        grey(desktop, "../places/user-desktop")
    # FollowsColorScheme makes inherited folder icons take the scheme's grey accent
    (THEME / "index.theme").write_text(
        "[Icon Theme]\nName=Grey\nFollowsColorScheme=true\nInherits=breeze-dark,hicolor\nDirectories=apps,places\n\n"
        "[apps]\nSize=256\nMinSize=8\nMaxSize=512\nType=Scalable\nContext=Applications\n\n"
        "[places]\nSize=256\nMinSize=8\nMaxSize=512\nType=Scalable\nContext=Places\n")
    print(f"Grey icons: {done}")


if __name__ == "__main__":
    main()
