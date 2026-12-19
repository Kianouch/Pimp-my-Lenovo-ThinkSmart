# Changelog

All notable changes to this kit. Format: [Keep a Changelog](https://keepachangelog.com), versions: SemVer.

## [0.1.2] - 2026-12-19
All three units aligned (A: stock firmware, B: already rooted with Magisk 27, C: Kingston OS userdebug).
### Added
- `02_webview.sh` masks a firmware-provided `/system/xbin/su` with the `tsv-hide-su` Magisk module
  (Magisk otherwise reports an "abnormal state").
- `WEBVIEW_APK` can point at a Google WebView 138 APK pulled from a working unit.
### Fixed
- `02_webview.sh` re-enables a disabled WebView provider as root (the shell user could not).

## [0.1.1] - 2026-12-18
First real run on hardware (unit A): steps 01–07 completed, Home Assistant in kiosk mode, WebView 138, ADB over Wi-Fi.
### Changed
- `MAGISK_APK` (conf) pins a Magisk version. Magisk v31.x `magiskboot` cannot unpack this zImage kernel ("invalid gzip header"); v30.7 is tested and set in `exemple.conf`.
### Fixed
- `01_root_edl.sh` pushes `stub.apk`, required by Magisk 30.x `boot_patch.sh`.
- `06_reglages.sh` installs the kiosk paused: its watchdog closed the Home Assistant login page during onboarding.
  Resume after the first login with `adb shell rm /data/local/tmp/tsv-pause`.

## [0.1.0] - 2026-12-18
### Added
- Read-only audit script (`audit_ecran.sh`): firmware, bootloader, WebView, apps, memory, storage, Wi-Fi, video codecs.
- `00_telecharger.sh`: official downloads (Magisk, Home Assistant full/minimal, microG, Aurora Store, Firefox armeabi-v7a),
  GPG verification (microG, F-Droid), `SHA256SUMS`.
- `01_root_edl.sh`: boot backup over EDL, on-device Magisk patch via ADB, guarded write (`OUI`), Magisk app install.
- `02_webview.sh`: static RRO overlay for `config_webview_packages` (Magisk module `tsv-webview`), Google WebView
  signature pinned from the installed APK.
- `03_services.sh`: Aurora Store / microG / none.
- `04_nettoyage.sh`: reversible debloat of Teams/Intune/Lenovo MDM/Kingston kiosk; optional removal of unlisted
  user apps with APK backup.
- `05_apps.sh`: base apps + per-device extras.
- `06_reglages.sh`: name/hostname, brightness, never sleep, density, orientation, kiosk module (HA at boot +
  watchdog), optional boot animation.
- `07_adb_wifi.sh`: permanent ADB over Wi-Fi via Magisk module.
- `annuler.sh`: undo journal replay (all or per step); `tout.sh`: full run; `--dry-run` everywhere.
### Known limitations
- Not yet run on real hardware (dry-run only). The EDL loader must be provided by the user (hash checked against known-good programmers).
- Google WebView APK is not downloadable from an official URL: install it with Aurora Store or give `WEBVIEW_APK`.
