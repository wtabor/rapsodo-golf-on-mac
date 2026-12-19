# shellcheck shell=bash
# Tier 1: static checks. No Wine, no app, nothing installed is changed: the patchers
# run on copies in $WORK. Sourced by scripts/test.sh.

GAMES="$RGM_PREFIX/drive_c/ProgramData/Rapsodo/SuperApp/games"
# Where 47-install-mediamtx.sh puts MediaMTX (the app's userData folder).
MTX_EXE="$RGM_PREFIX/drive_c/users/$(id -un)/AppData/Roaming/super-app-clm/mediamtx/mediamtx.exe"
MINGW="x86_64-w64-mingw32-gcc"

t1_shellcheck() {
  if ! have shellcheck; then skip "shellcheck" "not installed: brew install shellcheck"; return; fi
  local log="$WORK/shellcheck.log" n
  n=$(cd "$RGM_REPO" && printf '%s\n' scripts/*.sh tests/*.sh | wc -l | tr -d ' ')
  if (cd "$RGM_REPO" && shellcheck -x -e SC1091 scripts/*.sh tests/*.sh) >"$log" 2>&1; then
    pass "shellcheck -x -e SC1091 scripts/*.sh tests/*.sh" "$n files"
  else
    fail "shellcheck -x -e SC1091 scripts/*.sh tests/*.sh" "$n files"
    show "$log"
  fi
}

# Byte-compile in memory (no __pycache__) with every Python a user may run: the one on
# PATH and macOS's /usr/bin/python3 (3.9 with the Command Line Tools), which is what
# python3 is in the iTerm window for users without Homebrew's Python.
t1_python() {
  local py ver log="$WORK/python.log" files=("$RGM_REPO"/scripts/*.py "$RGM_REPO"/tests/*.py) seen=""
  for py in "$(command -v python3)" /usr/bin/python3; do
    [ -x "$py" ] || continue
    # /usr/bin/python3 without the Command Line Tools opens an install dialog instead.
    [ "$py" != /usr/bin/python3 ] || xcode-select -p >/dev/null 2>&1 || continue
    ver="$("$py" -I -c 'import sys; print("%d.%d" % sys.version_info[:2])' 2>/dev/null)" || continue
    case " $seen " in *" $ver "*) continue ;; esac
    seen="$seen $ver"
    if "$py" -I -c '
import sys
for p in sys.argv[1:]:
    compile(open(p, "rb").read(), p, "exec")
' "${files[@]}" >"$log" 2>&1; then
      pass "Python syntax with $py ($ver)" "${#files[@]} files"
    else
      fail "Python syntax with $py ($ver)" "${#files[@]} files"
      show "$log"
    fi
  done
  [ -n "$seen" ] || fail "Python syntax" "no python3 found"
}

t1_node() {
  if ! have node; then skip "node --check (DevTools helpers)" "node not installed"; return; fi
  local f bad=0 log="$WORK/node.log" n=0
  : >"$log"
  for f in "$RGM_REPO"/scripts/debug/*.mjs "$RGM_REPO"/tests/app/*.mjs; do
    [ -f "$f" ] || continue
    n=$((n + 1))
    node --check "$f" >>"$log" 2>&1 || bad=1
  done
  if [ "$bad" = 0 ]; then pass "node --check (DevTools helpers)" "$n files"; else fail "node --check (DevTools helpers)"; show "$log"; fi
}

t1_patchers() {
  local log="$WORK/patchers.log" rc=0
  python3 -I "$TESTS/patchers.py" --scripts "$RGM_REPO/scripts" --work "$WORK/patchers" \
    --libs "$RGM_LIBS_DIR" --asar "$RGM_APP_DIR/resources/app.asar" --games "$GAMES" \
    --mediamtx "$MTX_EXE" --mingw "$(command -v "$MINGW" || true)" \
    --win32u "$RGM_WINE_BIN/../lib/wine/x86_64-unix/win32u.so" >"$log" 2>&1 || rc=$?
  relay <"$log"
  [ "$rc" = 0 ] || fail "patchers.py" "exited with status $rc"
  rm -rf "$WORK/patchers"
}

# update.sh ships every change to every user, so run it for real in a sandbox: a fake
# install, a fake "GitHub" (file:// URLs) and a stub install.sh in the new version.
t1_update() {
  local sb="$WORK/update" sha1 sha2 out rc
  sha1=$(printf 'a%.0s' {1..40})
  sha2=$(printf 'b%.0s' {1..40})
  mkdir -p "$sb/inst/scripts" "$sb/home" "$sb/new/rgm-$sha2/scripts" "$sb/srv"
  cp "$RGM_REPO/scripts/env.sh" "$RGM_REPO/scripts/update.sh" "$sb/inst/scripts/"
  echo "$sha1" >"$sb/inst/.rgm-version"
  echo 'RGM_GEO_ALT=1  # the user'"'"'s own settings' >"$sb/inst/scripts/env.local.sh"
  echo "old" >"$sb/inst/stale-file"
  # The new version: same env.sh/update.sh, a new file, and an install.sh stub.
  cp "$RGM_REPO/scripts/env.sh" "$RGM_REPO/scripts/update.sh" "$sb/new/rgm-$sha2/scripts/"
  printf '#!/bin/sh\nexit 0\n' >"$sb/new/rgm-$sha2/scripts/play.sh"
  # shellcheck disable=SC2016  # expanded by the stub, not here
  printf '#!/bin/sh\ntouch "$RGM_REPO/install-ran"\nexit "${STUB_INSTALL_RC:-0}"\n' >"$sb/new/rgm-$sha2/scripts/install.sh"
  echo "new" >"$sb/new/rgm-$sha2/new-file"
  chmod +x "$sb/new/rgm-$sha2/scripts/"*.sh
  (cd "$sb/new" && tar -czf "$sb/srv/good.tar.gz" "rgm-$sha2")
  head -c 200 "$sb/srv/good.tar.gz" >"$sb/srv/cut.tar.gz"
  printf '%s' "$sha2" >"$sb/srv/sha"
  printf '%s' "$sha1" >"$sb/srv/sha-same"

  # upd SHA_FILE TARBALL [VAR=value...]: run the sandboxed update.sh with a clean
  # environment (system PATH, so macOS's bash 3.2) and a 30 s timeout.
  upd() {
    local s=$1 tb=$2
    shift 2
    env -i HOME="$sb/home" PATH=/usr/bin:/bin:/usr/sbin:/sbin "$@" \
      RGM_UPDATE_SHA_URL="file://$sb/srv/$s" RGM_TARBALL_URL="file://$sb/srv/$tb" \
      perl -e 'alarm shift; exec @ARGV' 30 "$sb/inst/scripts/update.sh" >"$sb/out" 2>&1
  }
  local problems=""
  p() { problems="$problems; $*"; }

  upd sha-same good.tar.gz; rc=$?
  [ "$rc" = 0 ] && [ ! -s "$sb/out" ] || p "same version: expected silent exit 0 (got $rc)"
  upd missing good.tar.gz; rc=$?
  [ "$rc" = 0 ] && [ "$(cat "$sb/inst/.rgm-version")" = "$sha1" ] || p "offline: expected exit 0, no change (got $rc)"
  upd sha good.tar.gz RGM_AUTO_UPDATE=0; rc=$?
  [ "$rc" = 0 ] && [ ! -e "$sb/inst/new-file" ] || p "RGM_AUTO_UPDATE=0: expected no update"
  upd sha cut.tar.gz; rc=$?
  if ! { [ "$rc" = 0 ] && [ ! -e "$sb/inst/new-file" ] && [ "$(cat "$sb/inst/.rgm-version")" = "$sha1" ] &&
    grep -q "couldn't download" "$sb/out"; }; then
    p "cut-off download: expected exit 0 with a warning and nothing swapped in (got $rc)"
  fi
  upd sha good.tar.gz STUB_INSTALL_RC=1; rc=$?
  [ "$rc" = 3 ] && [ "$(cat "$sb/inst/.rgm-version")" = "$sha1" ] && [ -e "$sb/inst/install-ran" ] ||
    p "failing install.sh: expected exit 3 and the old version recorded (got $rc)"
  rm -f "$sb/inst/new-file" "$sb/inst/install-ran"
  upd sha good.tar.gz; rc=$?
  out="$(cat "$sb/out")"
  [ "$rc" = 3 ] || p "update: expected exit 3 (play.sh restarts on it), got $rc"
  [ "$(cat "$sb/inst/new-file" 2>/dev/null)" = new ] || p "update: new file not swapped in"
  [ -e "$sb/inst/install-ran" ] || p "update: install.sh not run"
  [ "$(cat "$sb/inst/.rgm-version")" = "$sha2" ] || p "update: new version not recorded"
  grep -q "the user's own settings" "$sb/inst/scripts/env.local.sh" || p "update: env.local.sh not kept"
  [ -e "$sb/inst/stale-file" ] || p "update: deleted a file (stale files must stay)"
  case "$out" in *"Updated to ${sha2:0:7}"*) ;; *) p "update: no 'Updated to' message" ;; esac
  mkdir "$sb/inst/.git"
  upd sha good.tar.gz; rc=$?
  [ "$rc" = 0 ] && [ ! -s "$sb/out" ] || p "git checkout: expected skip (exit 0), got $rc"
  if [ -z "$problems" ]; then
    pass "update.sh in a sandbox" "update, same version, offline, cut-off download, failed install, opt-out, git checkout"
  else
    fail "update.sh in a sandbox" "${problems#; }"
    show "$sb/out"
  fi
  # play.sh must keep restarting itself on exit 3 (installed copies run their own update.sh).
  # shellcheck disable=SC2016  # literal text of play.sh
  if grep -q '\[ "$rc" = 3 \] && RGM_UPDATED=1 exec "$d/play.sh"' "$RGM_REPO/scripts/play.sh"; then
    pass "play.sh restarts after an update (exit 3)"
  else
    fail "play.sh restarts after an update (exit 3)" "the update.sh exit-3 contract changed"
  fi
  t1_app_update
  t1_backup
  t1_redact
  t1_unity_resolution
}

# fix_unity_resolution.py on a synthetic user.reg: flag and repair degenerate Unity
# Screenmanager sizes (e.g. 1x1 after a display change), leave healthy games and
# non-Rapsodo keys untouched, and stay idempotent.
t1_unity_resolution() {
  local sb="$WORK/unity_res" reg problems="" out rc
  mkdir -p "$sb"
  reg="$sb/user.reg"
  cat >"$reg" <<'EOF'
WINE REGISTRY Version 2

[Software\\OtherVendor\\TinyApp] 1700000000
"Screenmanager Resolution Height_h2627697771"=dword:00000001
"Screenmanager Resolution Width_h182942802"=dword:00000001

[Software\\Rapsodo\\DrivingRange] 1795198498
"Screenmanager Resolution Height_h2627697771"=dword:00000438
"Screenmanager Resolution Use Native_h1405027254"=dword:00000001
"Screenmanager Resolution Width_h182942802"=dword:00000780

[Software\\Rapsodo\\Practice_TargetRange] 1797641074
"Screenmanager Resolution Height_h2627697771"=dword:00000001
"Screenmanager Resolution Use Native_h1405027254"=dword:00000000
"Screenmanager Resolution Width_h182942802"=dword:00000001

[Software\\Rapsodo Studios\\Golf Simulation] 1795198519
"Screenmanager Resolution Height_h2627697771"=dword:00000000
"Screenmanager Resolution Width_h182942802"=dword:00000000
EOF

  rc=0
  out="$(python3 -I "$RGM_REPO/scripts/fix_unity_resolution.py" --check "$reg" 2>&1)" || rc=$?
  [ "$rc" = 1 ] || problems="$problems; --check expected exit 1 on corrupt reg (got $rc)"
  case "$out" in
    *"Practice_TargetRange"*"Golf Simulation"*) ;;
    *) problems="$problems; --check missed corrupt sections: $out" ;;
  esac
  case "$out" in
    *"DrivingRange"* | *"TinyApp"*) problems="$problems; --check flagged healthy/unrelated section" ;;
  esac

  python3 -I "$RGM_REPO/scripts/fix_unity_resolution.py" "$reg" >/dev/null 2>&1 ||
    problems="$problems; repair exited non-zero"
  python3 -I "$RGM_REPO/scripts/fix_unity_resolution.py" --check "$reg" >/dev/null 2>&1 ||
    problems="$problems; --check still failed after repair"

  # Unrelated vendor key must stay untouched, repaired Rapsodo keys must be 1920x1080 native.
  grep -A2 'OtherVendor\\\\TinyApp' "$reg" | grep -q 'dword:00000001' ||
    problems="$problems; modified non-Rapsodo section"
  grep -A3 'Rapsodo\\\\Practice_TargetRange' "$reg" | grep -q '"Screenmanager Resolution Width_h182942802"=dword:00000780' ||
    problems="$problems; Practice_TargetRange width not reset to 1920"
  grep -A3 'Rapsodo\\\\Practice_TargetRange' "$reg" | grep -q '"Screenmanager Resolution Use Native_h1405027254"=dword:00000001' ||
    problems="$problems; Practice_TargetRange Use Native not set to 1"
  grep -A3 'Rapsodo Studios\\\\Golf Simulation' "$reg" | grep -q 'Use Native_h1405027254"=dword:00000001' ||
    problems="$problems; Golf Simulation missing Use Native not inserted"

  # Second run must be a silent no-op.
  out="$(python3 -I "$RGM_REPO/scripts/fix_unity_resolution.py" "$reg" 2>&1)" ||
    problems="$problems; second run exited non-zero"
  [ -z "$out" ] || problems="$problems; second run was not silent: $out"

  if [ -z "$problems" ]; then
    pass "fix_unity_resolution.py repairs corrupt 1x1 resolutions"
  else
    fail "fix_unity_resolution.py repairs corrupt 1x1 resolutions" "${problems#; }"
  fi
}

# play.sh's two helpers for Rapsodo's self-update, against a sample log and a stub
# pgrep: spot the update, wait while the installer runs, and stop waiting once the new
# app runs or the installer is gone.
t1_app_update() {
  local sb="$WORK/appupdate" problems="" rc
  local setup='C:\x\super-app-clm-updater\pending\Rapsodo Golf-Windows-1.1.0-Setup.exe --updated --force-run'
  local app='C:\Program Files\RapsodoGolf\RapsodoGolf.exe --updated '
  mkdir -p "$sb"
  sed -n '/^app_updating() /,/^}/p' "$RGM_REPO/scripts/play.sh" >"$sb/fn.sh"
  printf 'DEBUG: [SL-758] update-not-available, proceeding to app\n' >"$sb/plain.log"
  printf 'DEBUG: [SL-758] calling quitAndInstall()\n' >"$sb/update.log"
  # $1 = log, $2 = command line the stub pgrep sees. Exit 142: still waiting after 3 s.
  # shellcheck disable=SC2016  # expanded by the inner bash
  au() {
    RGM_LOG="$sb/$1" RUNNING="$2" RGM_UPDATE_GRACE=1 with_timeout 3 bash -c '
      pgrep() { printf "%s\n" "$RUNNING" | grep -qE -- "$2"; }
      . "$0"; app_updating || exit 10; wait_for_update' "$sb/fn.sh" 2>/dev/null
  }
  au plain.log ""; rc=$?
  [ "$rc" = 10 ] || problems="$problems; normal quit taken for an update"
  au update.log "$setup"; rc=$?
  [ "$rc" = 142 ] || problems="$problems; didn't wait for the running installer ($rc)"
  au update.log "$app" || problems="$problems; updated app not recognized"
  au update.log "" || problems="$problems; kept waiting after the installer was gone"
  # shellcheck disable=SC2016  # literal text of play.sh
  grep -q 'RGM_APP_UPDATES=$updates RGM_UPDATED=1 exec "$d/play.sh"' "$RGM_REPO/scripts/play.sh" ||
    problems="$problems; play.sh no longer restarts after an app update"
  if [ -z "$problems" ]; then
    pass "play.sh restarts after Rapsodo's self-update"
  else
    fail "play.sh restarts after Rapsodo's self-update" "${problems#; }"
  fi
}

# backup.sh on a fake install: save, lose the folder, restore; never restore over a
# working install or into another install folder.
t1_backup() {
  local sb="$WORK/backup" problems="" home app
  home="$sb/home"
  app="$home/prefix/drive_c/Program Files/RapsodoGolf/RapsodoGolf.exe"
  mkdir -p "$(dirname "$app")"
  : >"$app"
  : >"$home/prefix/user.reg"
  echo signed-in >"$home/prefix/session"
  bk() { RGM_HOME="${2:-$home}" RGM_BACKUP_DIR="$sb/copy" RGM_BACKUP=1 "$RGM_REPO/scripts/backup.sh" "$1" >/dev/null 2>&1; }
  bk save || problems="$problems; save failed"
  echo changed >"$home/prefix/session"
  bk restore
  grep -q changed "$home/prefix/session" || problems="$problems; restored over a working install"
  rm -rf "$home"
  bk restore "$sb/other"
  [ ! -e "$sb/other" ] || problems="$problems; restored into another install folder"
  bk restore || problems="$problems; restore failed"
  [ -f "$app" ] && grep -q signed-in "$home/prefix/session" || problems="$problems; files not restored"
  rm -f "$app"
  bk save
  [ -f "$sb/copy/home/prefix/drive_c/Program Files/RapsodoGolf/RapsodoGolf.exe" ] ||
    problems="$problems; a broken install replaced the backup"
  bk restore
  [ -f "$app" ] && ls -d "$home".broken-* >/dev/null 2>&1 || problems="$problems; partial install not set aside"
  if [ -z "$problems" ]; then
    pass "backup.sh saves and restores the install"
  else
    fail "backup.sh saves and restores the install" "${problems#; }"
  fi
}

# The troubleshooter's report is meant to be posted: personal data must not survive.
t1_redact() {
  local out u
  u="$(id -un)"
  out="$(printf '%s\n' 'login someone@example.com' 'MLM2-ABC123-1.0-4.1.19' \
    '"serialNumber":"XY99887"' 'user_id=12345' '"latitude": 12.5' \
    "/Users/$u/Library" "C:\\users\\$u\\AppData" 'id 123e4567-e89b-12d3-a456-426614174000' \
    'DEBUG: device manager server start failed Error: exited with code 2' |
    "$RGM_REPO/scripts/doctor.sh" --redact)"
  if printf '%s' "$out" | grep -qE "example\.com|ABC123|XY99887|12345|12\.5|123e4567|[/\\]$u([/\\]|$)"; then
    fail "doctor.sh removes personal data" "$(printf '%s' "$out" | tr '\n' ' ')"
  elif ! printf '%s' "$out" | grep -q 'start failed Error: exited with code 2'; then
    fail "doctor.sh removes personal data" "removed the error line itself"
  else
    pass "doctor.sh removes personal data"
  fi
}

# Compile what install.sh / play.sh compile, with their flags, plus the tier 2 test
# programs. Outputs go to $WORK/bin for tier 2.
t1_compile() {
  local log="$WORK/compile.log"
  mkdir -p "$WORK/bin"
  if have clang; then
    if clang -O2 -Wall -o "$WORK/bin/launch" "$RGM_REPO/scripts/launcher.c" -DRGM_WINE="\"/nonexistent/wine\"" \
      -DRGM_PREFIX="\"/nonexistent/prefix\"" -DRGM_APP_DIR="\"/nonexistent/app\"" -DRGM_LOG="\"/dev/null\"" \
      -DRGM_APPNAME_DYLIB="\"/nonexistent/rgm-appname.dylib\"" >"$log" 2>&1; then
      pass "launcher.c compiles (50-make-launcher.sh flags)"
    else
      fail "launcher.c compiles (50-make-launcher.sh flags)"
      show "$log"
    fi
    if [ ! -f "$RGM_REPO/scripts/appname.c" ]; then
      :
    elif clang -O2 -Wall -arch x86_64 -arch arm64 -dynamiclib -framework CoreFoundation \
      -o "$WORK/bin/rgm-appname.dylib" "$RGM_REPO/scripts/appname.c" >"$log" 2>&1; then
      pass "appname.c compiles (50-make-launcher.sh flags)"
    else
      fail "appname.c compiles (50-make-launcher.sh flags)"
      show "$log"
    fi
  else
    skip "launcher.c and appname.c compile" "no clang (xcode-select --install)"
  fi
  if ! have "$MINGW"; then
    skip "Windows sources compile" "no $MINGW (brew install mingw-w64)"
    return
  fi
  if "$MINGW" -shared -O2 -s -o "$WORK/bin/GeolocationPlugin.dll" "$RGM_REPO/scripts/geolocation_stub.c" >"$log" 2>&1; then
    pass "geolocation_stub.c compiles (40-apply-patches.sh flags)"
  else
    fail "geolocation_stub.c compiles (40-apply-patches.sh flags)"
    show "$log"
  fi
  if "$MINGW" -municode -O2 -s -o "$WORK/bin/rgm-display-fix.exe" "$RGM_REPO/scripts/display_fix.c" \
    -luser32 -ladvapi32 -lntdll >"$log" 2>&1; then
    pass "display_fix.c compiles (48-build-display-fix.sh flags)"
  else
    fail "display_fix.c compiles (48-build-display-fix.sh flags)"
    show "$log"
  fi
  build_win_tests "$log"
}

# Repo hygiene: no Rapsodo binaries, installers, patched copies or videos; no personal
# data; scripts that are run directly stay executable.
t1_repo() {
  if ! git -C "$RGM_REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    skip "repo hygiene" "not a git checkout"
    return
  fi
  local log="$WORK/repo.log"
  if (cd "$RGM_REPO" && git ls-files -z | python3 -I -c '
import sys
bad = []
for name in sys.stdin.buffer.read().split(b"\0"):
    if not name:
        continue
    n = name.decode("utf-8", "replace")
    low = n.lower()
    if low.endswith((".exe", ".dll", ".zip", ".7z", ".asar", ".mp4", ".mov", ".m4v", ".dxvk-cache", ".orig")) or ".tar." in low:
        bad.append(n + " (file type)")
        continue
    try:
        head = open(name, "rb").read(6)
    except OSError:
        continue
    if head[:2] == b"MZ" or head[:4] == b"PK\x03\x04" or head == b"7z\xbc\xaf\x27\x1c" or head[:2] == b"\x1f\x8b":
        bad.append(n + " (binary or archive)")
print("\n".join(bad))
sys.exit(1 if bad else 0)
') >"$log" 2>&1; then
    pass "no binaries, archives or videos tracked"
  else
    fail "no binaries, archives or videos tracked"
    show "$log"
  fi
  # Monitor serials (MLM2-<serial>), account ids from logs, home folders with a real name.
  # shellcheck disable=SC2016  # literal $USER placeholder
  if (cd "$RGM_REPO" && git grep -n -I -E 'M2P[0-9]{5,}|"user_id": ?"[0-9]+"|/Users/[A-Za-z0-9_.-]+/' -- . |
    grep -v -E '/Users/(<you>|you|USER|\$USER|\.\.\.)/') >"$log" 2>&1; then
    fail "no personal data (serials, account ids, home folders)"
    show "$log"
  else
    pass "no personal data (serials, account ids, home folders)"
  fi
  local mode f bad=""
  while read -r mode _ _ f; do
    [ "$f" = scripts/env.sh ] || [ "$mode" = 100755 ] || bad="$bad $f"
  done < <(cd "$RGM_REPO" && git ls-files -s -- 'scripts/*.sh' 'bootstrap.sh')
  if [ -z "$bad" ]; then pass "scripts are executable"; else fail "scripts are executable" "not executable:$bad"; fi
}

tier1() {
  t1_shellcheck
  t1_python
  t1_node
  t1_patchers
  t1_update
  t1_compile
  t1_repo
}
