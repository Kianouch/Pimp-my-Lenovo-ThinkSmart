# Pimp my Lenovo ThinkSmart

Turn **Lenovo ThinkSmart View** devices (model CD-18781Y) into always-on **Home Assistant** wall panels, managed remotely over Wi-Fi ADB.

The ThinkSmart View is a cheap 8" Android 8.1 display sold for Microsoft Teams / Zoom meetings. Out of the box it is locked into a meeting kiosk and its web engine is too old for the Home Assistant app. This project documents a repeatable recipe to free it, **without wiping the device**, and to make every unit identical from a single template.

## Hardware

| | |
|---|---|
| SoC | Qualcomm Snapdragon (msm8953 / APQ8053), 8 cores |
| RAM | 2 GB |
| Storage | ~8 GB eMMC (~3.2 GB user data) |
| Screen | 8", 800×1280, 60 Hz |
| Audio | Stereo speaker, 2 microphones |
| Video decoding | H.264, HEVC, VP8, VP9 in hardware up to 4K |
| OS | Android 8.1, security patch July 2018 |

## Why the Home Assistant app fails on a stock unit

The stock Teams firmware (`CD-18781Y.200628.084`) forces the system **WebView 61 (2017)**. The Home Assistant app renders its UI inside the WebView, and the current frontend no longer runs on such an old engine. Installing a newer WebView from a store does not help: the firmware only accepts its own package. Chrome and Firefox work because they ship their own engine.

**Fix:** root the device and whitelist a modern, maintained WebView.

## The recipe

Base: **stock Teams firmware + Magisk root + modern WebView (Google WebView 138) + Aurora Store**. It applies to any unit that ships with the Teams firmware, without erasing user data. Details: [`template/RECIPE.md`](template/RECIPE.md).

1. **Audit** (read-only, USB ADB): firmware, packages, memory, storage, Wi-Fi, codecs.
2. **Root without unlocking or wiping**: read the `boot` partition in Qualcomm EDL mode, keep a backup, patch it with Magisk, write it back. Nothing else is touched.
3. **Modern WebView**, made mandatory through a Magisk module.
4. **Store**: Aurora Store (anonymous Play Store client). microG is optional: it needs signature spoofing, which the stock firmware lacks.
5. **Debloat**: disable the Kingston kiosk, Teams, Intune and Lenovo MDM leftovers; remove unneeded apps. Logged, reversible.
6. **Apps**: Home Assistant (used as the home screen, shown 24/7), Emby, Firefox as fallback, plus per-unit options.
7. **Settings**: device name, brightness, never sleep, density, Home Assistant boot animation.
8. **Permanent Wi-Fi ADB**, then the USB cable goes away for good.
9. **Home Assistant**: log in on the device, set name and area.

**EDL mode:** power off, hold **both volume buttons** while powering on. The screen stays black. Use a USB 2.0 port connected directly to the computer (no hub).

## Scripts

The recipe is automated in [`kit/`](kit/): one script per step (`00`–`07`), `--dry-run` everywhere, an undo journal per unit (`annuler.sh`). See [`kit/README.md`](kit/README.md) and [`kit/CHANGELOG.md`](kit/CHANGELOG.md).

## Template

Each unit gets a `<name>.conf` copied from [`template/screen.example.conf`](template/screen.example.conf): name, room, Home Assistant URL, brightness, sleep, density, web engine, store, launcher, apps, boot logo. The recipe is the same for every unit, so new units are set up the same way.

## Status

| Unit | Firmware | Root | WebView | HA app | State |
|---|---|---|---|---|---|
| A | Stock Teams | No | 61 (2017) ❌ | Not possible | First to go through the recipe |
| B | Stock Teams | Magisk | Bromite 108 | ✅ | Storage almost full, to align |
| C | Kingston OS (userdebug test build) | Built-in `su` | 116 | ✅ | Storage almost full, to align |

Unit C runs a rare Kingston developer build that grants root over ADB without flashing anything. It cannot be reproduced on other units, so it keeps its system and is aligned on the same result.

## Credits and references

- [LineageOS 15.1 installation guide for the ThinkSmart View](https://github.com/pgale/lineage_15.1_Installation_TSV) (EDL procedure, firmware references)
- [Home Assistant community thread: ThinkSmart View ROM/OS development](https://community.home-assistant.io/t/lenovo-thinksmart-view-rom-os-development/676324)
- [bkerler/edl](https://github.com/bkerler/edl), [Magisk](https://github.com/topjohnwu/Magisk), [microG](https://microg.org/)

## Disclaimer

Personal project, not affiliated with Lenovo, Microsoft or Kingston. Writing partitions in EDL mode can brick a device if done wrong. Always keep the original `boot` backup. Use at your own risk.

## Changelog

Newest first.

| Version | Date | Topic | What changed | Result |
|:---:|:---:|---|---|---|
| **0.6** | 2026-12-19 | 🏁 All units | • Units A, B and C all run the same setup: Home Assistant *minimal* in kiosk mode, Google WebView 138, Emby, Firefox, Aurora, permanent ADB over Wi-Fi<br>• Unit B kept its existing Magisk 27; unit C (Kingston OS userdebug) got Magisk 30.7 over EDL, its stock `su` masked by a Magisk module<br>• Debloat freed 1–2.7 GB per unit<br>• Kit 0.1.2 | ✅ 3/3 units show Home Assistant 24/7 |
| **0.5** | 2026-12-18 | 🚀 First unit | • Unit A went through the whole kit for real (steps 01–07), no data wipe<br>• Magisk 30.7 (31.1 cannot unpack this kernel), pinned via `MAGISK_APK`<br>• Home Assistant *minimal* in kiosk mode at boot, Google WebView 138, permanent ADB over Wi-Fi<br>• Kit 0.1.1 | ✅ Unit A shows Home Assistant 24/7 |
| **0.4** | 2026-12-18 | 🛠️ Kit | • Scripts for the whole recipe in [`kit/`](kit/) (download, EDL root, WebView overlay, store, debloat, apps, kiosk, Wi-Fi ADB, undo), all with `--dry-run`<br>• Verified EDL loader hash<br>• Store: Aurora Store by default, Home Assistant *minimal* | Dry-run only, nothing changed on the devices yet |
| **0.3** | 2026-12-18 | 🧩 Template | • Per-unit variables file and shared recipe<br>• Home Assistant as home screen, shown 24/7<br>• Core apps: Home Assistant, Emby, Firefox<br>• README in English | Nothing changed on the devices yet |
| **0.2** | 2026-12-18 | 🔍 Audit | • Read-only audit of 3 units over USB ADB<br>• Root cause found: stock firmware forces WebView 61 (2017)<br>• Side-by-side comparison | Nothing changed on the devices |
| **0.1** | 2026-12-18 | 📋 Start | • Project created<br>• Model identified: ThinkSmart View CD-18781Y, Android 8.1<br>• Unlock options listed (EDL + Magisk, LineageOS, postmarketOS) | — |
