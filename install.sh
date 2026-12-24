#!/usr/bin/env bash
# Monochrome KDE rice for a fresh Fedora KDE install. Run as your normal user, inside Plasma.
set -euo pipefail

[[ $EUID -ne 0 ]] || { echo "Run as your user, not root."; exit 1; }
[[ ${XDG_CURRENT_DESKTOP:-} == *KDE* ]] || { echo "Run from inside a Plasma session."; exit 1; }

REPO=$(cd "$(dirname "$0")" && pwd)
WORK=$(mktemp -d)
BACKUP=$HOME/rice-backup-$(date +%F-%H%M%S)
VIDEO=$HOME/Videos/rice-wallpaper/synthwave-girl-mono.webm
LOCKVIDEO=$HOME/Videos/rice-wallpaper/digital-gaze-mono.webm
STILL=$HOME/Pictures/rice-lockscreen.png
step() { printf '\n==> %s\n' "$*"; }
plasma() { qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }

step "Backup to $BACKUP"
mkdir -p "$BACKUP"
for f in kdeglobals kwinrc plasmarc plasmashellrc plasma-org.kde.plasma.desktop-appletsrc \
         kglobalshortcutsrc kscreenlockerrc; do
  if [[ -f $HOME/.config/$f ]]; then cp "$HOME/.config/$f" "$BACKUP/"; fi
done

step "Packages (sudo)"
sudo dnf install -y git curl gcc-c++ make cmake ninja-build extra-cmake-modules gettext \
  libplasma-devel plasma-workspace-devel layer-shell-qt-devel kwin-devel \
  qt6-qtbase-devel qt6-qtdeclarative-devel qt6-qtwebsockets-devel qt6-qttools \
  kf6-ki18n-devel kf6-kpackage-devel libdrm-devel libepoxy-devel wayland-devel libxkbcommon-devel \
  libxcb-devel xcb-util-devel mesa-libGL-devel libinput-devel \
  cava ImageMagick jetbrains-mono-fonts-all kdeplasma-addons plasma-smart-video-wallpaper-reborn

fetch() { git clone -q --depth 1 ${3:+--branch "$3"} "$1" "$WORK/$2"; }
build() { # build <src> <builddir> <cmake args...>
  cmake -S "$1" -B "$2" -DCMAKE_BUILD_TYPE=Release "${@:3}" >/dev/null
  cmake --build "$2" -j"$(nproc)" >/dev/null
}
plasmoid_and_plugin() { # <name> <url> <tag> <plasmoid id>
  fetch "$2" "$1" "$3"
  build "$WORK/$1" "$WORK/$1-w" -DINSTALL_PLASMOID=ON -DCMAKE_INSTALL_PREFIX="$HOME/.local"
  cmake --install "$WORK/$1-w" >/dev/null
  find "$HOME/.local/share/plasma/plasmoids/$4/contents/ui/tools" -type f -exec chmod 700 {} +
  build "$WORK/$1" "$WORK/$1-p" -DBUILD_PLUGIN=ON -DCMAKE_INSTALL_PREFIX=/usr
  sudo cmake --install "$WORK/$1-p" >/dev/null
}

step "Panel Colorizer"
plasmoid_and_plugin colorizer https://github.com/luisbocanegra/plasma-panel-colorizer.git v8.3.0 \
  luisbocanegra.panel.colorizer
step "Kurve visualizer"
plasmoid_and_plugin kurve https://github.com/luisbocanegra/kurve.git v3.6.1 \
  luisbocanegra.audio.visualizer

step "Kando KWin integration"
fetch https://github.com/kando-menu/kwin-integration.git kwin
build "$WORK/kwin" "$WORK/kwin-b" -DCMAKE_INSTALL_PREFIX=/usr
sudo cmake --install "$WORK/kwin-b" >/dev/null

step "YoRHa HUD"
kpackagetool6 -t Plasma/Applet -i "$REPO/assets/com.axzoros.yorhahud" >/dev/null 2>&1 ||
  kpackagetool6 -t Plasma/Applet -u "$REPO/assets/com.axzoros.yorhahud" >/dev/null

step "Wallpaper"
mkdir -p "${VIDEO%/*}" "${STILL%/*}"
cp "$REPO/assets/wallpapers/${VIDEO##*/}" "$VIDEO"
cp "$REPO/assets/wallpapers/${LOCKVIDEO##*/}" "$LOCKVIDEO"
cp "$REPO/assets/wallpapers/${STILL##*/}" "$STILL"

step "Nerd Font (terminal icons)"
NERD=$HOME/.local/share/fonts/JetBrainsMonoNerd
if [[ ! -d $NERD ]]; then
  curl -sfL -o "$WORK/nerd.tar.xz" https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz
  mkdir -p "$NERD" && tar -xJf "$WORK/nerd.tar.xz" -C "$NERD" --wildcards '*.ttf' '*OFL*'
  fc-cache -f "$NERD" >/dev/null
