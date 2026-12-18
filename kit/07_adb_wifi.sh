#!/usr/bin/env bash
# 07_adb_wifi.sh — permanent ADB over Wi-Fi (port ADB_WIFI_PORT) via a tiny Magisk module (tsv-adb-wifi).
# ADB stays RSA-authenticated: only computers already authorized over USB can connect.
# Run it over USB first, so this computer's key is authorized.
# Usage: ./07_adb_wifi.sh conf/<name>.conf [--dry-run] [--serial S]
. "$(dirname "$0")/lib/commun.sh"
need_device; need_root
MOD="$KIT_DIR/build/adbwifi"; run rm -rf "$MOD"; run mkdir -p "$MOD"
[ "$DRY_RUN" = 1 ] || {
cat > "$MOD/module.prop" <<X
id=tsv-adb-wifi
name=TSV ADB over Wi-Fi
version=1.0
versionCode=1
author=tsv-kit
description=adbd listens on TCP $ADB_WIFI_PORT at every boot (RSA auth still required)
X
cat > "$MOD/service.sh" <<X
#!/system/bin/sh
until [ "\$(getprop sys.boot_completed)" = 1 ]; do sleep 5; done
setprop service.adb.tcp.port $ADB_WIFI_PORT
stop adbd; start adbd
X
}
install_module "$MOD" tsv-adb-wifi
IP="$(q "ip -4 addr show wlan0" | sed -n 's/.*inet \([0-9.]*\).*/\1/p')"
run A tcpip "$ADB_WIFI_PORT"; undo_host "adb usb"
run sleep 5
run adb connect "${IP:-<ip>}:$ADB_WIFI_PORT"
log "ADB Wi-Fi: adb connect ${IP:-<ip>}:$ADB_WIFI_PORT  (tip: give the screen a DHCP reservation)"
exit 0
