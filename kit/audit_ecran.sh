#!/usr/bin/env bash
# audit_ecran.sh — audit LECTURE SEULE d'un Lenovo ThinkSmart View (ou tout Android) via ADB.
# Aucune commande ne modifie l'appareil : uniquement getprop / pm list / dumpsys / settings get / df / top.
#
# Usage : ./audit_ecran.sh [piece] [serial_adb]
#   [piece]      cuisine | salon | entree | autre… : pièce ACTUELLE de l'écran (facultatif).
#                Si fournie et différente de la dernière connue, elle est ajoutée à piece.txt (historique).
#   [serial_adb] ex. HGxxxxxx ou 192.168.1.50:5555 ; facultatif s'il n'y a qu'un seul appareil USB.
# Un dossier par écran, indépendant de la pièce (les écrans peuvent bouger) :
#   ./ecrans/tsv-<4 derniers caractères du ro.serialno>/
#     piece.txt                         historique « date | pièce | nom HA » (dernière ligne = actuelle)
#     audit_<AAAA-MM-JJ_HHMM>.txt       un fichier par audit
set -u
PIECE="${1:-}"
SERIAL="${2:-}"
# si le 1er argument est en fait un serial ADB connu, on le prend comme serial
if [ -n "$PIECE" ] && [ -z "$SERIAL" ] && adb devices | awk 'NR>1{print $1}' | grep -qxF "$PIECE"; then SERIAL="$PIECE"; PIECE=""; fi
BASE="${AUDIT_BASE:-$(cd "$(dirname "$0")" && pwd)/ecrans}"

