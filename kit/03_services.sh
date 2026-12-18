#!/usr/bin/env bash
# 03_services.sh — app store / Google services layer.
# STORE=aurora : Aurora Store (anonymous Play Store client) — recommended, no Google account needed
# STORE=microg : microG GmsCore + Companion (needs signature spoofing, which stock firmware does NOT have;
#                only useful for HA_VARIANTE=full push notifications on a ROM/module that provides it)
# STORE=none   : nothing
# Usage: ./03_services.sh conf/<name>.conf [--dry-run] [--serial S]
. "$(dirname "$0")/lib/commun.sh"
need_device
inst() { # pkg apk
  if q "pm list packages $1" | grep -qx "package:$1"; then log "$1 already installed"; return; fi
  [ -f "$2" ] || [ "$DRY_RUN" = 1 ] || die "missing $2 (run 00_telecharger.sh)"
  run A install -r "$2"; undo_sh "pm uninstall $1"
}
last() { ls $1 2>/dev/null | sort -V | tail -1; }
case "$STORE" in
  aurora) inst com.aurora.store "$(last "$DL_DIR/aurora-store-*.apk")";;
  microg)
    log "warning: microG needs signature spoofing; stock CD-18781Y firmware has none"
    inst com.google.android.gms "$(last "$DL_DIR/microg-com.google.android.gms-*.apk")"
    inst com.android.vending   "$(last "$DL_DIR/microg-com.android.vending-*.apk")";;
  none) log "STORE=none";;
  *) die "unknown STORE=$STORE";;
esac
exit 0
