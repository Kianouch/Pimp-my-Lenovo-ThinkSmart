#!/usr/bin/env bash
# lib/commun.sh — shared helpers for the ThinkSmart View kit. Sourced by every step script.
# Usage of a step:  ./0X_step.sh conf/<name>.conf [--dry-run] [--serial <adb-serial>] [--yes]
set -uo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DL_DIR="${DL_DIR:-$KIT_DIR/telechargements}"
EDL_BIN="${EDL_BIN:-edl}"
DRY_RUN=0; ASSUME_YES=0; CONF=""; SERIAL="${SERIAL:-}"; EXTRA_ARGS=()

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run|-n) DRY_RUN=1;;
    --serial|-s) SERIAL="$2"; shift;;
    --yes) ASSUME_YES=1;;
    -h|--help) sed -n '2,12p' "$0"; exit 0;;
    *.conf) CONF="$1";;
    *) EXTRA_ARGS+=("$1");;
  esac; shift
done
[ -n "$CONF" ] && [ -f "$CONF" ] || { echo "usage: $0 conf/<name>.conf [--dry-run] [--serial S]"; exit 2; }

# ---- defaults, then the device's .conf ----
NOM=""; PIECE=""; HA_URL=""; HA_VARIANTE="minimal"
ADB_WIFI_PORT=5555; LUMINOSITE=120; VEILLE_MIN=0; DENSITE=""; ORIENTATION="portrait"
WEBVIEW="google"; WEBVIEW_APK=""; STORE="aurora"; LANCEUR="ha"; LANCEUR_SECOURS=""
APPS_SOCLE="homeassistant emby firefox"; APPS=""; GARDER=""; RETIRER_TIERS="ask"
LOGO_DEMARRAGE=""; EDL_LOADER=""; DESACTIVER_DEFAUT="com.microsoft.skype.teams.ipphone com.microsoft.teams.ipphone.admin.agent com.microsoft.teams.ipphone.partner.agent com.microsoft.windowsintune.companyportal com.lenovo.mdm.admin.agent com.lenovo.mdm.partner.agent com.kingston.kioskmodeapp"
DESACTIVER_PLUS=""; MAGISK_APK=""
# shellcheck disable=SC1090
. "$CONF"
[ -n "$NOM" ] || { echo "NOM is empty in $CONF"; exit 2; }
abs() { case "$1" in ""|/*) echo "$1";; *) echo "$KIT_DIR/$1";; esac; }
LOGO_DEMARRAGE="$(abs "$LOGO_DEMARRAGE")"; EDL_LOADER="$(abs "$EDL_LOADER")"; WEBVIEW_APK="$(abs "$WEBVIEW_APK")"; MAGISK_APK="$(abs "$MAGISK_APK")"

ETAT="$KIT_DIR/etat/$NOM"; mkdir -p "$ETAT"
LOG="$ETAT/journal.log"
UNDO="$ETAT/annuler.list"          # one undo command per line, replayed bottom-up by annuler.sh
STEP="$(basename "$0" .sh)"

# ---- HA package from variant ----
case "$HA_VARIANTE" in
  full) HA_PKG=io.homeassistant.companion.android;;
  *)    HA_PKG=io.homeassistant.companion.android.minimal;;
esac

# Packages that must never be disabled/removed
PROTEGES="android com.android.systemui com.android.settings com.android.shell com.android.phone com.android.providers.settings
com.android.inputmethod.latin com.android.packageinstaller com.android.webview com.google.android.webview com.topjohnwu.magisk
com.google.android.gms com.google.android.gsf com.android.vending com.aurora.store $HA_PKG io.homeassistant.companion.android
io.homeassistant.companion.android.minimal ${LANCEUR_SECOURS} com.kingston.devicesettings com.lenovo.oobe
tw.com.daxia.virtualsoftkeys $GARDER"

log()  { printf '%s [%s] %s\n' "$(date '+%F %T')" "$STEP" "$*" | tee -a "$LOG" >&2; }
die()  { log "ERROR: $*"; exit 1; }
# run CMD...: prints in dry-run, executes otherwise (and logs)
run()  { local shown="$*"; [ "${1:-}" = A ] && shown="adb${SERIAL:+ -s $SERIAL} ${*:2}"
         if [ "$DRY_RUN" = 1 ]; then printf '[dry-run] %s\n' "$shown"; else log "+ $shown"; "$@"; fi; }
# adbs "shell command": adb shell, through run()
A()    { if [ -n "$SERIAL" ]; then adb -s "$SERIAL" "$@"; else adb "$@"; fi; }
adbs() { run A shell "$*"; }
# root shell on device (Magisk su). In dry-run only printed.
sus()  { run A shell "su -c '$*'"; }
# read-only query (also executed in dry-run if a device is reachable, else returns placeholder)
q()    { if [ "$DRY_RUN" = 1 ] && [ -z "$SERIAL" ]; then echo "<$1?>"; return; fi
         if A get-state >/dev/null 2>&1; then A shell "$*" 2>/dev/null | tr -d '\r'; else echo "<${1}?>"; fi; }
# undo journal: "STEP<TAB>SH<TAB>adb-shell-cmd" or "STEP<TAB>HOST<TAB>host-cmd"
_undo() { [ "$DRY_RUN" = 1 ] && { printf '[dry-run] undo += %s %s\n' "$1" "$2"; return; }; printf '%s\t%s\t%s\n' "$STEP" "$1" "$2" >> "$UNDO"; }
undo_sh()   { _undo SH "$*"; }
undo_host() { _undo HOST "$*"; }
confirm() { # confirm "question" -> requires typing OUI (or --yes)
  [ "$DRY_RUN" = 1 ] && { echo "[dry-run] would ask: $1 (OUI)"; return 0; }
  [ "$ASSUME_YES" = 1 ] && return 0
  read -r -p "$1  Type OUI to continue: " r; [ "$r" = "OUI" ]
}
need_device() {
  [ "$DRY_RUN" = 1 ] && return 0
  if [ -z "$SERIAL" ]; then
    mapfile -t d < <(adb devices | awk 'NR>1 && $2=="device" && $1 !~ /:/ {print $1}')
    [ ${#d[@]} -eq 1 ] || die "need exactly one USB device (found ${#d[@]}); use --serial"
    SERIAL="${d[0]}"
  fi
  A get-state >/dev/null 2>&1 || die "device $SERIAL not reachable/authorized"
  [ "$(q getprop ro.product.model)" = "Lenovo CD-18781Y" ] || log "warning: model is not Lenovo CD-18781Y"
}
need_root() {
  [ "$DRY_RUN" = 1 ] && return 0
  A shell "su -c id" 2>/dev/null | grep -q 'uid=0' || die "no root for adb shell: open Magisk > Superuser and allow 'Shell', then retry"
}
# install a Magisk module from a local directory (zips it, pushes, installs)
install_module() { # dir id
  local dir="$1" id="$2" zip; zip="$KIT_DIR/build/$2.zip"
  run bash -c "cd '$dir' && rm -f '$zip' && zip -qr '$zip' ."
  run A push "$zip" "/data/local/tmp/$id.zip"
  sus "magisk --install-module /data/local/tmp/$id.zip"
  adbs "rm -f /data/local/tmp/$id.zip"
  undo_sh "su -c 'touch /data/adb/modules/$id/remove'"
}
log "conf=$CONF NOM=$NOM dry-run=$DRY_RUN serial=${SERIAL:-auto}"
