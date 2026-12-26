#!/usr/bin/env bash
set -euo pipefail
PKG=com.fatihkoc.fspeed.astra
BASE=com.fatihkoc.fspeed
GAMEPAD=com.fatihkoc.fspeed.gamepadtest
adb shell getprop ro.product.cpu.abilist | tee evidence/abi.txt
adb install -g /tmp/astra/base.apk | tee evidence/base-install.txt
adb install -g /tmp/astra/gamepad.apk | tee evidence/gamepad-install.txt
grep -q Success evidence/base-install.txt
grep -q Success evidence/gamepad-install.txt
adb shell dumpsys package "$BASE" > evidence/base-before.txt
adb shell dumpsys package "$GAMEPAD" > evidence/gamepad-before.txt
adb shell pm path "$BASE" | tee evidence/base-before-path.txt
adb shell pm path "$GAMEPAD" | tee evidence/gamepad-before-path.txt
adb install -g /tmp/astra/F-SPEED-Astra-9.5.0.apk | tee evidence/astra-install.txt
grep -q Success evidence/astra-install.txt
adb shell dumpsys package "$PKG" > evidence/astra-package.txt
grep -q 'versionCode=95' evidence/astra-package.txt
adb shell pm path "$BASE" | tee evidence/base-after-path.txt
adb shell pm path "$GAMEPAD" | tee evidence/gamepad-after-path.txt
adb shell pm path "$PKG" | tee evidence/astra-after-path.txt
cmp evidence/base-before-path.txt evidence/base-after-path.txt
cmp evidence/gamepad-before-path.txt evidence/gamepad-after-path.txt
adb shell dumpsys package "$BASE" | grep firstInstallTime | head -1 > evidence/base-after-first.txt
grep firstInstallTime evidence/base-before.txt | head -1 > evidence/base-before-first.txt
cmp evidence/base-before-first.txt evidence/base-after-first.txt
adb shell dumpsys package "$GAMEPAD" | grep firstInstallTime | head -1 > evidence/gamepad-after-first.txt
grep firstInstallTime evidence/gamepad-before.txt | head -1 > evidence/gamepad-before-first.txt
cmp evidence/gamepad-before-first.txt evidence/gamepad-after-first.txt
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 0
adb shell wm user-rotation lock 0 || true
sleep 45
adb logcat -c
# The supplied Godot template has actual MAIN+LAUNCHER, but no DEFAULT category.
# Android launcher queries categories without MATCH_DEFAULT_ONLY; prove this actual registered launcher.
adb shell cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p "$PKG" | tee evidence/launcher-query.txt
grep -F "$PKG/com.godot.game.GodotApp" evidence/launcher-query.txt
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 | tee evidence/start.txt
grep -q 'Events injected: 1' evidence/start.txt
sleep 8
if ! adb shell pidof "$PKG" > evidence/initial-pid.txt; then
  adb shell am start -W -n "$PKG/com.godot.game.GodotApp" | tee evidence/explicit-start.txt
  grep -q 'Status: ok' evidence/explicit-start.txt
fi
for i in $(seq 1 12); do sleep 10; adb shell pidof "$PKG" | tee -a evidence/pid-samples.txt || true; done
adb exec-out screencap -p > evidence/home.png || true
adb logcat -d > evidence/home-logcat.txt || true
read X Y < <(python3 - <<'PY'
import struct
b=open('evidence/home.png','rb').read(); w,h=struct.unpack('>II',b[16:24])
print(round(w*.21),round(h*.785))
PY
)
adb shell input tap "$X" "$Y" || true
sleep 45
adb exec-out screencap -p > evidence/garage.png || true
adb shell pidof "$PKG" | tee evidence/pid.txt || true
adb shell dumpsys activity activities | grep -E 'topResumedActivity|mResumedActivity' | tee evidence/resumed.txt || true
adb logcat -d > evidence/logcat.txt || true
adb logcat -b crash -d > evidence/crash.txt || true
grep -Ei 'OnGodotMainLoopStarted|Godot Engine|Vulkan.*Mobile|Fatal signal|Fatal exception|ANR in com.fatihkoc.fspeed.astra|SCRIPT ERROR|Godot.*(error|failed)' evidence/logcat.txt | tail -60 || true
test -s evidence/pid.txt
grep -q "$PKG" evidence/resumed.txt
if grep -Eq 'ANR in com\.fatihkoc\.fspeed\.astra|Fatal signal' evidence/logcat.txt; then exit 1; fi
echo "ASTRA NATIVE THREE-PACKAGE COEXISTENCE AND SCREEN EVIDENCE READY" | tee evidence/status.txt
