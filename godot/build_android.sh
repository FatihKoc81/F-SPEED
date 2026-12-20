#!/usr/bin/env bash
# F-SPEED Godot 4.3 Android APK dışa aktarımı (RESET NIGHT ile aynı akış).
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_PROJECT="$ROOT_DIR/godot"
OUTPUT_APK="$ROOT_DIR/F-SPEED-GODOT.apk"
GODOT_BIN="${GODOT_BIN:-godot}"
ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
KEYSTORE="${FSPEED_KEYSTORE:-$HOME/.android/fspeed-debug.keystore}"
RUNNER_TEMP="${RUNNER_TEMP:-/tmp}"

command -v "$GODOT_BIN" >/dev/null || { echo "Godot 4 executable missing" >&2; exit 2; }
command -v java >/dev/null || { echo "Java SDK missing" >&2; exit 2; }
command -v keytool >/dev/null || { echo "JDK keytool missing" >&2; exit 2; }
[[ -n "$ANDROID_HOME" && -d "$ANDROID_HOME" ]] || { echo "ANDROID_HOME invalid: $ANDROID_HOME" >&2; exit 2; }
[[ -s "$KEYSTORE" ]] || { echo "Debug keystore missing: $KEYSTORE" >&2; exit 2; }

# Oyundaki sürüm sabiti dışa aktarım sürümüyle aynı olmalı (uygulama içi güncelleme bunu karşılaştırır)
PRESET_CODE="$(grep '^version/code=' "$GODOT_PROJECT/export_presets.cfg" | head -1 | cut -d= -f2)"
GAME_CODE="$(grep '^const VERSION_CODE := ' "$GODOT_PROJECT/scripts/game_state.gd" | awk '{print $4}')"
[[ "$PRESET_CODE" == "$GAME_CODE" ]] || { echo "Sürüm uyuşmuyor: export $PRESET_CODE, oyun $GAME_CODE" >&2; exit 2; }

keytool -list -keystore "$KEYSTORE" -storetype PKCS12 -storepass fspeed-ci-debug -alias fspeeddebug >/dev/null

GODOT_VERSION="$("$GODOT_BIN" --version)"
echo "Godot: $GODOT_VERSION"
VERSION_DIR="$(echo "$GODOT_VERSION" | sed 's/\.official.*//')"
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/$VERSION_DIR"
mkdir -p "$TEMPLATE_DIR"
if [[ ! -s "$TEMPLATE_DIR/android_debug.apk" || ! -s "$TEMPLATE_DIR/android_release.apk" ]]; then
  TEMPLATE_ZIP="$RUNNER_TEMP/godot-templates.tpz"
  python3 -c 'import urllib.request,sys; urllib.request.urlretrieve("https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_export_templates.tpz", sys.argv[1])' "$TEMPLATE_ZIP"
  unzip -oq "$TEMPLATE_ZIP" -d "$RUNNER_TEMP/godot-templates"
  cp "$RUNNER_TEMP/godot-templates/templates/"* "$TEMPLATE_DIR/"
fi

CONFIG_DIR="$HOME/.config/godot"
mkdir -p "$CONFIG_DIR"
JAVA_HOME_PATH="$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")"
cat > "$CONFIG_DIR/editor_settings-4.tres" <<EOS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/java_sdk_path = "$JAVA_HOME_PATH"
export/android/debug_keystore = "$KEYSTORE"
export/android/debug_keystore_user = "fspeeddebug"
export/android/debug_keystore_pass = "fspeed-ci-debug"
EOS

export ANDROID_HOME ANDROID_SDK_ROOT="$ANDROID_HOME" JAVA_HOME="$JAVA_HOME_PATH"
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$KEYSTORE"
export GODOT_ANDROID_KEYSTORE_DEBUG_USER="fspeeddebug"
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="fspeed-ci-debug"

"$GODOT_BIN" --headless --editor --path "$GODOT_PROJECT" --import
"$GODOT_BIN" --headless --path "$GODOT_PROJECT" --export-debug "Android" "$OUTPUT_APK" --verbose
test -s "$OUTPUT_APK"

APKSIGNER="$(find "$ANDROID_HOME/build-tools" -type f -name apksigner | sort -V | tail -n 1)"
[[ -n "$APKSIGNER" ]] || { echo "apksigner missing" >&2; exit 2; }
ZIPALIGN="$(find "$ANDROID_HOME/build-tools" -type f -name zipalign | sort -V | tail -n 1)"
[[ -n "$ZIPALIGN" ]] || { echo "zipalign missing" >&2; exit 2; }

# Google TV (Vulkan'sız TCL dahil): Vulkan uses-feature zorunlu değil + TV ana ekranında LEANBACK_LAUNCHER.
python3 "$GODOT_PROJECT/tools/tv_manifest_patch.py" "$OUTPUT_APK" "$RUNNER_TEMP/fspeed-tv-unaligned.apk"
"$ZIPALIGN" -f -p 4 "$RUNNER_TEMP/fspeed-tv-unaligned.apk" "$RUNNER_TEMP/fspeed-tv-aligned.apk"
"$APKSIGNER" sign --ks "$KEYSTORE" --ks-type PKCS12 --ks-pass pass:fspeed-ci-debug --ks-key-alias fspeeddebug \
  --out "$OUTPUT_APK" "$RUNNER_TEMP/fspeed-tv-aligned.apk"
rm -f "$RUNNER_TEMP/fspeed-tv-unaligned.apk" "$RUNNER_TEMP/fspeed-tv-aligned.apk"
"$APKSIGNER" verify --verbose "$OUTPUT_APK"
"$APKSIGNER" verify --print-certs "$OUTPUT_APK"
AAPT="$(find "$ANDROID_HOME/build-tools" -type f -name aapt | sort -V | tail -n 1)"
if [[ -n "$AAPT" ]]; then
  "$AAPT" dump badging "$OUTPUT_APK" | grep -E "package:|launchable-activity|leanback|sdkVersion" || true
  "$AAPT" dump xmltree "$OUTPUT_APK" AndroidManifest.xml | grep -i -A2 "vulkan" || true
  "$AAPT" dump xmltree "$OUTPUT_APK" AndroidManifest.xml | grep -i -A1 "screenOrientation" || true
fi
echo "APK_PATH=$OUTPUT_APK"
