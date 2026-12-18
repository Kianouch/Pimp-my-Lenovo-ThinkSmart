#!/usr/bin/env bash
# 05_apps.sh — install/update the base apps (APPS_SOCLE) + per-device extras (APPS) from telechargements/.
# Known names: homeassistant (HA_VARIANTE=minimal|full), emby, firefox, aurora.
# Any other name: a file/dir telechargements/<name>*.apk|<name>*/ is installed; otherwise a reminder is logged.
# Usage: ./05_apps.sh conf/<name>.conf [--dry-run] [--serial S]
. "$(dirname "$0")/lib/commun.sh"
need_device
last() { ls -d $1 2>/dev/null | sort -V | tail -1; }
install_one() { # pkg path(apk or dir of splits)
  local pkg="$1" src="$2" had=0
  q "pm list packages $pkg" | grep -qx "package:$pkg" && had=1
  [ -n "$src" ] && { [ -e "$src" ] || [ "$DRY_RUN" = 1 ]; } || { log "no local APK for $pkg — install it from the store"; return; }
  if [ -d "$src" ]; then run A install-multiple -r "$src"/*.apk; else run A install -r "$src"; fi || log "install of $pkg failed (older than installed?)"
  [ $had = 0 ] && undo_sh "pm uninstall $pkg"
}
for a in $APPS_SOCLE $APPS; do
  case "$a" in
    homeassistant) install_one "$HA_PKG" "$(last "$DL_DIR/ha-*-app-$HA_VARIANTE-release.apk")";;
    emby)    install_one com.mb.android "$(last "$DL_DIR/emby-*")";;
    firefox) install_one org.mozilla.firefox "$(last "$DL_DIR/firefox-*-armeabi-v7a.apk")";;
    aurora)  install_one com.aurora.store "$(last "$DL_DIR/aurora-store-*.apk")";;
    *.*)     install_one "$a" "$(last "$DL_DIR/$a*")";;
    *)       log "unknown app name '$a' (use a package name)";;
  esac
done
exit 0
