<div align="center">

<img src="docs/hero.svg" alt="Rapsodo Golf on Mac: the Windows-only PC app, running on your Mac" width="100%">

**[Install](#install)** · **[Play](#play)** · **[Troubleshooting](#troubleshooting)** · **[How it works](#how-it-works)**

![Tested on macOS 26 and 27](https://img.shields.io/badge/tested-macOS%2026%20%7C%2027-000?logo=apple)
![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-M1%2B-000?logo=apple)
![MLM2PRO over USB-C](https://img.shields.io/badge/MLM2PRO-USB--C-2ea44f)
![Status](https://img.shields.io/badge/status-beta-yellow)
![Unofficial](https://img.shields.io/badge/Rapsodo-unofficial-lightgrey)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

<a href="https://www.buymeacoffee.com/aerstrike"><img src="https://img.shields.io/badge/Buy%20me%20a%20coffee-FFDD00?style=for-the-badge&logo=buy-me-a-coffee&logoColor=black" alt="Buy me a coffee"></a>

</div>

## Your MLM2PRO, your Mac, no Windows PC.

Rapsodo only ships **Rapsodo Golf for PC** for Windows. This project runs it on an
Apple Silicon Mac under Wine, fixes the parts that break, and gives you a normal
Mac app to open. Plug the monitor in over USB-C and play.

<div align="center">

| | Step | What happens |
|:---:|---|---|
| **01** | Install | One script sets up Wine, Rapsodo's app and the fixes. |
| **02** | Plug in | MLM2PRO on USB-C, powered on. |
| **03** | Play | Open **Rapsodo Golf on Mac**, sign in, hit balls. |

</div>

### On a Mac

<p align="center">
  <img src="docs/screenshots/range.jpg" alt="Driving Range running on a Mac, connected to the MLM2PRO" width="100%">
</p>

<p align="center"><sub>Driving Range, armed and waiting for a shot</sub></p>

<p align="center">
  <img src="docs/screenshots/home.jpg" alt="Rapsodo Golf home screen on a Mac, monitor connected" width="100%">
</p>

<p align="center"><sub>Home screen, monitor connected (green link icon, top right)</sub></p>

### Status

| | |
|---|---|
| ✅ **Works** | App opens, finds the monitor, signs in, runs firmware updates (tested 4.1.9 → 4.1.19). Alignment shows both live camera views (Shot Vision and Impact Vision, ~18–20 fps; tested with the monitor 10/26/2026). Driving Range opens, connects and arms the monitor. |
| 🟡 **Not confirmed yet** | Shot capture over a full session (the monitor dropped out twice in testing). |
| 🖥️ **Tested on** | macOS 26.6 and 27.0.1, M4 Mac, Rapsodo Golf 1.0.0 |

> [!NOTE]
> **Unofficial.** This is a community project, not made or endorsed by Rapsodo.
> It contains scripts and patches only, no Rapsodo files: you download the app from
> Rapsodo yourself, and the patches are applied to your own copy. A Rapsodo update
> can break it at any time. Use at your own risk.

## What you need

- A Mac with Apple Silicon (M1 or later).
- An MLM2PRO and a USB-C cable.
- A Rapsodo account with a membership that includes the PC app. Rapsodo says the
  PC app needs a Core membership ([Rapsodo Golf for PC](https://rapsodo.com/pages/rapsodo-studios-for-pc)).
- About 3 GB of disk space, plus 2–5 GB for each game you download from inside the
  app (Driving Range is about 4 GB).
- Your Mac password (or Touch ID) each time you play. See [Skip the password](#skip-the-password).

## Install

1. **Download the Rapsodo app.** On
   [Rapsodo's PC app page](https://rapsodo.com/pages/rapsodo-studios-for-pc), click
   **Download PC App**. You get `RapsodoGolfSetup.zip` (about 240 MB) in Downloads.
   Don't unzip it.

2. **Paste this into Terminal** (Applications → Utilities → Terminal) and press
   Return:

   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/wtabor/rapsodo-golf-on-mac/main/bootstrap.sh)"
   ```

   It finds the Rapsodo download, puts this project in `~/rapsodo-golf-on-mac` (keep
   that folder: the app runs scripts from it), sets everything up and creates
   **Rapsodo Golf on Mac** in Applications. Type your Mac password if it asks.
   After the first install it no longer needs the zip and never reinstalls (or
   downgrades) Rapsodo's app.

**Updates are automatic.** Each time you open the app it checks GitHub (well under
a second); when there's a newer version it downloads it and re-runs the setup
before starting (a minute or so, log: `~/Library/Logs/RapsodoGolf-update.log`).
Offline, it starts the version you have. Installed before 10/26/2026? Run the
install command once more to get this. To turn it off, put `RGM_AUTO_UPDATE=0` in
`scripts/env.local.sh` (see [Your location](#play) for that file) and update by
running the install command again.

<details>
<summary>What the installer adds to your Mac</summary>

Anything you already have is skipped.

- **Rosetta 2**, Apple's Intel translator. Wine is an Intel program.
- **[Homebrew](https://brew.sh/)**, which also brings Apple's command-line
  developer tools.
- **mingw-w64, cmake, libusb** from Homebrew, to build the patched pieces.
- **[iTerm](https://iterm2.com/)**, which starts the app (see [Why iTerm](#why-iterm)).
- **[GStreamer](https://gstreamer.freedesktop.org/)** (its official macOS runtime, in
  `/Library/Frameworks`), which Wine needs to play video in the games.
- **Wine**, **DXVK** and Rapsodo's app, all inside
  `~/Library/Application Support/RapsodoGolf-Wine11/`.

</details>

## Play

1. Plug the MLM2PRO into the Mac with USB-C and turn it on.
2. Open **Rapsodo Golf on Mac** from Applications (drag it to the Dock to keep it
   handy). It opens an iTerm window that starts everything.
3. Type your Mac password when iTerm asks. The Rapsodo app opens once the monitor
   is connected; sign in with your Rapsodo account.

**First launch only**, macOS asks for two permissions. Allow both:

- **Let `bash` control iTerm** (Automation). If you miss it, the app says
  "Could not open iTerm": turn on iTerm under **bash** in System Settings →
  Privacy & Security → Automation, then open the app again.
- **Let iTerm find devices on your local network.** If you never see this prompt
  or missed it, make sure iTerm is on in System Settings → Privacy & Security →
  Local Network. Without it the Rapsodo app can't find the monitor.

**Your location (games only).** The games ask for a location and won't play without
one; this project answers for them with a fixed position. Set yours once:

```bash
cp ~/rapsodo-golf-on-mac/scripts/env.local.sh.example ~/rapsodo-golf-on-mac/scripts/env.local.sh
open -e ~/rapsodo-golf-on-mac/scripts/env.local.sh
```

Put in your latitude, longitude and altitude (meters) and save. Without it the
games use 0/0. Also set the game's own **Elevation** (Settings → Required): that one
drives ball flight.

**Smoother games (optional, needs CrossOver).** The games' graphics normally go
through DXVK and MoltenVK, which is slow on Apple GPUs: Target Range ran at about
10 fps at 1920×1080 on a base M4. With [CrossOver](https://www.codeweavers.com/crossover)
(paid; 14-day trial) in /Applications, the games can run in CrossOver's Wine with
DXMT, which draws straight to Metal: about 39 fps on the same Mac and screen. The
Rapsodo app itself stays where it is. Turn it on in `scripts/env.local.sh`:

```bash
RGM_GAME_RUNTIME=crossover
RGM_GAME_HUD=1   # optional: frame-rate overlay in the games
```

The next launch sets it up (a CrossOver bottle named `rapsodo-games`). Remove the line
to go back. How it works: [`scripts/49-game-runtime.sh`](scripts/49-game-runtime.sh).

## Backup

The launcher keeps a copy of the whole install (your Rapsodo sign-in, settings and
downloaded games) in `~/.rapsodo-golf-backup`, refreshed when the app starts and quits.
If the install folder goes missing, opening the app restores it. The copy takes almost
no extra disk space. It isn't an off-computer backup. To remove everything for good,
delete that folder too.

## Troubleshooting

Start with the troubleshooter. It checks the usual causes and saves a report to your
Desktop with emails, serials and your user name removed. It changes and sends nothing.

```bash
~/rapsodo-golf-on-mac/scripts/doctor.sh
```

| You see | Do this |
|---|---|
| iTerm says **Rosetta 2 is not installed** (common after a macOS update) | Run `sudo softwareupdate --install-rosetta --agree-to-license`, then open the app again. Allow the iTerm prompt again if it comes back. |
| **Could not open iTerm** | System Settings → Privacy & Security → Automation → turn on iTerm under **bash**. Open the app again. |
| A **Rapsodo Golf Setup** window appears (Rapsodo updating its app, typically on the first launch) | Let it finish, then click **Finish**; it may be behind other windows. The launcher then restarts the app with the fixes. |
| iTerm says **Monitor not connected yet** | The app starts anyway. The monitor turns itself off when idle: press its power button. After a replug it can take about 60 seconds to answer, then connect from the app. |
| **The device manager could not start** | The launcher retries this on its own (up to 3 tries). If iTerm says it still failed, open an issue and attach `~/Library/Logs/RapsodoGolf-Wine-failed.log`. |
| The Rapsodo app says **Device not found** | Wait a minute and retry. Check `~/Library/Logs/RapsodoGolf-usblink.log` for `feth0 DHCP (re)requested`. |
| Mid-session the app or game says **Device not connected**, but the monitor is on and plugged in | The USB link restarts itself (the log says `USB receive stalled; restarting TetherKit`) and the app reconnects within about 30 seconds. If it doesn't, unplug and replug the USB-C cable. |
| Alignment says **Alignment Couldn't Start** ("a problem while connecting to your device cameras") | Open the app again (it updates itself; if you installed before 10/26/2026, run the install command again first): it installs the video server alignment needs. If it still fails, open an issue and attach `~/Library/Logs/RapsodoGolf-Wine.log` before reopening the app. |
| Alignment's camera view looks like a **blank gray surface** | That's the real camera, zoomed in. The app shows only the area around the hitting box, so if the monitor is aimed at a ceiling or wall it looks blank. Set it up on the floor facing the ball as the app's instructions say. |
| In a game the monitor's light turns **red** and it never connects | Red means "ready to connect": the game couldn't connect. A game downloaded while the app is open gets its fixes a few seconds after the download finishes; if you started it right away, close the game and start it again. If it still happens, open an issue with `~/Library/Logs/RapsodoGolf-heal.log`. |
| The app and game **freeze** (game clock stops, nothing responds), e.g. after turning the monitor off and on during a game | Wine itself crashed. iTerm says **Wine crashed** and restarts the app on its own within about 20 seconds. If it keeps happening, open an issue and attach `~/Library/Logs/RapsodoGolf-Wine-crashed.log` and Wine's newest crash report (the newest `wineserver` entry under **Crash Reports** in the **Console** app). |
| After plugging in or unplugging a monitor, a fullscreen game is the **wrong size** or the **cursor can't reach** part of the screen | Nothing to do in most cases: the display helper repairs Wine's screen layout within a few seconds, and games started afterwards fit the screen. A game that was already open may need closing and starting again. |
| The Driving Range's **swing video** doesn't play or stays blank | Open the app again so it updates (it installs GStreamer, which Wine needs for video, and fixes how the games play video; macOS asks for your password once). If you installed before this fix and it doesn't ask, run the install command again. |
| A game says **Failed to initialize player / DirectX 11** | Run `~/rapsodo-golf-on-mac/scripts/45-install-dxvk.sh`, then start the game again. |
| Making the app's window smaller **cuts off** part of the app | Open the app again so it updates (it lets the window shrink and scales the page to fit, and it keeps the size you give it, also after a game). |
| Something broke after Rapsodo updated itself | Open the app again: it re-applies every fix on each launch. To do it by hand: `~/rapsodo-golf-on-mac/scripts/40-apply-patches.sh` then `~/rapsodo-golf-on-mac/scripts/45-install-dxvk.sh`. |
| The first sign-in times out | Nothing to do: the app retries on its own and the retry works. |

Game music can only be turned off inside each game's own settings.

## Skip the password

The USB link needs administrator rights each session, because macOS has no driver
for the MLM2PRO's USB network connection and the replacement
([TetherKit](https://github.com/XiaoMiku01/TetherKit)) must run as root. Pick one:

| Option | Each session | What runs as root |
|---|---|---|
| **Password** (default) | type your Mac password | TetherKit, only while you play |
| **Touch ID** (recommended) | touch the sensor | same as Password |
| **Always on** | nothing | TetherKit, all the time from boot |

**Touch ID** uses Apple's `sudo_local` hook ([macOS 14 Sonoma and
later](https://sixcolors.com/post/2023/08/in-macos-sonoma-touch-id-for-sudo-can-survive-updates/)).
It survives macOS updates and applies to every `sudo` on your Mac, not only this
project:

```bash
sudo sed 's/^#auth/auth/' /etc/pam.d/sudo_local.template | sudo tee /etc/pam.d/sudo_local
```

Check it with `sudo -v` in a new Terminal tab: you should get a Touch ID prompt.
Undo with `sudo rm /etc/pam.d/sudo_local`. It falls back to the password when Touch
ID isn't available (lid closed, external keyboard without Touch ID).

**Always on** installs TetherKit as a LaunchDaemon. Updates don't refresh that copy:
when the installer or an update prints "the always-on USB link still runs an older
version", run the command it shows. No prompt at all, but a small
third-party USB driver then runs as root all the time, which is more attack surface
(for example a malicious USB device posing as the monitor). It runs root-owned
copies in `/usr/local/libexec/rapsodo-golf-on-mac/` and logs to
`/Library/Logs/RapsodoGolf-usblink.log`.

```bash
sudo ~/rapsodo-golf-on-mac/scripts/60-install-usb-daemon.sh              # install
sudo ~/rapsodo-golf-on-mac/scripts/60-install-usb-daemon.sh --uninstall  # remove
```

## Why iTerm

The Rapsodo app finds the monitor over mDNS, and macOS's Local Network privacy
only allows that for apps the user has approved. Wine's programs are unsigned, so
macOS never asks and silently blocks them. Started from iTerm, the app inherits
iTerm's permission. That's why the Mac app hands off to iTerm instead of starting
Wine itself.

## How it works

For developers. The full investigation, including dead ends, is in
[notes/2026-10-19-rapsodo-golf-pc-app-on-mac.md](notes/2026-10-19-rapsodo-golf-pc-app-on-mac.md);
`docs/architecture.html` is a diagram you can open in a browser after cloning.

| Layer | Piece |
|---|---|
| Windows runtime | [Gcenx wine-staging 11.16](https://github.com/Gcenx/macOS_Wine_builds/releases/tag/11.16) (unsigned build) |
| USB-C link | The MLM2PRO is a USB **RNDIS** network gadget (`2207:0019`). macOS has no RNDIS driver, so [TetherKit](https://github.com/XiaoMiku01/TetherKit) (userspace, no kext) bridges it. The monitor runs DHCP: it's `192.168.36.1`, the Mac gets `192.168.36.x`. |
| Fix 1 | Rebuilt `libzmq.dll` (4.3.5) without the 1 MB loopback "slow start" send that deadlocks under Wine → [`patches/`](patches/libzmq-4.3.5-no-fdpair-slowstart.patch) |
| Fix 2 | 1-byte patch in `deviceManagerServer.exe`: Go's `SIO_UDP_NETRESET` (unimplemented in Wine) → `SIO_UDP_CONNRESET`, so the CoAP certificate request and authentication work → [`scripts/patch_devicemanager.py`](scripts/patch_devicemanager.py) |
| Fix 3 | Unity games (Driving Range etc.) need D3D11; Wine's wined3d can't create the device on macOS. [DXVK-macOS](https://github.com/Gcenx/DXVK-macOS) (D3D11 → Vulkan → MoltenVK) is enabled per game exe → [`scripts/45-install-dxvk.sh`](scripts/45-install-dxvk.sh) |
| Fix 4 | Games ask WinRT `Geolocator` for a location, which Wine never grants. A stub `GeolocationPlugin.dll` reports `RGM_GEO_LAT` / `RGM_GEO_LON` / `RGM_GEO_ALT` → [`scripts/geolocation_stub.c`](scripts/geolocation_stub.c) |
| Fix 5 | Alignment's camera view needs [MediaMTX](https://github.com/bluenviron/mediamtx). The app unzips it with PowerShell, which Wine only stubs, and MediaMTX (Go) hits the same `SIO_UDP_NETRESET` problem as Fix 2. The installer puts a checked, patched copy where the app looks → [`scripts/47-install-mediamtx.sh`](scripts/47-install-mediamtx.sh) |
| Fix 6 | The app's Chromium under Wine plays only the keyframes of the multi-slice H.264 the app's ffmpeg makes (~1 fps). A same-length edit in `app.asar` adds `-x264-params sliced-threads=0:threads=4` → [`scripts/patch_alignment_ffmpeg.py`](scripts/patch_alignment_ffmpeg.py) |
| Fix 7 | Less background load: every Windows process Wine starts is analyzed by macOS (`ecosystemd`), and the app started three a second during games just to check the game was still open (plus a Wi-Fi check that can't work under Wine every 15 s). Same-length edits in `app.asar` slow those to 60 s and 1 h → [`scripts/patch_app_polls.py`](scripts/patch_app_polls.py) |
| Fix 8 | TetherKit kept one CPU core at 100% even with no traffic (its receive thread spun on `sched_yield()`). A two-line patch makes it sleep 500 µs when idle: ~1% idle, ~4% while streaming both cameras → [`patches/tetherkit-rx-idle-sleep.patch`](patches/tetherkit-rx-idle-sleep.patch) |
| Fix 9 | After a monitor is unplugged or plugged in while Wine runs, Wine keeps a stale screen layout, so fullscreen games use the wrong size and the cursor can't reach part of the screen (Driving Range even saved a 1×1 size and crashed at every start). A small helper watches next to the app and repairs the layout after each change; the fixes step also resets a game's saved size if it's tiny → [`scripts/display_fix.c`](scripts/display_fix.c), [`scripts/48-build-display-fix.sh`](scripts/48-build-display-fix.sh) |
| Fix 10 | Wine plays video (Media Foundation, which Unity's video player uses) through [GStreamer](https://gstreamer.freedesktop.org/), which this Wine build expects as `GStreamer.framework`. Without it the Driving Range's swing video can't even be opened. The installer adds GStreamer's official universal runtime → [`scripts/46-install-gstreamer.sh`](scripts/46-install-gstreamer.sh) |
| Fix 11 | Even with GStreamer, the swing video stayed blank. Unity passes each video frame between two Direct3D devices, which DXVK on a Mac can't do, so the fixes step makes each game's `UnityPlayer.dll` decode video into ordinary memory instead (one renamed function name) → [`scripts/patch_unity_video.py`](scripts/patch_unity_video.py). And Wine's default MP4 reader gets the frame times of these videos wrong, so Unity skipped every frame; the installer switches Wine to its newer, FFmpeg-based reader → [`scripts/46-install-gstreamer.sh`](scripts/46-install-gstreamer.sh) |
| Fix 12 | The app's window couldn't be made smaller: the app sets its minimum size to the whole screen and maximizes its window, and Wine doesn't pass a resize of a maximized window on to it, so a smaller Mac window just cropped the page. Same-length edits in `app.asar` open it as a normal window the size of the screen (minimum 800×450), stop the maximizing, and zoom the page down to fit → [`scripts/patch_app_window.py`](scripts/patch_app_window.py) |
| Fix 13 | The games' Extended Screens panel never saw a second display ("Second screen not detected"): Wine always tells Windows programs the display layout is "laptop screen only", even with two screens. The installer patches Wine to say "extended" when two or more displays are active → [`scripts/patch_wine_topology.py`](scripts/patch_wine_topology.py). The game's Mirror/Extend buttons still don't change your Mac's arrangement; set that in System Settings → Displays |
| Games on DXMT (opt-in) | With `RGM_GAME_RUNTIME=crossover`, each game's exe is replaced by a small stand-in. The app starts it as usual; it asks [`scripts/game-runner.sh`](scripts/game-runner.sh) to run the real game in a CrossOver bottle with DXMT (Direct3D 11 straight to Metal, ~4× DXVK here) and stays up until the game exits, so the app sees a normal game → [`scripts/49-game-runtime.sh`](scripts/49-game-runtime.sh), [`scripts/game_runner.c`](scripts/game_runner.c) |
| UI | Electron runs with `--no-sandbox --disable-gpu --disable-gpu-compositing --in-process-gpu` |
| Names | The app and each game show under their own names (Rapsodo Golf, Driving Range, ...) in the Dock, Command-Tab and Force Quit, not "wine": a small library the launcher loads into Wine renames each process → [`scripts/appname.c`](scripts/appname.c) |

Each game ships its own `libzmq.dll`, `deviceManagerServer.dll` and
`GeolocationPlugin.dll`, so [`scripts/40-apply-patches.sh`](scripts/40-apply-patches.sh)
patches those too. [`scripts/play.sh`](scripts/play.sh) re-runs it,
`45-install-dxvk.sh`, `47-install-mediamtx.sh`, `48-build-display-fix.sh` and
`49-game-runtime.sh` on every
launch (about 4 seconds), because Rapsodo updates and new game downloads undo them.
While the app runs, it also patches any game downloaded during the session, runs the
display helper (Fix 9), and restarts the app if Wine itself crashes.

### When Rapsodo updates its app

Rapsodo's app updates itself from a public feed. A daily GitHub workflow
([`.github/workflows/rapsodo-app-watch.yml`](.github/workflows/rapsodo-app-watch.yml))
reads that feed; for each new release it downloads the installer, checks its hash,
unpacks it and checks a copy of everything Fixes 1, 2, 5, 6 and 7 patch or depend on,
plus the folders and log lines the scripts rely on
([`scripts/rapsodo-compat-check.py`](scripts/rapsodo-compat-check.py)), then opens an
issue labelled `rapsodo-release` with the result. To check by
hand (needs 7-Zip: `brew install p7zip`):

```bash
python3 ~/rapsodo-golf-on-mac/scripts/rapsodo-compat-check.py
```

It doesn't run Wine, the games or the monitor, and game updates (which come through
the signed-in app) aren't covered.

### Testing

Every push to `main` reaches every user the next time they open the app, so test
first. [`scripts/test.sh`](scripts/test.sh) runs in tiers; a check whose prerequisite
is missing says SKIP, not FAIL:

| Tier | Checks | Needs | Time |
|---|---|---|---|
| 1 | shellcheck, Python syntax (yours and macOS's 3.9), each binary patcher on copies of your installed files (patch, re-run, revert), `update.sh` in a sandbox, C sources compile, no binaries or personal data in git | nothing; patcher checks use your install | ~20 s |
| 2 | Small Windows programs under your Wine: D3D11 through DXVK, the patched libzmq (with CURVE), MediaMTX's UDP listeners, the location stub, Wine's display layout, Media Foundation reading synthetic B-frame videos the way the games do | an install; runs next to an open app | ~20–30 s |
| 3 | Starts Rapsodo's app with a DevTools port, checks the page, starts and closes each downloaded game, quits the app. Stays out of your way: its windows are minimized and hidden as they appear (a second-long flash at most, never taking the keyboard), games run in a 640×360 window, and each game's saved settings are put back afterwards. `RGM_TEST_SHOW=1` shows everything instead | the app closed first | ~4 min for 5 games |
| 4 | Finds, connects to and signs in to the monitor, alignment camera views; prints a checklist for shots | MLM2PRO on USB; run from iTerm | ~1 min |

```bash
scripts/test.sh              # tiers 1 and 2
scripts/test.sh 3 4          # the app, the games and the monitor (from iTerm)
scripts/install-test-hook.sh # optional: `git push` to main runs tiers 1 and 2 first
```

The hook tests the exact commit being pushed and blocks the push if anything fails.
To push anyway once: `RGM_SKIP_TESTS=1 git push`.

### Built on

<div align="center">

| [Wine](https://github.com/Gcenx/macOS_Wine_builds) | [DXVK-macOS](https://github.com/Gcenx/DXVK-macOS) | [TetherKit](https://github.com/XiaoMiku01/TetherKit) | [libzmq](https://github.com/zeromq/libzmq) |
|:---:|:---:|:---:|:---:|
| runs the Windows app | D3D11 for the games | USB-C network link | patched to stop a Wine deadlock |

</div>

## Open source

- **No Rapsodo files in this repo.** `.gitignore` blocks `*.exe`, `*.dll`, `*.zip`;
  patched DLLs and the app icon are produced on your Mac at install time.
- **Third-party pieces** are downloaded or built from their own projects, under
  their own licenses: [Gcenx's Wine builds](https://github.com/Gcenx/macOS_Wine_builds),
  [TetherKit](https://github.com/XiaoMiku01/TetherKit),
  [DXVK-macOS](https://github.com/Gcenx/DXVK-macOS),
  [MediaMTX](https://github.com/bluenviron/mediamtx) and
  [libzmq](https://github.com/zeromq/libzmq) (rebuilt with the patch in `patches/`).
- **Your location** stays in the gitignored `scripts/env.local.sh`, never in `env.sh`.
- **License:** [MIT](LICENSE), except the libzmq patch in `patches/`, which is
  [MPL-2.0](https://mozilla.org/MPL/2.0/) like libzmq itself.

## Legal

- **Trademarks.** Rapsodo, MLM2PRO and Rapsodo Golf are trademarks of Rapsodo. This
  project is not affiliated with, endorsed by or supported by Rapsodo; the names are
  used only to say what it works with.
- **Rapsodo's terms.** The installer modifies your own installed copy of Rapsodo's
  app (it swaps in a rebuilt `libzmq.dll`, patches one byte in
  `deviceManagerServer.exe`, edits the alignment video settings and two background
  check timers in `app.asar`, and replaces `GeolocationPlugin.dll` in the games).
  Rapsodo's [Terms of Use](https://rapsodo.com/pages/terms-of-use) prohibit
  modifying their software. Read them and decide for yourself; using this project
  is your choice and your responsibility.
- **No warranty.** Provided as is, with no warranty of any kind (see [LICENSE](LICENSE)).
  Rapsodo can change or block their app at any time.

<div align="center">

**Saved you from buying a Windows PC?**

<a href="https://www.buymeacoffee.com/aerstrike"><img src="https://img.shields.io/badge/Buy%20me%20a%20coffee-FFDD00?style=for-the-badge&logo=buy-me-a-coffee&logoColor=black" alt="Buy me a coffee"></a>

</div>