fi

step "Colors, fonts, icons"
mkdir -p "$HOME/.local/share/color-schemes" "$HOME/.config/panel-colorizer/presets"
cp "$REPO/assets/Monochrome.colors" "$HOME/.local/share/color-schemes/"
cp -r "$REPO/assets/presets/." "$HOME/.config/panel-colorizer/presets/"
plasma-apply-colorscheme Monochrome
font="JetBrains Mono,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
for k in font menuFont toolBarFont fixed; do
  kwriteconfig6 --notify --file kdeglobals --group General --key $k "$font"
done
kwriteconfig6 --notify --file kdeglobals --group General --key smallestReadableFont "${font/,10,/,8,}"
kwriteconfig6 --notify --file kdeglobals --group WM --key activeFont "$font"
python3 -I "$REPO/grey-icons.py"
/usr/libexec/plasma-changeicons Grey
kbuildsycoca6 >/dev/null 2>&1 || true

mkdir -p "$HOME/.local/share/konsole"
cp "$REPO/assets/Monochrome.colorscheme" "$REPO/assets/Monochrome.profile" "$HOME/.local/share/konsole/"
cp "$REPO/assets/wallpapers/konsole-bg.png" "$HOME/.local/share/konsole/rice-bg.png"
scheme=$HOME/.local/share/konsole/Monochrome.colorscheme
kwriteconfig6 --file "$scheme" --group General --key Wallpaper "$HOME/.local/share/konsole/rice-bg.png"
kwriteconfig6 --file "$scheme" --group General --key FillStyle Crop
if [[ -f $HOME/.config/konsolerc ]]; then cp "$HOME/.config/konsolerc" "$BACKUP/"; fi
kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile Monochrome.profile

mkdir -p "$HOME/.config/kando/menu-themes"
cp -r "$REPO/assets/kando-theme/rice-mono" "$HOME/.config/kando/menu-themes/"

step "Zen browser"
# the profile Zen actually opens is the Default= of the [Install...] section
zen=
for z in "$HOME/.config/zen" "$HOME/.zen"; do
  [[ -f $z/profiles.ini ]] || continue
  prof=$(sed -n '/^\[Install/,/^$/s/^Default=//p' "$z/profiles.ini" | head -1)
  if [[ -n $prof && -d $z/$prof ]]; then zen="$z/$prof"; break; fi
done
if [[ -n $zen ]]; then
  mkdir -p "$zen/chrome" "$BACKUP/zen"
  for f in user.js chrome/userChrome.css chrome/userContent.css; do
    if [[ -f $zen/$f ]]; then cp "$zen/$f" "$BACKUP/zen/"; fi
  done
  cp "$REPO/assets/zen/userChrome.css" "$REPO/assets/zen/userContent.css" "$zen/chrome/"
  cp "$REPO/assets/zen/user.js" "$zen/"
  cp "$REPO/assets/wallpapers/konsole-bg.png" "$zen/chrome/bg.png"
else
  echo "Zen profile not found: start Zen once, then re-run."
fi

