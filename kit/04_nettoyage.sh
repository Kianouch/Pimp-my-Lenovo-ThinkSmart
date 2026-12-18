#!/usr/bin/env bash
# 04_nettoyage.sh — debloat, reversible.
#  a) pm disable-user the leftovers of the Teams/Zoom firmware (Teams, Intune, Lenovo MDM, Kingston kiosk)
#     list = DESACTIVER_DEFAUT + DESACTIVER_PLUS (only if installed and enabled)
#  b) third-party (user) apps outside SOCLE/APPS/GARDER: APK saved to etat/<NOM>/apk/ then uninstalled
#     RETIRER_TIERS=ask (default, asks per app) | yes | no
#  Never touches: systemui, settings, IME, fallback launcher, active WebView, Magisk, microG, stores, HA (PROTEGES).
# Usage: ./04_nettoyage.sh conf/<name>.conf [--dry-run] [--serial S]
. "$(dirname "$0")/lib/commun.sh"
need_device
protected() { local p; for p in $PROTEGES $(q "settings get secure default_input_method" | cut -d/ -f1) \
  $(q "dumpsys webviewupdate" | sed -n 's/.*Current WebView package (name, version): (\([^,]*\),.*/\1/p'); do [ "$1" = "$p" ] && return 0; done; return 1; }

ENABLED="$(q "pm list packages -e" | sed 's/^package://')"
for p in $DESACTIVER_DEFAUT $DESACTIVER_PLUS; do
  protected "$p" && { log "skip protected $p"; continue; }
  grep -qx "$p" <<<"$ENABLED" || { [ "$DRY_RUN" = 1 ] && echo "[dry-run] (if installed) pm disable-user --user 0 $p"; continue; }
  adbs "pm disable-user --user 0 $p"; undo_sh "pm enable $p"
done

# map socle names -> packages, to keep them
keep_pkgs() { local a; for a in $APPS_SOCLE $APPS; do case "$a" in
  homeassistant) echo "$HA_PKG";; emby) echo com.mb.android;; firefox) echo org.mozilla.firefox;;
  aurora) echo com.aurora.store;; *) echo "$a";; esac; done; }
KEEP="$(keep_pkgs) $GARDER"
[ "$RETIRER_TIERS" = no ] && exit 0
if [ "$DRY_RUN" = 1 ] && [ -z "$SERIAL" ]; then
  echo "[dry-run] for each third-party app not in: $KEEP $PROTEGES"; echo "[dry-run]   pull its APKs to $ETAT/apk/<pkg>/ ; adb shell pm uninstall --user 0 <pkg>"; exit 0; fi
mkdir -p "$ETAT/apk"
for p in $(q "pm list packages -3" | sed 's/^package://'); do
  protected "$p" && continue
  grep -qw -- "$p" <<<"$KEEP" && continue
  if [ "$RETIRER_TIERS" = ask ] && [ "$DRY_RUN" = 0 ]; then read -r -p "Uninstall $p ? [y/N] " r; [ "$r" = y ] || continue; fi
  d="$ETAT/apk/$p"; run mkdir -p "$d"
  for f in $(q "pm path $p" | sed 's/^package://'); do run A pull "$f" "$d/"; done
  adbs "pm uninstall --user 0 $p"
  undo_host "adb install-multiple -r $d/*.apk"
done
log "RAM after cleanup:"; [ "$DRY_RUN" = 1 ] || q "cat /proc/meminfo" | grep -E 'MemAvailable' | tee -a "$LOG"
exit 0
