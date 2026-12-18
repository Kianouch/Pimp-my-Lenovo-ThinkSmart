#!/usr/bin/env bash
# 01_root_edl.sh — root with Magisk WITHOUT unlocking the bootloader and WITHOUT wiping data.
#   phases: read (EDL: GPT + boot backup) -> patch (in Android, magiskboot over adb) -> write (EDL, asks OUI)
# Usage: ./01_root_edl.sh conf/<name>.conf [read|patch|write|all] [--dry-run] [--serial S] [--yes]
. "$(dirname "$0")/lib/commun.sh"
PHASE="${EXTRA_ARGS[0]:-all}"
# MAGISK_APK (conf) pins a version; Magisk v31.1 magiskboot fails on this zImage kernel ("invalid gzip header"), v30.7 works
[ -n "${MAGISK_APK:-}" ] || MAGISK_APK="$(ls "$DL_DIR"/Magisk-v*.apk 2>/dev/null | sort -V | tail -1)"
[ -n "$MAGISK_APK" ] || [ "$DRY_RUN" = 1 ] || die "no Magisk-v*.apk in $DL_DIR (run 00_telecharger.sh)"
LOADER_OPT=(); [ -n "$EDL_LOADER" ] && LOADER_OPT=(--loader="$EDL_LOADER")
ORIG="$ETAT/boot-orig.img"; PATCHED="$ETAT/boot-magisk.img"
# Lenovo-signed Firehose programmers known to work on CD-18781Y (PK_HASH b9eca30d…0c14)
KNOWN_LOADERS="82de738475737c8a31cb64791a2111a459f5f3c7bbc3acfd0970d155498f0887 04e7f2f9495a2e7c70848a3587ee6336c9ab58e27f3153c1513a83d79133f5c6"
if [ -n "$EDL_LOADER" ] && [ "$DRY_RUN" = 0 ]; then
  [ -f "$EDL_LOADER" ] || die "EDL_LOADER not found: $EDL_LOADER"
  h=$(sha256sum "$EDL_LOADER" | cut -d' ' -f1)
  grep -qw "$h" <<<"$KNOWN_LOADERS" || confirm "Loader sha256 $h is not a known-good ThinkSmart View programmer. Use it anyway?" || die "cancelled"
fi

wait_edl() {
  [ "$DRY_RUN" = 1 ] && { echo "[dry-run] wait for Qualcomm EDL device 05c6:9008"; return; }
  log "waiting for EDL (05c6:9008). If nothing happens: unplug, hold BOTH volume keys, plug power, release after 5 s."
  for _ in $(seq 120); do lsusb -d 05c6:9008 >/dev/null 2>&1 && return 0; sleep 1; done; die "no EDL device after 2 min"
}
wait_adb() {
  [ "$DRY_RUN" = 1 ] && { echo "[dry-run] adb wait-for-device + boot completed"; return; }
  log "waiting for Android to boot…"; A wait-for-device
  until [ "$(q getprop sys.boot_completed)" = 1 ]; do sleep 3; done
}
to_edl() {
  if [ "$DRY_RUN" = 0 ] && lsusb -d 05c6:9008 >/dev/null 2>&1; then log "already in EDL"; return; fi
  if [ "$DRY_RUN" = 1 ] || A get-state >/dev/null 2>&1; then run A reboot edl; fi
  wait_edl
}

phase_read() {
  [ -s "$ORIG" ] && { log "backup already present: $ORIG (kept, not overwritten)"; return; }
  to_edl
  run bash -c "$EDL_BIN printgpt ${LOADER_OPT[*]} > '$ETAT/gpt.txt'"
  run "$EDL_BIN" r boot "$ORIG" "${LOADER_OPT[@]}"
  run bash -c "sha256sum '$ORIG' > '$ORIG.sha256'"
  run "$EDL_BIN" reset "${LOADER_OPT[@]}"
  log "boot backup: $ORIG"
}

phase_patch() {
  wait_adb; need_device
  local T=/data/local/tmp/tsv-magisk W="$KIT_DIR/build/magisk-patch"
  run rm -rf "$W"; run mkdir -p "$W"
  run unzip -qo "$MAGISK_APK" 'assets/*' 'lib/armeabi-v7a/*' -d "$W"
  for b in magiskboot magiskinit magisk magiskpolicy init-ld busybox; do run cp "$W/lib/armeabi-v7a/lib$b.so" "$W/$b"; done
  run cp "$W/assets/boot_patch.sh" "$W/assets/util_functions.sh" "$W/"
  if [ -f "$W/assets/stub.apk" ] || [ "$DRY_RUN" = 1 ]; then run cp "$W/assets/stub.apk" "$W/"; fi   # Magisk <= 30.x needs it
  adbs "rm -rf $T && mkdir -p $T"
  for f in magiskboot magiskinit magisk magiskpolicy init-ld busybox boot_patch.sh util_functions.sh stub.apk; do [ -e "$W/$f" ] || [ "$DRY_RUN" = 1 ] || continue; run A push "$W/$f" "$T/$f"; done
  run A push "$ORIG" "$T/boot.img"
  # stock 8.1, /data encrypted -> keep forceencrypt; verity removed like the Magisk app does on legacy devices
  adbs "cd $T && chmod 755 * && KEEPVERITY=false KEEPFORCEENCRYPT=true sh ./boot_patch.sh $T/boot.img"
  run A pull "$T/new-boot.img" "$PATCHED"
  adbs "rm -rf $T"
  if [ "$DRY_RUN" = 0 ] && [ ! -s "$PATCHED" ]; then
    die "patch failed. Fallback: install $MAGISK_APK, push $ORIG to /sdcard/Download, Magisk > Install > Select and patch a file, then pull /sdcard/Download/magisk_patched-*.img to $PATCHED"
  fi
  run bash -c "sha256sum '$PATCHED' > '$PATCHED.sha256'"
  log "patched image: $PATCHED"
}

phase_write() {
  [ "$DRY_RUN" = 1 ] || [ -s "$PATCHED" ] || die "no patched image ($PATCHED)"
  confirm "About to WRITE the boot partition of $NOM with $PATCHED (backup: $ORIG)." || die "cancelled"
  to_edl
  run "$EDL_BIN" w boot "$PATCHED" "${LOADER_OPT[@]}"
  undo_host "EDL w boot $ORIG"
  run "$EDL_BIN" reset "${LOADER_OPT[@]}"
  wait_adb
  run A install -r "$MAGISK_APK"
  undo_sh "pm uninstall com.topjohnwu.magisk"
  log "Done. On the screen: open Magisk once (finish setup if asked, it may reboot), then Superuser > allow Shell. Check: adb shell su -c id"
}

case "$PHASE" in
  read) phase_read;; patch) phase_patch;; write) phase_write;;
  all) phase_read; phase_patch; phase_write;;
  *) die "unknown phase $PHASE";;
esac
exit 0
