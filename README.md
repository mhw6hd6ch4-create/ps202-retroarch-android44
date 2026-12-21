# PS202 (Android 4.4 "R36S clone"): RetroArch that actually works

These are notes, configs and prebuilt cores for the **PS202** handheld. It looks like an R36S but runs **Android 4.4.2**:

- MediaTek MT6572 SoC, Mali-400 GPU
- about 470 MB of RAM, 640×480 screen
- input device `mtk-kpd`

ArkOS and ROCKNIX do not run on it.

Everything here was tested on one unit (December 2026) with **RetroArch 1.22.2** (the F-Droid build). You need a PC with `adb`; USB debugging was already on.

> Download: see **[Releases](../../releases)** for the cores and the launcher APK.

---

## 1. "Failed to open libretro core" / PS1 games crash

The cores from RetroArch's **Core Downloader** are built for **Android 5+** (API 21). On 4.4 they fail to load because the system libc is missing functions such as `getauxval`, `posix_fadvise`, `__strncpy_chk2`, `rand` and `atof`. No RetroArch setting fixes this.

**Fix:** use cores built for API 16. They are in the Releases, or you can build them yourself with [`cores/build-cores.sh`](cores/build-cores.sh).

| System | Core | Notes |
|---|---|---|
| PlayStation | `pcsx_rearmed` | unmodified |
| NES | `fceumm` | unmodified |
| Nintendo DS | `desmume2015` | unmodified, slow but playable in 2D-heavy games |
| SNES | `snes9x` | [patch](cores/patches/snes9x-posix-stubs.patch): no-op `posix_fadvise`/`posix_fallocate` |
| Arcade / Neo Geo | `fbneo` | [patch](cores/patches/fbneo-getauxval.patch): no `getauxval`. Neo Geo games need your own `neogeo.zip` BIOS |

The cores the vendor shipped also work: gpsp (GBA), genesis_plus_gx_wide, tgbdual and snes9x2005.

**N64 does not work.** `mupen64plus_next` (GLES2) crashes on the Mali-400, and `parallel_n64` does not build for API 16.

### Installing cores: the important part

RetroArch on Android **only** loads cores from its private folder `/data/data/com.retroarch/cores`. Changing the core directory doesn't help: playlists will keep launching the broken copy. Install the cores like this:

1. In `retroarch.cfg`, set `menu_show_core_updater = "true"`.
2. Copy the `.so` files to `RetroArch/downloads/`.
3. Go to **Load Core → Install or Restore a Core** and pick each file.
4. Optional: set `menu_show_core_updater = "false"` again. This hides the downloader, so nobody re-downloads the broken cores.

## 2. Buttons

The vendor autoconfig has problems:

- the face buttons are rotated
- R is mapped to L2
- L2, R2, L3 and R3 are missing

[`config/autoconfig/android/mtk-kpd.cfg`](config/autoconfig/android/mtk-kpd.cfg) fixes this. I rebuilt it by testing every button with `getevent`. Copy it over the vendor file in `RetroArch/autoconfig/android/`.

The printed labels follow the Nintendo layout: A right, B bottom, Y left, X top.

### Left stick as d-pad

[`config/remaps/`](config/remaps/) has core remaps that make the **left stick act as the d-pad** (`input_player1_analog_dpad_mode = "1"`). Copy them to `RetroArch/config/remaps/`.

For PS1 games that need real analog (Spyro, Gran Turismo 2, Metal Gear Solid...), use a per-game remap with the DualShock device. The example file in `PCSX-ReARMed/` shows how: rename it to the exact game file name, without the extension.

### On-screen buttons

Turn off the overlay: `input_overlay_enable = "false"`.

## 3. Menu too small

XMB at 640×480 is tiny. These settings work well:

```
xmb_layout = "2"
menu_scale_factor = "1.100000"
```

The handheld layout (`2`) at 1.4 is far too big, and the default at 0.75 is unreadable.

I also hid the menus I don't need:

```
content_show_netplay = "false"
content_show_images = "false"
content_show_video = "false"
content_show_add_entry = "0"
menu_show_online_updater = "false"
```

## 4. Boot straight into RetroArch

[`launcher/`](launcher/) is a tiny home-screen app (about 12 KB, no permissions).

- At boot it launches RetroArch right away.
- When you quit RetroArch it shows three big gamepad-friendly buttons: **Play (RetroArch) / Wi-Fi / Android settings**.

**Gotcha:** on this device, choosing "Always" for the home app does **not survive a reboot**. Android still shows the chooser at every boot. Without root, the only fix I found is to uninstall the other launcher. On my unit:

```
adb install launcher.apk
adb shell pm uninstall -k nl.frankkie.ouyalauncher   # keep a copy of the APK first: adb pull it
```

To check your launcher's package name, run `adb shell dumpsys activity activities | grep HOME`.

To build the app yourself, run `launcher/build-apk.sh`. It needs Docker and downloads the Android build tools.

## 5. Don'ts

- **Don't** run "Update Controller Profiles" or "Update Assets": internal storage is only ~900 MB and almost full.
- **Don't** use the Core Downloader (see point 1).
- When opening RetroArch over adb, use `adb shell monkey -p com.retroarch -c android.intent.category.LAUNCHER 1`. Do **not** use `am start ...RetroActivityFuture` directly: that starts RetroArch with a blank default config.

## Bonus: save sync with RomM

RetroArch **Cloud Sync** (WebDAV) works with a self-hosted [RomM](https://github.com/rommapp/romm) server, so you can continue the same game on another device. RomM rejects saves whose name doesn't match a ROM (HTTP 409), so:

- For **zipped ROMs**, RetroArch names the save after the file *inside* the zip. Extract the ROM and give it the same name as in RomM.
- For **multi-disc games**, name the `.m3u` exactly like disc 1 in RomM. The save then keeps the same name.
- Save *states* only transfer between devices using the same core. In-game saves (`.srm`) are the safe way to carry progress.

## Licenses

The scripts, configs and launcher are MIT licensed. The cores in the Releases keep their upstream licenses:

- pcsx_rearmed, fceumm and desmume2015: GPLv2
- snes9x: Snes9x license, non-commercial
- FBNeo: non-commercial

Their source is the upstream libretro repositories at the commits listed in `cores/build-cores.sh`, plus the patches in `cores/patches/`. This repository contains no games and no BIOS files.
