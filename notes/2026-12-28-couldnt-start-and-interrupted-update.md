# 12/28/2026: "Rapsodo Golf couldn't start ... antivirus" (two Reddit users)

All on APFS clones; the owner's install was not touched.

- The card's "blocked" text = deviceManagerServer.exe failed to spawn or exited before
  it was ready. Reproduced: with a damaged libzmq.dll the app logs `exited with code
  3221225781` (0xC0000135) and `failure reason blocked`. A missing DLL makes the service
  exit the same way. Wine names the file, but the launcher's `WINEDEBUG=-all` hid that.
- Service still starts: signed out / no data, offline, app.db truncated, garbage or
  empty, dwapp.db garbage, ports 8080 + 9090 taken, stock libzmq. Read-only data folder:
  exits, but with the "in use" text.
- App 1.3.0 (12/14/2026) is fine: patched, it starts. Its libzmq.dll is the same 4.3.5
  build, now signed (same unsigned hash), so issue 8's Fix 1 FAIL was a false alarm.
  Fix 12's window-size and no-maximize edits don't apply to 1.3.0 (warn-only; open).
- Which library fails on the reporters' Macs, and why, is not known: needs their report.

Separate bug: reopening the app while Rapsodo's updater ran made play.sh's
`wineserver -k` kill it mid-copy. Libraries and the V8 snapshot files go missing, and the
app doesn't open at all (no card). Now play.sh waits for the updater; tested 1.1.0 -> 1.3.0.

Changes: launcher.c `WINEDEBUG=-all,err+module`; doctor.sh shows those lines, and no
longer reports failure on a Mac without a crash-reports folder; the release check hashes
libzmq without its signature. New installs: PR 6 (Wine download URL 404 since 11/30).
