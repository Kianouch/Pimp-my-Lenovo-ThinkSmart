# tsv-kit — Lenovo ThinkSmart View as a 24/7 Home Assistant panel

Reproducible, **config-driven and reversible** recipe to turn a Lenovo ThinkSmart View (**CD-18781Y**, Snapdragon
APQ8053, 2 GB RAM, Android 8.1 Teams/Zoom firmware) into a Home Assistant wall panel — **without unlocking the
bootloader and without wiping user data**.

One `conf/<device>.conf` per screen; the same scripts serve every unit you add later.

> ⚠️ Writing the boot partition over EDL can brick the device if something goes wrong. The kit always backs up
> the original boot image first and can restore it (`annuler.sh`). Use at your own risk.

## Why this exists

On the stock firmware the system WebView is **Chromium 61 (2017)** and the framework only accepts that one
(`config_webview_packages`). The Home Assistant companion app renders the dashboard in the WebView, so it
shows a blank page or crashes. Installing Google WebView from a store does not help: the framework refuses it.

The kit fixes that with Magisk (systemless root) + a static resource overlay that whitelists a modern WebView.

## What you get

| Step | Script | What it does | Undo |
|---|---|---|---|
| 0 | `00_telecharger.sh` | Downloads Magisk, HA (full + minimal), Aurora Store, microG, Firefox (armeabi-v7a), checks GPG, writes `SHA256SUMS` | – |
| 1 | `01_root_edl.sh` | EDL: reads GPT + **backs up boot**, patches it with `magiskboot` on the device over ADB, writes it back after typing `OUI`, installs the Magisk app | restore original boot via EDL |
| 2 | `02_webview.sh` | Builds a static RRO overlay (`/vendor/overlay`, Magisk module `tsv-webview`) whitelisting Google WebView (signature pinned from the installed APK), selects it | module removed, stock WebView selected |
| 3 | `03_services.sh` | Store layer: Aurora Store (default), microG (optional), or none | uninstall |
| 4 | `04_nettoyage.sh` | Debloat: `pm disable-user` Teams / Intune / Lenovo MDM / Kingston kiosk leftovers; optional removal of unlisted user apps (APKs saved first) | `pm enable`, reinstall saved APKs |
| 5 | `05_apps.sh` | Installs the base apps (`APPS_SOCLE`) + per-device extras (`APPS`) | uninstall what was added |
| 6 | `06_reglages.sh` | Name/hostname, brightness, never sleep, density, orientation, **kiosk module** (HA at boot + watchdog bringing it back), optional boot animation | previous values restored, module removed |
| 7 | `07_adb_wifi.sh` | Permanent ADB over Wi-Fi (module `tsv-adb-wifi`), still RSA-authenticated | module removed, `adb usb` |
| – | `annuler.sh` | Replays the undo journal bottom-up (all, or one step) | – |
| – | `tout.sh` | Runs 01 → 07 | – |

Every step supports `--dry-run` (prints the commands, changes nothing) and `--serial <adb serial>`.
Each device has its own state folder `etat/<NOM>/` (log, undo journal, boot backups, saved APKs).

## Requirements

* Linux host with `adb`, `aapt`, `zipalign`, `apksigner`, `keytool`, `zip`, `unzip`, `jq`, `curl`, `gpg`
  (Debian: `apt install adb aapt zipalign apksigner default-jre-headless zip unzip jq curl gpg`)
