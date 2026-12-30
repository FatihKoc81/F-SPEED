#!/usr/bin/env bash
set -euo pipefail
PKG=com.fatihkoc.fspeed
mkdir -p native-evidence
adb install -t "$RUNNER_TEMP/fspeed-native.apk"
adb shell pm clear "$PKG"
for phase in fresh restart; do
  adb logcat -c
  adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1
  for i in {1..120}; do
    adb logcat -d > "native-evidence/$phase.log"
    if grep -F "FSPEED RENDER NATIVE FAIL" "native-evidence/$phase.log"; then exit 1; fi
    if grep -F "FSPEED RENDER NATIVE PASS $phase" "native-evidence/$phase.log"; then break; fi
    sleep 2
  done
  grep -F "FSPEED RENDER NATIVE PASS $phase" "native-evidence/$phase.log"
  adb shell pidof "$PKG"
  adb exec-out screencap -p > "native-evidence/$phase.png"
  adb shell am force-stop "$PKG"
done
