#!/usr/bin/env bash
# tout.sh — run the whole recipe for one device: 01 → 07 (each step logs and journals its undo).
# Usage: ./tout.sh conf/<name>.conf [--dry-run] [--serial S]
set -e; cd "$(dirname "$0")"
for s in 01_root_edl 02_webview 03_services 04_nettoyage 05_apps 06_reglages 07_adb_wifi; do
  echo "================ $s"; ./$s.sh "$@"
done