* [bkerler/edl](https://github.com/bkerler/edl) in your `PATH` (or `EDL_BIN=/path/to/edl`), plus Python
  `androguard` (used to read the WebView signing certificate)
* The Lenovo-signed Firehose loader `prog_emmc_firehose_8953_ddr.mbn` from the stock firmware `CD-18781Y.200628.084`
  (sha256 `82de738475737c8a31cb64791a2111a459f5f3c7bbc3acfd0970d155498f0887`; see the
  [pgale guide](https://github.com/pgale/lineage_15.1_Installation_TSV) and
  [thinksmart-flash](https://github.com/druby-luke/thinksmart-flash) for where to get it). bkerler/edl also ships a
  re-signed copy of the same programmer (`Loaders/lenovo_motorola/000660e160008000_b9eca30dfea46934_fhprg_peek.bin`,
  sha256 `04e7f2f9…f5c6`). Not bundled here (no redistribution licence). Set `EDL_LOADER`; `01_root_edl.sh` checks its hash.
* USB-C data cable, preferably on a USB 2.0 port (EDL is picky with hubs)
* On the device: Developer options → USB debugging enabled, this computer authorized

## Quick start

```bash
./00_telecharger.sh                       # once
cp conf/exemple.conf conf/kitchen.conf    # edit NOM, PIECE, HA_URL, ...
./tout.sh conf/kitchen.conf --dry-run     # read what will happen
./01_root_edl.sh conf/kitchen.conf        # asks you to type OUI before writing boot
# on the screen: open Magisk once, then Superuser → allow "Shell"
# install Google WebView 138 with Aurora Store (or set WEBVIEW_APK), then:
./02_webview.sh conf/kitchen.conf
./03_services.sh conf/kitchen.conf; ./04_nettoyage.sh conf/kitchen.conf
./05_apps.sh conf/kitchen.conf; ./06_reglages.sh conf/kitchen.conf; ./07_adb_wifi.sh conf/kitchen.conf
# reboot, open Home Assistant once and log in. Done.
```

Enter EDL manually if `adb reboot edl` does not work: unplug, hold **both volume keys**, plug power, release after ~5 s
(the screen stays black; `lsusb` shows `05c6:9008`).

## Configuration (`conf/<device>.conf`)

| Variable | Default | Meaning |
|---|---|---|
| `NOM` | – | Device name: Android device name, Bluetooth name, hostname, state folder |
| `PIECE` | – | Room (informative; screens can move) |
| `HA_URL` | – | Your HA URL (reminder only; you log in once in the app) |
| `HA_VARIANTE` | `minimal` | `minimal` needs no Google services (best for panels); `full` for FCM push/location |
| `ADB_WIFI_PORT` | `5555` | ADB TCP port |
| `LUMINOSITE` | `120` | Brightness 0–255 |
| `VEILLE_MIN` | `0` | Screen timeout in minutes, `0` = never |
| `DENSITE` | *(stock 260)* | e.g. `220` to fit more of the dashboard |
| `ORIENTATION` | `portrait` | `portrait` or `paysage` (landscape) |
| `WEBVIEW` | `google` | `google`, `system` (do nothing) or another provider package |
| `WEBVIEW_APK` | – | APK or folder of split APKs to install the provider from |
| `STORE` | `aurora` | `aurora`, `microg` (needs signature spoofing, absent on stock) or `none` |
| `LANCEUR` | `ha` | `ha` installs the kiosk module |
| `LANCEUR_SECOURS` | `fr.neamar.kiss` | Fallback launcher, never removed |
| `APPS_SOCLE` | `homeassistant emby firefox` | Base apps for every screen |
| `APPS` | – | Extra apps for this screen (names or package names) |
| `GARDER` | – | Third-party packages to keep during cleanup |
| `RETIRER_TIERS` | `ask` | `ask`, `yes` or `no`: uninstall user apps not listed (APKs saved first) |
| `DESACTIVER_PLUS` | – | Extra packages to disable |
| `LOGO_DEMARRAGE` | – | Path to a `bootanimation.zip` |
| `EDL_LOADER` | – | Path to `prog_emmc_firehose_8953_ddr.mbn` |
| `KIOSK_INTERVAL` | `30` | Kiosk watchdog period (s) |
| `RETOUR_HA_MIN` | `10` | Return to HA after N minutes in an allowed app (Emby, Firefox, Settings…), `0` = never |
| `KIOSK_AUTORISES` | – | Extra packages allowed in the foreground |

Pause the kiosk watchdog: `adb shell touch /data/local/tmp/tsv-pause` (resume: `adb shell rm /data/local/tmp/tsv-pause`).

## Good to know

* **32-bit userspace**: the device reports `armeabi-v7a` only. Use ARM 32-bit APKs.
* **WebView**: Chromium dropped Android 8.x after M138, so **Google WebView 138** is the last one this device can run.
  Cromite/Mulch no longer publish 32-bit builds for Android 8.1.
* **HA app**: releases up to at least 2026.11 still support API 23+ and ship `armeabi-v7a`.
* **Firefox** (own Gecko engine, independent from the WebView) is a fallback dashboard browser even without root.
* **Debloat gain**: on a Teams-firmware unit, Intune + Teams agents + Lenovo MDM + Kingston kiosk use roughly
  250–300 MB of the 2 GB RAM. `/data` is only ~3.2 GB: keep an eye on free space.
* **ADB over Wi-Fi** stays protected by RSA keys; give each screen a DHCP reservation.
* The ThinkSmart View has **no battery**: it needs USB-C power at all times.

## Recovery

* `./annuler.sh conf/<device>.conf` undoes everything recorded in the journal (asks before restoring boot over EDL).
* `./annuler.sh conf/<device>.conf 04_nettoyage` undoes a single step.
* Boot backup: `etat/<NOM>/boot-orig.img` (+ `.sha256`). Manual restore: `edl w boot etat/<NOM>/boot-orig.img --loader=…`.

## Credits

[Magisk](https://github.com/topjohnwu/Magisk) · [bkerler/edl](https://github.com/bkerler/edl) ·
[pgale's ThinkSmart View guide](https://github.com/pgale/lineage_15.1_Installation_TSV) ·
[Home Assistant community thread](https://community.home-assistant.io/t/lenovo-thinksmart-view-rom-os-development/676324) ·
[thinksmart-flash](https://github.com/druby-luke/thinksmart-flash) · [Home Assistant Android](https://github.com/home-assistant/android) · [microG](https://github.com/microg/GmsCore) ·
[Aurora Store](https://gitlab.com/AuroraOSS/AuroraStore)

Not affiliated with Lenovo, Microsoft or Home Assistant.
