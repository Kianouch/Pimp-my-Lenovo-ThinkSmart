#!/usr/bin/env bash
# 02_webview.sh — make a modern WebView the system provider (stock 8.1 only accepts its 2017 WebView 61).
# Builds a static RRO overlay of framework-res (config_webview_packages) shipped as a Magisk module.
# WEBVIEW=google : Google Android System WebView (138 = last release for Android 8.x/9), signature pinned
#                  from the APK installed on the device (or WEBVIEW_APK).
# Usage: ./02_webview.sh conf/<name>.conf [--dry-run] [--serial S]
. "$(dirname "$0")/lib/commun.sh"
need_device; need_root
PY="${PY:-$KIT_DIR/../tools/venv/bin/python}"; command -v "$PY" >/dev/null || PY=python3
case "$WEBVIEW" in
  google) WV=com.google.android.webview;;
  system) log "WEBVIEW=system: nothing to do"; exit 0;;
  *) WV="$WEBVIEW";;   # any other package name
esac
B="$KIT_DIR/build/webview"; MOD="$B/module"; run rm -rf "$B"; run mkdir -p "$B/res/xml" "$MOD/system/vendor/overlay"

# 1. provider installed & enabled?
if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] (if $WV missing) adb install ${WEBVIEW_APK:-<WEBVIEW_APK>} ; (if disabled) pm enable $WV"
elif ! q "pm list packages $WV" | grep -qx "package:$WV"; then
  [ -n "$WEBVIEW_APK" ] || die "$WV not installed: install it (Aurora Store) or set WEBVIEW_APK"
  if [ -d "$WEBVIEW_APK" ]; then run A install-multiple -r "$WEBVIEW_APK"/*.apk; else run A install -r "$WEBVIEW_APK"; fi
  undo_sh "pm uninstall $WV"
fi
if q "pm list packages -d" | grep -qx "package:$WV"; then sus "pm enable $WV"; undo_sh "pm disable-user --user 0 $WV"; fi

# 2. signature of the provider + framework-res of THIS device
APKPATH="$(q "pm path $WV" | grep -m1 base.apk | sed 's/^package://')"
run A pull "${APKPATH:-/data/app/$WV/base.apk}" "$B/provider.apk"
run A pull /system/framework/framework-res.apk "$B/framework-res.apk"
SIG="SIGNATURE_BASE64"; [ "$DRY_RUN" = 1 ] || SIG="$("$PY" -I "$KIT_DIR/lib/cert_der_b64.py" "$B/provider.apk")" || die "cannot read signature"

# 3. overlay sources
[ "$DRY_RUN" = 1 ] || {
cat > "$B/AndroidManifest.xml" <<X
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="org.tsvkit.webviewoverlay" android:versionCode="1" android:versionName="1.0">
  <overlay android:targetPackage="android" android:isStatic="true" android:priority="90"/>
</manifest>
X
cat > "$B/res/xml/config_webview_packages.xml" <<X
<?xml version="1.0" encoding="utf-8"?>
<webviewproviders>
  <webviewprovider description="Android System WebView" packageName="$WV" availableByDefault="true">
    <signature>$SIG</signature>
  </webviewprovider>
  <webviewprovider description="Stock WebView (fallback)" packageName="com.android.webview" availableByDefault="true" isFallback="false"/>
</webviewproviders>
X
cat > "$MOD/module.prop" <<X
id=tsv-webview
name=TSV WebView provider overlay
version=1.0
versionCode=1
author=tsv-kit
description=Allows $WV as WebView provider on Android 8.1 (static RRO in /vendor/overlay)
X
}
# 4. build + sign (local key, created once)
KS="$KIT_DIR/cle/tsvkit.jks"; PW="$KIT_DIR/cle/password"
if [ ! -s "$KS" ]; then
  run bash -c "umask 077; head -c 24 /dev/urandom | base64 > '$PW'"
  run bash -c "keytool -genkeypair -keystore '$KS' -alias tsvkit -keyalg RSA -keysize 2048 -validity 10000 -dname CN=tsvkit -storepass \"\$(cat '$PW')\" -keypass \"\$(cat '$PW')\" >/dev/null 2>&1"
fi
run aapt package -f -M "$B/AndroidManifest.xml" -S "$B/res" -I "$B/framework-res.apk" --min-sdk-version 27 --target-sdk-version 27 -F "$B/unsigned.apk"
run zipalign -f 4 "$B/unsigned.apk" "$B/aligned.apk"
run bash -c "apksigner sign --ks '$KS' --ks-pass file:'$PW' --out '$MOD/system/vendor/overlay/TsvWebviewOverlay.apk' '$B/aligned.apk'"

# 5. install module, reboot, select provider
install_module "$MOD" tsv-webview

# Firmwares that ship their own su (e.g. Kingston OS userdebug: /system/xbin/su) make Magisk report an
# "abnormal state": mask it with an empty file through a Magisk module (undo = remove the module).
if q "ls -l /system/xbin/su" | grep -q -- '-rws'; then
  H="$KIT_DIR/build/hide-su"; run rm -rf "$H"; run mkdir -p "$H/system/xbin"
  [ "$DRY_RUN" = 1 ] || { : > "$H/system/xbin/su"; printf 'id=tsv-hide-su\nname=TSV hide stock su\nversion=1.0\nversionCode=1\nauthor=tsv-kit\ndescription=Masks the firmware su so Magisk is the only su\n' > "$H/module.prop"; }
  install_module "$H" tsv-hide-su
fi
run A reboot; [ "$DRY_RUN" = 1 ] || { A wait-for-device; until [ "$(q getprop sys.boot_completed)" = 1 ]; do sleep 3; done; }
adbs "cmd webviewupdate set-webview-implementation $WV"
undo_sh "cmd webviewupdate set-webview-implementation com.android.webview"
[ "$DRY_RUN" = 1 ] || q "dumpsys webviewupdate" | grep -E 'Current WebView package|Valid package|Invalid package' | tee -a "$LOG"
exit 0
