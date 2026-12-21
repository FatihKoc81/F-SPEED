#!/usr/bin/env bash
# Produces a Play upload candidate only. Does not upload, publish or generate a key.
set +x
set -euo pipefail
project="$(cd "$(dirname "$0")" && pwd)"
godot="${GODOT_BIN:-godot}"
output="$(dirname "$project")/F-SPEED-Play.aab"
: "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?Verified Play upload keystore path is required}"
: "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:?Verified Play upload key alias is required}"
: "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?Verified Play upload key password is required}"
: "${BUNDLETOOL_JAR:?Path to official bundletool JAR is required}"
test -s "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH"
test -s "$BUNDLETOOL_JAR"
test -f "$project/android/build/build.gradle" || { echo "Install the matching Godot Android Gradle build template first." >&2; exit 2; }
[[ "$("$godot" --version)" == 4.[78].* ]] || { echo "Use Godot 4.7 or 4.8 and matching export templates." >&2; exit 2; }
game_code="$(awk '/^const VERSION_CODE := / {print $4}' "$project/scripts/game_state.gd")"
store_code="$(awk '/^\[preset\.1\.options\]$/ { store=1; next } store && /^version\/code=/ { sub(".*=", ""); print; exit }' "$project/export_presets.cfg")"
[[ "$store_code" =~ ^[0-9]+$ && "$store_code" == "$game_code" ]] || { echo "Play preset and game version codes do not match." >&2; exit 2; }
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
"$godot" --headless --editor --path "$project" --import
"$godot" --headless --path "$project" --export-release "Google Play" "$work/game.aab"
test -s "$work/game.aab"
LC_ALL=C jarsigner -verify "$work/game.aab" > "$work/signature.txt"
grep -qx 'jar verified\.' "$work/signature.txt"
java -jar "$BUNDLETOOL_JAR" validate --bundle="$work/game.aab"
java -jar "$BUNDLETOOL_JAR" dump manifest --bundle="$work/game.aab" --module=base > "$work/manifest.xml"
python3 - "$work/manifest.xml" "$store_code" <<'PY'
import sys
import xml.etree.ElementTree as ET
root = ET.parse(sys.argv[1]).getroot()
a = "{http://schemas.android.com/apk/res/android}"
assert root.attrib["package"] == "com.fatihkoc.fspeed"
assert root.attrib[a + "versionCode"] == sys.argv[2]
assert int(root.find("uses-sdk").attrib[a + "targetSdkVersion"]) >= 36
assert all(el.attrib.get(a + "name") != "android.permission.REQUEST_INSTALL_PACKAGES" for el in root if el.tag.startswith("uses-permission"))
PY
mv "$work/game.aab" "$output"
printf "Verified artifact: %s\n" "$output"
