#!/usr/bin/env bash
set -euo pipefail
PKG=com.fatihkoc.fspeed.gamepadtest
adb shell getprop ro.product.cpu.abilist | tee evidence/abi.txt
adb install -g /tmp/testapk/F-SPEED-Gamepad-Test-8.6.3.apk | tee evidence/install-old.txt
grep -q Success evidence/install-old.txt
adb shell dumpsys package "$PKG" > evidence/package-old.txt
grep -q 'versionCode=89' evidence/package-old.txt
adb shell dumpsys package "$PKG" | grep firstInstallTime | head -1 > evidence/first-old.txt
adb install -r -g /tmp/testapk/F-SPEED-Gamepad-Test-8.6.4.apk | tee evidence/install.txt
grep -q Success evidence/install.txt
adb shell dumpsys package "$PKG" > evidence/package.txt
grep -q 'versionCode=90' evidence/package.txt
adb shell dumpsys package "$PKG" | grep firstInstallTime | head -1 > evidence/first-new.txt
diff -u evidence/first-old.txt evidence/first-new.txt
# Let the stock Android launcher finish boot-time locale/theme broadcasts before creating a Vulkan surface.
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 0
adb shell wm user-rotation lock 0 || true
sleep 45
adb shell dumpsys display | grep -Ei 'rotation|mDisplayInfo' | head -30 > evidence/display-before.txt || true
adb logcat -c
adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p "$PKG" | tee evidence/start.txt
for i in 1 2 3 4 5 6; do
  sleep 10
  printf 'Sample %s\n' "$i"
  adb shell pidof "$PKG" | tee -a evidence/pid-samples.txt || true
done
adb shell pidof "$PKG" | tee evidence/pid.txt || true
adb shell dumpsys activity activities | grep -E 'topResumedActivity|mResumedActivity' | tee evidence/resumed.txt || true
adb exec-out screencap -p > evidence/launch.png || true
adb logcat -d > evidence/logcat.txt || true
adb logcat -b crash -d > evidence/crash.txt || true
grep -Ei 'Fatal signal|Fatal exception|FATAL:|UnsatisfiedLinkError|ActivityTaskManager.*(crash|died)|AndroidRuntime|Godot.*(error|failed)' evidence/logcat.txt | tail -70 || true
cat evidence/crash.txt || true
test -s evidence/pid.txt
grep -q "$PKG" evidence/resumed.txt
if grep -A8 'FATAL EXCEPTION' evidence/logcat.txt | grep -q "$PKG"; then echo 'F-SPEED native fatal exception'; exit 1; fi
echo "NATIVE F-SPEED 8.6.3 TO 8.6.4 SAME-SIGNATURE UPGRADE AND LAUNCH PASS" | tee evidence/status.txt