step "Panel and desktop widgets"
# keep only pinned apps that exist on this machine
launchers=$(while read -r l; do
  n=${l##*[:/]}
  found=$(find "$HOME/.local/share/applications" /usr/share/applications \
    /var/lib/flatpak/exports/share/applications /var/lib/snapd/desktop/applications \
    -name "$n" 2>/dev/null || true)
  if [[ $l == preferred://* || -n $found ]]; then echo "$l"; fi
done <"$REPO/assets/launchers.txt" | paste -sd,)

systemctl --user restart plasma-plasmashell
sleep 8
P=$HOME/.config/panel-colorizer/presets
ids=$(plasma '
function conf(w,group,o){w.currentConfigGroup=group;for(var k in o)w.writeConfig(k,o[k]);w.reloadConfig();}
panels().forEach(function(p){p.remove()});
var p=new Panel; p.location="bottom"; p.height=46; p.floating=true; p.hiding="autohide";
var add=function(t){return p.addWidget(t)};
var k=add("org.kde.plasma.kickoff"); conf(k,["General"],{icon:"grey-launcher"});
add("org.kde.plasma.panelspacer");
var t=add("org.kde.plasma.icontasks"); conf(t,["General"],{launchers:"'"$launchers"'"});
["marginsseparator","panelspacer","systemtray","digitalclock","showdesktop","userswitcher"].forEach(function(n){add("org.kde.plasma."+n)});
var S="'"$P"'/Main Setup", B="'"$P"'/Main Blur";
conf(add("luisbocanegra.panel.colorizer"),["General"],{isEnabled:true,hideWidget:true,islandsEnabled:true,
 islandSeparatorWidget:"org.kde.plasma.panelspacer",blacklistIslandSeparator:true,
 presetAutoloading:JSON.stringify({enabled:true,filterByScreen:false,fullscreenWindow:B,maximized:B,touchingWindow:S,activeWindow:S,visibleWindows:S,floating:S,normal:S})});

var d=desktops().filter(function(d){return d.screen==0})[0], g=screenGeometry(0);
["luisbocanegra.audio.visualizer","com.axzoros.yorhahud","org.kde.plasma.binaryclock"].forEach(function(t){d.widgets(t).forEach(function(w){w.remove()})});
var v=d.addWidget("luisbocanegra.audio.visualizer");
var grey=JSON.stringify({sourceType:0,custom:"#d0d0d0",alpha:1});
conf(v,["General"],{visualizerStyle:2,orientation:2,roundedBars:true,barWidth:4,barGap:5,blockHeight:5,blockSpacing:4,
 drawInactiveBlocks:false,desktopWidgetBg:0,hideWhenIdle:true,idleTimer:5,barColors:grey,waveFillColors:grey});
var h=d.addWidget("com.axzoros.yorhahud");
var c=d.addWidget("org.kde.plasma.binaryclock"); conf(c,["Appearance"],{showSeconds:true,showOffLeds:true});

var f="file://'"$VIDEO"'";
desktops().filter(function(x){return x.screen>=0}).forEach(function(x){
 x.wallpaperPlugin="luisbocanegra.smart.video.wallpaper.reborn";
 conf(x,["Wallpaper",x.wallpaperPlugin,"General"],{VideoUrls:JSON.stringify([{filename:f,enabled:true,duration:0,customDuration:0,playbackRate:0,loop:false}]),LastVideo:f});
});

var snap=function(n){return Math.round(n/16)*16};
print([d.id, g.width, g.height, c.id,
 "Applet-"+v.id+":0,0,256,"+(snap(g.height)-16)+",0;"+
 "Applet-"+h.id+":"+snap(g.width-500)+","+snap(g.height*0.41)+",464,256,0;"+
 "Applet-"+c.id+":128,"+snap(g.height-315)+",320,224,0;"].join(" "));
')
read -r desk width height clock geometry <<<"$ids"
[[ -n $geometry ]] || { echo "Panel setup failed: $ids"; exit 1; }

# Plasma scripting ignores widget positions, so write them while the shell is stopped
rc=plasma-org.kde.plasma.desktop-appletsrc
sleep 3
systemctl --user stop plasma-plasmashell
for key in "ItemGeometries-${width}x${height}" ItemGeometriesHorizontal; do
  kwriteconfig6 --file $rc --group Containments --group "$desk" --key "$key" "$geometry"
done
kwriteconfig6 --file $rc --group Containments --group "$desk" --group Applets --group "$clock" \
  --group Configuration --key UserBackgroundHints NoBackground
systemctl --user start plasma-plasmashell

step "Lock screen"
W=(--file kscreenlockerrc --group Greeter --group Wallpaper --group luisbocanegra.smart.video.wallpaper.reborn --group General)
kwriteconfig6 "${W[@]}" --key VideoUrls "[{\"filename\":\"file://$LOCKVIDEO\",\"enabled\":true,\"duration\":0,\"customDuration\":0,\"playbackRate\":0,\"loop\":false}]"
kwriteconfig6 "${W[@]}" --key LastVideo "file://$LOCKVIDEO"
kwriteconfig6 --file kscreenlockerrc --group Greeter --key WallpaperPlugin luisbocanegra.smart.video.wallpaper.reborn

step "Login screen"
if [[ $(readlink -f /etc/systemd/system/display-manager.service) == *sddm* ]]; then
  theme=$(cat /usr/lib/sddm/sddm.conf.d/*.conf /etc/sddm.conf.d/*.conf /etc/sddm.conf 2>/dev/null |
    sed -n 's/^Current=//p' | tail -1 || true)
  dir=/usr/share/sddm/themes/${theme:-breeze}
  sudo cp "$STILL" /usr/share/backgrounds/rice-login.png
  if [[ -f $dir/theme.conf.user ]]; then cp "$dir/theme.conf.user" "$BACKUP/sddm-theme.conf.user"; fi
  printf '[General]\nbackground=/usr/share/backgrounds/rice-login.png\ntype=image\nshowClock=true\n' |
    sudo tee "$dir/theme.conf.user" >/dev/null
else
  echo "Not SDDM: set the login wallpaper in System Settings > Login Screen ($STILL)."
fi

step "Shortcuts"
# Meta+M = minimize
gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel \
  --method org.kde.KGlobalAccel.setForeignShortcut \
  "['kwin','Window Minimize','KWin','Minimize Window']" "[268435533]" >/dev/null

step "Done. Log out and back in. Backup of old settings: $BACKUP"
