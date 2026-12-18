#!/usr/bin/env bash
# Installs the VIctory Bogdy launcher for Linux: downloads the official Windows launcher,
# makes a Proton prefix with WebView2, and adds the `bogdy` command and a menu entry.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
LAUNCHER_VERSION="2.1.0"
# Checksum of the official launcher-v2.1.0 release; other versions are not checked.
LAUNCHER_SHA256_2_1_0="308cb2ee0b0799c10cac646fe0a622de20e0aac5274b5e996c1e6d9a5c9d1c4d"
BIN_DIR="$HOME/.local/bin"
APP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/bybogdy-linux"
CONF_FILE="$CONF_DIR/bogdy.conf"

home="${XDG_DATA_HOME:-$HOME/.local/share}/bybogdy-linux"
proton="" wayland="" hdr="" desktop=1 webview=1

usage() {
  cat <<EOF
usage: ./install.sh [options]

  --proton NAME|PATH   Proton to use (default GE-Proton = latest GE, downloaded by umu).
                       Any installed build name from 'bogdy proton', a path, UMU-Proton,
                       or a GE tag such as GE-Proton11-18.
  --wayland            use Proton's native Wayland driver instead of XWayland
  --hdr                enable HDR (needs --wayland and an HDR-capable compositor)
  --home DIR           where the prefix and launcher go (default $home)
  --version X.Y.Z      launcher release to download (default $LAUNCHER_VERSION)
  --no-webview         skip the WebView2 install (the launcher shows a blank error without it)
  --no-desktop         don't add an app menu entry
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --proton) proton="$2"; shift ;;
    --wayland) wayland=1 ;;
    --hdr) hdr=1 ;;
    --home) home="$2"; shift ;;
    --version) LAUNCHER_VERSION="$2"; shift ;;
    --no-webview) webview=0 ;;
    --no-desktop) desktop=0 ;;
    -h|--help) usage; exit 0 ;;
    *) usage; exit 1 ;;
  esac
  shift
done

say() { printf '\033[1m==> %s\033[0m\n' "$*"; }
die() { echo "install: $*" >&2; exit 1; }

say "Checking dependencies"
missing=""
for c in umu-run python3 curl unzip; do command -v "$c" >/dev/null || missing="$missing $c"; done
if [ -n "$missing" ]; then
  echo "missing:$missing"
  echo "  Arch:          sudo pacman -S umu-launcher python curl unzip"
  echo "  Fedora:        sudo dnf install umu-launcher python3 curl unzip"
  echo "  Debian/Ubuntu: get umu-launcher from https://github.com/Open-Wine-Components/umu-launcher/releases"
  exit 1
fi
[ "$(uname -m)" = x86_64 ] || die "x86_64 only"

say "Writing settings to $CONF_FILE"
mkdir -p "$CONF_DIR"
if [ ! -f "$CONF_FILE" ]; then
  sed "s|^BOGDY_HOME=.*|BOGDY_HOME=\"$home\"|" "$REPO_DIR/bogdy.conf.example" > "$CONF_FILE"
fi
setconf() { # key value: replace the line or append it
  if grep -q "^$1=" "$CONF_FILE"; then sed -i "s|^$1=.*|$1=\"$2\"|" "$CONF_FILE"; else echo "$1=\"$2\"" >> "$CONF_FILE"; fi
}
[ -n "$proton" ] && setconf PROTON "$proton"
[ -n "$wayland" ] && setconf WAYLAND 1
[ -n "$hdr" ] && setconf HDR 1
# shellcheck disable=SC1090
. "$CONF_FILE"
mkdir -p "$BOGDY_HOME"

say "Installing the bogdy command to $BIN_DIR"
mkdir -p "$BIN_DIR"
install -m755 "$REPO_DIR/bogdy" "$BIN_DIR/bogdy"
case ":$PATH:" in *":$BIN_DIR:"*) ;; *) echo "note: $BIN_DIR is not in your PATH" ;; esac

exe="$BOGDY_HOME/VIctory-Bogdy-Launcher.exe"
url="https://git.victorybogdy.com/victory-bogdy/victory-bogdy/releases/download/launcher-v$LAUNCHER_VERSION/VIctory-Bogdy-Launcher.exe"
say "Downloading launcher v$LAUNCHER_VERSION"
# The server sometimes resets HTTP/2 streams; HTTP/1.1 with retries works.
curl -fL --http1.1 --retry 5 --retry-all-errors -o "$exe.part" "$url"
if [ "$LAUNCHER_VERSION" = 2.1.0 ]; then
  echo "$LAUNCHER_SHA256_2_1_0  $exe.part" | sha256sum -c --quiet - || die "checksum mismatch, not installing"
fi
mv "$exe.part" "$exe"

if [ "$webview" = 1 ]; then
  say "Creating the Proton prefix and installing WebView2 (takes a few minutes)"
  "$BIN_DIR/bogdy" winetricks -q webview2
fi

if [ "$desktop" = 1 ]; then
  say "Adding app menu entry"
  mkdir -p "$APP_DIR"
  cat > "$APP_DIR/bybogdy-launcher.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=VIctory Bogdy Launcher
Comment=VIctory Bogdy launcher through Proton
Exec=$BIN_DIR/bogdy
Icon=applications-games
Categories=Game;
StartupWMClass=victory-bogdy-launcher.exe
EOF
fi

say "Done"
cat <<EOF
Start it with:  bogdy        (or from your app menu)
Install a game build with:  bogdy install-version v2.7.0   (or use the launcher's Versions tab)
Then, if the in-app folder picker won't accept your game folder, close the launcher and run:
  bogdy game-dir /path/to/folder/with/game_scarlett_master.exe
EOF
