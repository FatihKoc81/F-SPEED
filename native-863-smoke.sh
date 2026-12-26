#!/usr/bin/env bash
set -euo pipefail
PKG=com.fatihkoc.fspeed.gamepadtest
adb shell getprop ro.product.cpu.abilist | tee evidence/abi.txt
adb install -g /tmp/testapk/F-SPEED-Gamepad-Test-8.6.3.apk | tee evidence/install.txt
grep -q Success evidence/install.txt
adb shell dumpsys package "$PKG" > evidence/package.txt
grep -q 'versionCode=89' evidence/package.txt
adb logcat -c
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 25
adb shell pidof "$PKG" | tee evidence/pid.txt
test -s evidence/pid.txt
adb shell dumpsys activity activities | grep -E 'topResumedActivity|mResumedActivity' | tee evidence/resumed.txt
grep -q "$PKG" evidence/resumed.txt
adb exec-out screencap -p > evidence/launch.png
adb logcat -d -t 800 > evidence/logcat.txt
if grep -A8 'FATAL EXCEPTION' evidence/logcat.txt | grep -q "$PKG"; then echo 'F-SPEED native fatal exception'; exit 1; fi
echo "NATIVE F-SPEED 8.6.3 SIGNED FRESH INSTALL AND LAUNCH PASS" | tee evidence/status.txt
