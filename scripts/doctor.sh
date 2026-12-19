#!/usr/bin/env bash
# Troubleshooter: checks the usual causes of trouble and writes a report to attach to
# a bug report. Changes nothing and sends nothing. Emails, monitor serials, account
# ids and your user name are removed from the report; skim it before sharing anyway.
# Usage: doctor.sh [report-file]     (default: ~/Desktop/rapsodo-golf-report.txt)
#        doctor.sh --redact          filter stdin the same way (used by the tests)
set -uo pipefail
d="$(cd "$(dirname "$0")" && pwd)"
. "$d/env.sh"

user="$(id -un)"
redact() {
  LC_ALL=C sed -E \
    -e 's/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/<email>/g' \
    -e 's/MLM2-[A-Za-z0-9._-]+/MLM2-<serial>/g' \
    -e 's/eyJ[A-Za-z0-9._-]{10,}/<token>/g' \
    -e 's/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/<id>/g' \
    -e 's/[A-Za-z0-9_+=-]{28,}/<id>/g' \
    -e 's/("?([Ss]erial[A-Za-z_]*|[Uu]ser_?[Ii][Dd]|[Tt]oken|[Pp]assword|latitude|longitude)"?[ ]*[:=][ ]*)"?[^",} ]+"?/\1<removed>/g' \
    -e "s#(/Users/|[Uu]sers\\\\+)$user#\1<you>#g" \
    -e "s#(users/)$user#\1<you>#g"
}
if [ "${1:-}" = --redact ]; then
  redact
  exit
fi

out="${1:-$RGM_USER_HOME/Desktop/rapsodo-golf-report.txt}"
logs="$RGM_USER_HOME/Library/Logs"
problems=""
problem() { problems="$problems
- $*"; }
say() { echo "$*"; }

# Last lines of a log that match a pattern (the log is not printed whole).
show() {
  local title=$1 file=$2 pattern=$3 n=${4:-8}
  [ -f "$file" ] || return 0
  say ""
  say "== $title ($(basename "$file"), $(date -r "$file" '+%m/%d/%Y %H:%M'))"
  grep -aE "$pattern" "$file" | tail -n "$n" | cut -c1-300
}

report() {
  local v app libs games g zmq usb leftovers free
  say "Rapsodo Golf on Mac report, $(date '+%m/%d/%Y %H:%M')"
  say "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)), $(sysctl -n machdep.cpu.brand_string)"
  v="$(cat "$RGM_REPO/.rgm-version" 2>/dev/null || git -C "$RGM_REPO" rev-parse HEAD 2>/dev/null)"
  say "Project version: ${v:0:7}"

  if ! arch -x86_64 /usr/bin/true 2>/dev/null; then
    problem "Rosetta 2 is missing. Run: sudo softwareupdate --install-rosetta --agree-to-license"
  fi
  free="$(df -g "$RGM_USER_HOME" | awk 'NR == 2 { print $4 }')"
  say "Free disk space: ${free} GB"
  [ "${free:-99}" -ge 5 ] || problem "Less than 5 GB of disk space is free."
  [ -d /Applications/iTerm.app ] || problem "iTerm is not installed."

  [ -x "$RGM_WINE_BIN/wine" ] || problem "Wine is missing. Run the install command again."
  app="$RGM_APP_DIR/RapsodoGolf.exe"
  libs="$RGM_LIBS_DIR"
  if [ ! -f "$app" ]; then
    problem "The Rapsodo app is not installed."
  else
    for g in libzmq.dll deviceManagerServer.exe downloadManager.exe libsodium-26.dll; do
      [ -s "$libs/$g" ] || problem "$g is missing from the app."
    done
    if [ -f "$RGM_BUILD/libzmq.dll" ] && ! cmp -s "$RGM_BUILD/libzmq.dll" "$libs/libzmq.dll"; then
      problem "The app's libzmq.dll is not patched. Open the app again from the Dock."
    fi
    [ -f "$libs/deviceManagerServer.exe.orig" ] || problem "deviceManagerServer.exe is not patched."
  fi
  games="$RGM_PREFIX/drive_c/ProgramData/Rapsodo/SuperApp/games"
  say "Games: $(cd "$games" 2>/dev/null && echo */*)"
  for zmq in "$games"/*/*/*_Data/Plugins/x86_64/libzmq.dll; do
    [ -f "$zmq" ] && [ ! -f "$zmq.orig" ] && problem "A downloaded game is not patched: ${zmq#"$games"/}"
  done
  if [ -f "$RGM_PREFIX/user.reg" ]; then
    local bad_res
    bad_res="$(python3 -I "$d/fix_unity_resolution.py" --check "$RGM_PREFIX/user.reg" 2>/dev/null)" ||
      problem "Corrupt Unity saved resolution (causes blank white screen with audio): $(printf '%s' "$bad_res" | tr '\n' '; ' | sed 's/; $//')"
  fi

  usb="$(ioreg -p IOUSB -l 2>/dev/null | grep -c "\"idVendor\" = $((16#$RGM_USB_VID))")"
  if [ "$usb" = 0 ]; then
    problem "The monitor is not on USB. Power it on and check the USB-C cable."
  elif ! ping -c 1 -t 2 192.168.36.1 >/dev/null 2>&1; then
    problem "The monitor is on USB but does not answer. Is the USB link running? Open the app."
  else
    say "Monitor: on USB and answering"
  fi
  pgrep -f 'bash .*usb-link\.sh' >/dev/null || say "USB link: not running"
  leftovers="$(lsof -t "$RGM_WINE_BIN/../share/wine/nls/locale.nls" 2>/dev/null | wc -l | tr -d ' ')"
  say "Wine processes running: $leftovers"

  say ""
  say "== Problems found"
  say "${problems:-
- none by these checks; see the log lines below}"

  show "Device service failure" "$logs/RapsodoGolf-Wine-failed.log" \
    'device manager server start failed|start failure reason|exited with code|ENOENT|EPERM|EACCES|filelock|panic|wine: ' 20
  show "App log errors" "$logs/RapsodoGolf-Wine.log" \
    'device manager server start failed|start failure reason|exited with code|panic:|wine: |Unhandled|"level":"(error|fatal)"' 12
  show "Fix log" "$logs/RapsodoGolf-heal.log" 'warning|error|skipped|not found|Traceback' 10
  show "USB link" "$logs/RapsodoGolf-usblink.log" 'ERROR|WARN|stall|restarting|waiting|missing' 8
  say ""
  say "== Wine crash reports"
  find "$logs/DiagnosticReports" /Library/Logs/DiagnosticReports -name 'wine*.ips' -mtime -7 2>/dev/null |
    sed 's|.*/||' | tail -5
}

report 2>&1 | redact >"$out" || { echo "couldn't write $out" >&2; exit 1; }
cat "$out"
echo
echo "Saved to $out"
echo "Attach that file to your bug report (skim it first)."