if [ -z "$SERIAL" ]; then
  mapfile -t DEVS < <(adb devices | awk 'NR>1 && $2=="device"{print $1}')
  # on ignore les appareils réseau déjà connectés si un appareil USB est présent
  USB=(); for d in "${DEVS[@]}"; do [[ "$d" == *:* ]] || USB+=("$d"); done
  if [ ${#USB[@]} -eq 1 ]; then SERIAL="${USB[0]}"
  elif [ ${#DEVS[@]} -eq 1 ]; then SERIAL="${DEVS[0]}"
  else echo "Plusieurs appareils / aucun : précisez le serial."; adb devices -l; exit 1; fi
fi
A=(adb -s "$SERIAL")
"${A[@]}" get-state >/dev/null 2>&1 || { echo "Appareil $SERIAL non joignable (autorisé ?)"; adb devices -l; exit 1; }

sh_() { "${A[@]}" shell "$@" 2>&1 | tr -d '\r'; }
sec() { printf '\n===== %s =====\n' "$1"; }
ver() { # version d'un paquet
  local v; v=$(sh_ dumpsys package "$1" | grep -m2 -E 'versionName|versionCode' | tr -s ' ' | tr '\n' ' ')
  printf '%-45s %s\n' "$1" "${v:-ABSENT}"
}

# --- dossier de l'écran, d'après son numéro de série matériel ---
HWSN=$(sh_ getprop ro.serialno); [ -n "$HWSN" ] || HWSN=$(sh_ getprop ro.boot.serialno)
[ -n "$HWSN" ] || { echo "Numéro de série illisible"; exit 1; }
ID="tsv-${HWSN: -4}"
DIR="$BASE/$ID"; mkdir -p "$DIR"
if [ -n "$PIECE" ]; then
  NOMHA="${NOM_HA:-?}"   # optional: NOM_HA="name of the device in Home Assistant"
  LAST=$(tail -1 "$DIR/piece.txt" 2>/dev/null | cut -d'|' -f2 | xargs)
  if [ "$LAST" != "$PIECE" ]; then
    [ -f "$DIR/piece.txt" ] || echo "# date | pièce | nom HA   (serial complet : $HWSN)" > "$DIR/piece.txt"
    echo "$(date +%F) | $PIECE | $NOMHA" >> "$DIR/piece.txt"
  fi
fi
PIECE_ACT=$(grep -v '^#' "$DIR/piece.txt" 2>/dev/null | tail -1)
OUT="$DIR/audit_$(date +%F_%H%M).txt"
NOM="$ID"

{
echo "Audit $NOM (serial $HWSN) — via $SERIAL — $(date '+%F %T')"
echo "Pièce actuelle : ${PIECE_ACT:-inconnue}"
echo "Script lecture seule. Hôte : $(hostname), adb $(adb version | head -1)"

sec "Identité / build / firmware"
for p in ro.product.manufacturer ro.product.model ro.product.name ro.product.device ro.hardware ro.board.platform \
         ro.serialno ro.build.display.id ro.build.id ro.build.fingerprint ro.build.version.release ro.build.version.sdk \
         ro.build.version.security_patch ro.build.type ro.build.tags ro.build.date ro.vendor.build.fingerprint \
         ro.bootloader ro.boot.bootloader ro.boot.baseband gsm.version.baseband ro.boot.hardware.sku ro.boot.serialno; do
  printf '%-36s %s\n' "$p" "$(sh_ getprop "$p")"; done

sec "Bootloader / sécurité de démarrage"
for p in ro.boot.verifiedbootstate ro.boot.flash.locked ro.boot.veritymode ro.boot.vbmeta.device_state \
         ro.secure ro.debuggable ro.adb.secure ro.oem_unlock_supported sys.oem_unlock_allowed ro.frp.pst \
         ro.crypto.state ro.crypto.type persist.sys.usb.config sys.usb.config service.adb.tcp.port persist.adb.tcp.port; do
  printf '%-36s %s\n' "$p" "$(sh_ getprop "$p")"; done

sec "Réglages (settings get, lecture seule)"
for k in "global adb_enabled" "global development_settings_enabled" "global package_verifier_enable" \
         "global stay_on_while_plugged_in" "secure install_non_market_apps" "global install_non_market_apps" \
         "system screen_off_timeout" "system screen_brightness" "global wifi_sleep_policy" "global auto_time" "global auto_time_zone"; do
  printf '%-40s %s\n' "$k" "$(sh_ settings get $k)"; done

sec "Uptime / charge"
sh_ uptime
sh_ cat /proc/loadavg

sec "top -n 1 (25 premières lignes)"
sh_ top -b -n 1 2>/dev/null | head -25 || sh_ top -n 1 | head -25

sec "Mémoire (dumpsys meminfo résumé)"
sh_ dumpsys meminfo | sed -n '/Total RAM/,/Lost RAM/p'
sh_ cat /proc/meminfo | head -5

sec "Stockage (df)"
sh_ df -h 2>/dev/null || sh_ df

sec "Wi-Fi (signal / connexion)"
sh_ dumpsys wifi | grep -m1 -E '^Wi-Fi is'
sh_ dumpsys wifi | grep -m1 -E 'mWifiInfo|SSID: .*RSSI' | cut -c1-400
sh_ ip -4 addr show wlan0 2>/dev/null | grep inet
sh_ cat /sys/class/net/wlan0/address

sec "Vidéo — écran (wm size / density / display)"
sh_ wm size
sh_ wm density
sh_ dumpsys display | grep -m3 -E 'mBaseDisplayInfo|mDefaultModeId|supportedModes' | cut -c1-400
sh_ dumpsys display | grep -m1 -oE 'HdrCapabilities\{[^}]*\}'

sec "Vidéo — décodeurs matériels (media_codecs*.xml)"
for f in $(sh_ "ls /vendor/etc/media_codecs*.xml /system/etc/media_codecs*.xml /odm/etc/media_codecs*.xml 2>/dev/null" | grep "^/"); do
  echo "--- $f"
  sh_ cat "$f" | sed -n '/<Decoders>/,/<\/Decoders>/p' | grep -oE '<MediaCodec name="[^"]+"( type="[^"]+")?|<Type name="[^"]+"|<Limit name="(size|measured-frame-rate[^"]*|block-count|bitrate)"[^>]*' | sed 's/^/  /'
done
echo "--- mime vidéo supportés (dumpsys media.player, résumé)"
sh_ dumpsys media.player 2>/dev/null | grep -iE 'decoder|video/' | sort -u | head -40

sec "Audio — sorties"
sh_ dumpsys audio | grep -m5 -iE 'Devices:|output|stream_music' | cut -c1-200
sh_ dumpsys media.audio_flinger | grep -m10 -E 'Output thread|Output device|Sample rate|HAL format|Channel count' | cut -c1-200

sec "Lecteurs vidéo installés"
for p in com.mb.android tv.emby.embyatv org.jellyfin.mobile org.jellyfin.androidtv org.videolan.vlc org.xbmc.kodi \
         com.mxtech.videoplayer.ad is.xyz.mpv com.plexapp.android; do ver "$p"; done

sec "Applications clés (versions)"
for p in com.android.vending com.google.android.gms com.google.android.gsf com.android.chrome \
         com.google.android.webview com.android.webview \
         io.homeassistant.companion.android io.homeassistant.companion.android.minimal \
         de.ozerov.fully com.lenovo.launcher com.lenovo.ota us.zoom.videomeetings com.microsoft.skype.teams.ipphone; do
  ver "$p"; done

sec "WebView actif"
sh_ dumpsys webviewupdate | head -20

sec "Lanceur / app d'accueil"
sh_ cmd package resolve-activity --brief -c android.intent.category.HOME -a android.intent.action.MAIN 2>/dev/null | tail -1

sec "Comptes (types uniquement)"
sh_ dumpsys account | grep -E 'Account \{|Accounts:' | sed -E 's/name=[^,]*/name=<masqué>/'

sec "Paquets (pm list packages -f)"
sh_ pm list packages -f | sort
echo "-- désactivés --"; sh_ pm list packages -d | sort
echo "-- tiers (-3) --"; sh_ pm list packages -3 | sort
} > "$OUT"

echo "Audit écrit dans $OUT ($(wc -l < "$OUT") lignes)"
