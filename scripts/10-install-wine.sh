#!/usr/bin/env bash
# Download Gcenx's wine-staging build (unsigned; Homebrew disabled its casks on
# 09/01/2026 for failing Gatekeeper) into $RGM_HOME and create a fresh prefix.
set -euo pipefail
. "$(dirname "$0")/env.sh"

mkdir -p "$RGM_HOME"
if [ ! -x "$RGM_WINE_BIN/wine" ]; then
  echo "Downloading wine-staging $RGM_WINE_VERSION..."
  curl -fL --progress-bar -o "$RGM_HOME/wine.tar.xz" "$RGM_WINE_URL"
  tar -xf "$RGM_HOME/wine.tar.xz" -C "$RGM_HOME"
  rm -f "$RGM_HOME/wine.tar.xz"
fi
"$RGM_WINE_BIN/wine" --version

if [ ! -f "$RGM_PREFIX/system.reg" ]; then
  echo "Creating Wine prefix at $RGM_PREFIX..."
  WINEPREFIX="$RGM_PREFIX" WINEDEBUG=-all "$RGM_WINE_BIN/wineboot" --init >/dev/null 2>&1
  WINEPREFIX="$RGM_PREFIX" "$RGM_WINE_BIN/wineserver" -w
fi
# Wine always reports the display topology as INTERNAL, so games' Extended Screens
# never see a second display. Report EXTEND when 2+ displays are active.
python3 -I "$(dirname "$0")/patch_wine_topology.py" "$RGM_WINE_BIN/../lib/wine/x86_64-unix/win32u.so" ||
  echo "note: display topology patch not applied (Extended Screens won't see a second display)" >&2
# Wine makes Command act as Alt, so Command+V doesn't paste (the Rapsodo sign-in
# form, for one). Make both Command keys act as Control.
for key in LeftCommandIsCtrl RightCommandIsCtrl; do
  WINEPREFIX="$RGM_PREFIX" WINEDEBUG=-all "$RGM_WINE_BIN/wine" reg add \
    'HKCU\Software\Wine\Mac Driver' /v "$key" /t REG_SZ /d y /f >/dev/null ||
    echo "note: Command+V won't paste in the app (couldn't set $key)" >&2
done
echo "Wine ready."
