#!/usr/bin/env bash
# 00_telecharger.sh — download everything into telechargements/ and write SHA256SUMS.
# Official sources only: Magisk (GitHub), Home Assistant (GitHub), microG (GitHub, GPG), Aurora Store (F-Droid, GPG),
# Firefox armeabi-v7a (Mozilla). Emby and Google WebView are not published as APK: pull them from a device
# (adb shell pm path <pkg>; adb pull ...) or install them with Aurora Store.
# Usage: [HA_VERSION=2026.11.1] ./00_telecharger.sh
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)/telechargements"; mkdir -p "$D"; cd "$D"
gh_latest() { curl -fsSL "https://api.github.com/repos/$1/releases/latest" | jq -r .tag_name; }
get() { [ -s "$2" ] && { echo "have $2"; return; }; echo "get  $2"; curl -fsSL -o "$2.part" "$1" && mv "$2.part" "$2"; }

MV=$(gh_latest topjohnwu/Magisk); get "https://github.com/topjohnwu/Magisk/releases/download/$MV/Magisk-$MV.apk" "Magisk-$MV.apk"
HV=${HA_VERSION:-$(gh_latest home-assistant/android)}
for v in full minimal; do get "https://github.com/home-assistant/android/releases/download/$HV/app-$v-release.apk" "ha-$HV-app-$v-release.apk"; done
GV=$(gh_latest microg/GmsCore)
curl -fsSL "https://api.github.com/repos/microg/GmsCore/releases/tags/$GV" | jq -r '.assets[].browser_download_url' \
 | grep -E '/com\.(google\.android\.gms|android\.vending)-[0-9]+\.apk(\.asc)?$' | while read -r u; do get "$u" "microg-$(basename "$u")"; done
AC=$(curl -fsSL https://f-droid.org/api/v1/packages/com.aurora.store | jq -r .suggestedVersionCode)
get "https://f-droid.org/repo/com.aurora.store_$AC.apk" "aurora-store-$AC.apk"; get "https://f-droid.org/repo/com.aurora.store_$AC.apk.asc" "aurora-store-$AC.apk.asc"
FV=$(curl -fsSL https://product-details.mozilla.org/1.0/mobile_versions.json | jq -r .version)
get "https://ftp.mozilla.org/pub/fenix/releases/$FV/android/fenix-$FV-android-armeabi-v7a/fenix-$FV.multi.android-armeabi-v7a.apk" "firefox-$FV-armeabi-v7a.apk"

export GNUPGHOME="$(mktemp -d)"
for a in *.asc; do gpg -q --keyserver hkps://keys.openpgp.org --keyserver-options auto-key-retrieve --verify "$a" "${a%.asc}" 2>&1 | grep -E 'Good|BAD' | sed "s|^|$a: |"; done
rm -rf "$GNUPGHOME"
find . -type f ! -name SHA256SUMS ! -name '*.part' | sort | xargs sha256sum > SHA256SUMS
echo "Done. Missing on purpose: Emby (pull from a device into telechargements/emby-<ver>/), Google WebView (Aurora Store)."
