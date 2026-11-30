# 11/26/2026: app didn't launch, install folder gone

- Symptom: Dock app did nothing useful. heal log: "app not installed"; usblink log:
  missing tetherkit-cli.
- `RGM_HOME` (`~/Library/Application Support/RapsodoGolf-Wine11`) didn't exist. Not in
  the Trash, not found elsewhere in the home folder. Cause unknown.
- Fix: `scripts/install.sh ~/Downloads/RapsodoGolfSetup.zip` (exit 0). Wine prefix is
  new, so Rapsodo sign-in and game downloads are lost.

## Found on the way: app self-update on first launch ends play.sh
- The fresh 1.0.0 downloaded an update and relaunched itself (`--updated`). Right after,
  no play.sh process was left, so the updated app ran without the patches being re-applied
  or the watcher / display helper.
- Workaround: `wineserver -k`, open the Dock app again; all patches applied to the
  updated app and it reported `update-not-available`.

## Fix (play.sh)
- Cause: the update quits the app, so play.sh's `wait` returned and the script ended.
- play.sh now spots `[SL-758] calling quitAndInstall` in the app log, waits for
  `RapsodoGolf.exe --updated` (or the installer to be gone), then re-execs itself.
- First attempt used a 300 s timeout and failed the real test: the installer ends on a
  **Finish** button ("Run Rapsodo Golf" checked) and waits for a click. No timeout now;
  iTerm tells the user to click Finish.
- Tested on an APFS clone of the install downgraded to 1.0.0: update 1.0.0 -> 1.1.0,
  Finish clicked by a small Win32 helper, play.sh restarted, all patches applied to
  1.1.0, app up with its flags. Installer closed without starting the app: stub test only.
- compat check and tier 1 updated. Monitor not involved / not tested.

## 11/30/2026
- Mid-session game patch confirmed with a real download: Driving Range 1.16.0 was
  patched while the app ran (heal log).
- `scripts/backup.sh` added (clone to `~/.rapsodo-golf-backup`, restore when the app is
  missing). Tier 1 covers it on a fake install; not yet restored on a real one.
