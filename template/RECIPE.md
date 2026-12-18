# Shared recipe

Base: **stock Teams firmware + Magisk root + modern WebView (Google WebView 138) + Aurora Store**. Works without wiping on any unit shipped with the Teams firmware, so on future units too.

Each unit has its own variables file (`screen.example.conf` → `<name>.conf`). The steps are the same for all:

1. **Audit**, read-only over USB, and per-unit folder.
2. **Root**: read `boot` in EDL mode, keep a backup and its hash, patch with Magisk, write it back. Nothing else is erased.
3. **Modern WebView** made mandatory (Magisk module).
4. **Store**: Aurora Store by default; microG optional (needs signature spoofing).
5. **Debloat**: disable the Kingston kiosk, Teams, Intune and Lenovo MDM; remove apps outside the core list. Every change is logged with its undo command.
6. **Apps**: core list (Home Assistant, Emby, Firefox) plus `APPS`. Home Assistant is the home screen, shown 24/7, with a Home Assistant boot animation.
7. **Settings**: name, brightness, never sleep, density.
8. **Permanent Wi-Fi ADB**, then unplug: everything else is done without a cable.
9. **Home Assistant**: log in on the device, set name and area.

Units that do not run the Teams firmware (such as the Kingston test build) keep their system and are aligned on the same end result.

Never disable: `com.android.systemui`, `com.android.settings`, the active WebView, Magisk, the store, Home Assistant.
