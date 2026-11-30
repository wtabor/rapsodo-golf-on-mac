#!/usr/bin/env bash
# Keep a copy of the whole install (Wine, the app, your Rapsodo sign-in, settings and
# downloaded games) outside ~/Library/Application Support, and bring it back if the
# install goes missing. The copy is an APFS clone: it takes almost no extra disk
# space until files change.
# Usage: backup.sh save | restore
#   save     replace the copy with the current install. Does nothing if the app isn't
#            installed or anything of it is still running.
#   restore  only when the app is missing and there is a copy of this install.
# To remove everything for good, delete the install folder and ~/.rapsodo-golf-backup.
# RGM_BACKUP=0 turns both off.
set -euo pipefail
. "$(dirname "$0")/env.sh"

[ "${RGM_BACKUP:-1}" != 0 ] || exit 0
dir="${RGM_BACKUP_DIR:-$RGM_USER_HOME/.rapsodo-golf-backup}"
exe="drive_c/Program Files/RapsodoGolf/RapsodoGolf.exe"
# The copy belongs to one install folder: never mix it up with another (test copies).
mine() { [ "$(cat "$1/source" 2>/dev/null)" = "$RGM_HOME" ]; }
in_use() { [ -n "$(lsof -t "$RGM_WINE_BIN/../share/wine/nls/locale.nls" 2>/dev/null)" ]; }

case "${1:-}" in
  save)
    [ -f "$RGM_PREFIX/$exe" ] && [ -f "$RGM_PREFIX/user.reg" ] || exit 0
    [ ! -e "$dir" ] || mine "$dir" || exit 0
    # Wine takes a few seconds to exit after the app does.
    for _ in $(seq 1 "${RGM_BACKUP_WAIT:-20}"); do in_use || break; sleep 1; done
    if in_use; then
      echo "Backup skipped: Rapsodo Golf is still running."
      exit 0
    fi
    rm -rf "$dir.new"
    mkdir -p "$dir.new"
    cp -Rc "$RGM_HOME" "$dir.new/home"
    echo "$RGM_HOME" >"$dir.new/source"
    # Swap by rename, so an interrupted save always leaves one complete copy.
    rm -rf "$dir.old"
    [ ! -e "$dir" ] || mv "$dir" "$dir.old"
    mv "$dir.new" "$dir"
    rm -rf "$dir.old"
    echo "Backup saved."
    ;;
  restore)
    [ ! -f "$RGM_PREFIX/$exe" ] || exit 0
    # An interrupted save can leave only the previous copy.
    [ -e "$dir" ] || dir="$dir.old"
    mine "$dir" || exit 0
    echo "The install is missing. Restoring it from the backup..."
    rm -rf "$RGM_HOME.restoring"
    cp -Rc "$dir/home" "$RGM_HOME.restoring"
    # Whatever is left of the old folder is kept, not deleted.
    [ ! -e "$RGM_HOME" ] || mv "$RGM_HOME" "$RGM_HOME.broken-$(date +%Y%m%d-%H%M%S)"
    mv "$RGM_HOME.restoring" "$RGM_HOME"
    echo "Restored."
    ;;
  *)
    echo "usage: backup.sh save|restore" >&2
    exit 2
    ;;
esac
