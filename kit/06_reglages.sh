#!/usr/bin/env bash
# 06_reglages.sh — device settings + "HA 24/7" kiosk module.
#  name (NOM), brightness (LUMINOSITE 0-255), screen timeout (VEILLE_MIN, 0 = never), density (DENSITE, empty = stock),
#  ORIENTATION portrait|paysage, LANCEUR=ha -> Magisk module tsv-kiosk: starts HA at boot and brings it back to the
#  foreground (watchdog), hostname=NOM, optional boot animation (LOGO_DEMARRAGE = path to a bootanimation.zip).
#  The kiosk is installed paused (first HA login). Pause the watchdog:  adb shell touch /data/local/tmp/tsv-pause   (resume: rm it)
# Usage: ./06_reglages.sh conf/<name>.conf [--dry-run] [--serial S]
. "$(dirname "$0")/lib/commun.sh"
need_device
put() { # namespace key value  (saves previous value for undo)
  local old; old="$(q "settings get $1 $2")"
  adbs "settings put $1 $2 '$3'"
  if [ "$old" = null ] || [ -z "$old" ]; then undo_sh "settings delete $1 $2"; else undo_sh "settings put $1 $2 '$old'"; fi
}
put global device_name "$NOM"
put secure bluetooth_name "$NOM"
put system screen_brightness_mode 0
put system screen_brightness "$LUMINOSITE"
if [ "${VEILLE_MIN:-0}" = 0 ]; then put system screen_off_timeout 2147483647; put global stay_on_while_plugged_in 7
else put system screen_off_timeout $((VEILLE_MIN*60000)); fi
put global wifi_sleep_policy 2
if [ -n "$DENSITE" ]; then adbs "wm density $DENSITE"; undo_sh "wm density reset"; fi
put system accelerometer_rotation 0
case "$ORIENTATION" in paysage|landscape) put system user_rotation 1;; *) put system user_rotation 0;; esac

[ "$LANCEUR" = ha ] || exit 0
need_root
MOD="$KIT_DIR/build/kiosk"; run rm -rf "$MOD"; run mkdir -p "$MOD"
[ "$DRY_RUN" = 1 ] || {
cat > "$MOD/module.prop" <<X
id=tsv-kiosk
name=TSV Home Assistant kiosk
version=1.0
versionCode=1
author=tsv-kit
description=Starts Home Assistant at boot, keeps it in the foreground, sets hostname
X
cat > "$MOD/kiosk.conf" <<X
HA_PKG=$HA_PKG
NOM=$NOM
INTERVAL=${KIOSK_INTERVAL:-30}
RETOUR_MIN=${RETOUR_HA_MIN:-10}
ALLOW="$HA_PKG com.android.settings com.topjohnwu.magisk com.android.packageinstaller com.google.android.packageinstaller com.aurora.store com.mb.android org.mozilla.firefox ${KIOSK_AUTORISES:-}"
X
cat > "$MOD/service.sh" <<'X'
#!/system/bin/sh
# tsv-kiosk: keep Home Assistant on screen
MODDIR=${0%/*}; . "$MODDIR/kiosk.conf"
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 5; done
[ -n "$NOM" ] && setprop net.hostname "$NOM"
sleep 15
start_ha() { monkey -p "$HA_PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
start_ha; away=0
while true; do
  sleep "$INTERVAL"
  [ -f /data/local/tmp/tsv-pause ] && continue
  top=$(dumpsys activity activities | grep -m1 mResumedActivity | sed 's/.* u0 \([^/ ]*\).*/\1/')
  [ "$top" = "$HA_PKG" ] && { away=0; continue; }
  allowed=0; for p in $ALLOW; do [ "$top" = "$p" ] && allowed=1; done
  if [ $allowed = 1 ]; then
    away=$((away+INTERVAL)); [ "$RETOUR_MIN" -gt 0 ] && [ $away -ge $((RETOUR_MIN*60)) ] && { start_ha; away=0; }
  else start_ha; away=0; fi
done
X
}
if [ -n "$LOGO_DEMARRAGE" ]; then
  [ -f "$LOGO_DEMARRAGE" ] || [ "$DRY_RUN" = 1 ] || die "LOGO_DEMARRAGE not found: $LOGO_DEMARRAGE"
  run mkdir -p "$MOD/system/media"; run cp "$LOGO_DEMARRAGE" "$MOD/system/media/bootanimation.zip"
fi
install_module "$MOD" tsv-kiosk
# The watchdog would close the HA login page (browser tab) during onboarding: start paused until the first login
adbs "touch /data/local/tmp/tsv-pause"
log "Reboot to activate the kiosk (it starts PAUSED). Open Home Assistant, log in to ${HA_URL:-your HA URL} (device name: $NOM),"
log "then resume the watchdog:  adb -s ${SERIAL:-<serial>} shell rm /data/local/tmp/tsv-pause"
exit 0
