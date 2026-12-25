#!/usr/bin/env bash
# F-SPEED Test only. Never creates/replaces a signing key.
set -euo pipefail
umask 077
cd "$(dirname "$0")"
PROJECT="$PWD"
GODOT_BIN="${GODOT_BIN:-godot}"
: "${ANDROID_HOME:?Set Android SDK path}"
: "${FSPEED_TEST_KEYSTORE:?Use the owner-only persistent Test signer}"
: "${FSPEED_TEST_PASSWORD_FILE:?Use private password file}"
EXPECTED_PACKAGE="com.fatihkoc.fspeed.rivals.test"
EXPECTED_CERT="ae57399358c202f264663d4df997a1a5f1ff924e322f0516fac34c35491906ec"
ALIAS="fspeed-test"
OUT="${1:-$PROJECT/../release}"
[[ "$OUT" = /* ]] || OUT="$PROJECT/$OUT"
mkdir -p "$OUT"
test -s "$FSPEED_TEST_KEYSTORE" && test -s "$FSPEED_TEST_PASSWORD_FILE"
grep -Fx 'package/unique_name="com.fatihkoc.fspeed.rivals.test"' export_presets.cfg
grep -Fx 'package/name="F-SPEED Test"' export_presets.cfg
grep -Fx 'package/signed=false' export_presets.cfg
CODE="$(awk -F= '/^version\/code=/{print $2}' export_presets.cfg)"
NAME="$(awk -F= '/^version\/name=/{gsub(/"/,"",$2);print $2}' export_presets.cfg)"
[[ "$CODE" =~ ^[1-9][0-9]*$ && "$NAME" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
[[ "$(awk '/^const VERSION_CODE :=/{print $4}' scripts/game_state.gd)" == "$CODE" ]]
[[ "$(awk '/^const VERSION_NAME :=/{gsub(/"/,"",$4);print $4}' scripts/game_state.gd)" == "$NAME" ]]
CERT="$OUT/public-cert.der"
keytool -exportcert -alias "$ALIAS" -keystore "$FSPEED_TEST_KEYSTORE" -storepass:file "$FSPEED_TEST_PASSWORD_FILE" -file "$CERT" >/dev/null
echo "$EXPECTED_CERT  $CERT" | sha256sum -c -
VERSION_DIR="$("$GODOT_BIN" --version | sed 's/\.official.*//')"
TEMPLATE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$VERSION_DIR"
test -s "$TEMPLATE_DIR/android_source.zip" && test -s "$TEMPLATE_DIR/android_release.apk"
python3 android_updater/prepare.py "$TEMPLATE_DIR/android_source.zip"
chmod +x android/build/gradlew
export ANDROID_SDK_ROOT="$ANDROID_HOME"
"$GODOT_BIN" --headless --editor --path "$PROJECT" --import > "$OUT/import-release.log" 2>&1
! grep -E 'SCRIPT ERROR|Parse Error' "$OUT/import-release.log"
"$GODOT_BIN" --headless --path "$PROJECT" --export-release Android "$OUT/unsigned.apk" > "$OUT/export-release.log" 2>&1 || { tail -100 "$OUT/export-release.log"; exit 1; }
SDK="$ANDROID_HOME/build-tools/36.1.0"
"$SDK/zipalign" -P 16 -f 4 "$OUT/unsigned.apk" "$OUT/aligned.apk"
APK="$OUT/F-SPEED-Test.apk"
"$SDK/apksigner" sign --ks "$FSPEED_TEST_KEYSTORE" --ks-key-alias "$ALIAS" --ks-pass "file:$FSPEED_TEST_PASSWORD_FILE" --key-pass "file:$FSPEED_TEST_PASSWORD_FILE" --out "$APK" "$OUT/aligned.apk"
"$SDK/apksigner" verify --verbose --print-certs "$APK" > "$OUT/cert-verification.txt"
grep -Fi "$EXPECTED_CERT" "$OUT/cert-verification.txt"
"$SDK/aapt2" dump badging "$APK" > "$OUT/badging.txt"
grep -F "package: name='$EXPECTED_PACKAGE' versionCode='$CODE' versionName='$NAME'" "$OUT/badging.txt"
grep -Fx "application-label:'F-SPEED Test'" "$OUT/badging.txt"
grep -F 'android.permission.REQUEST_INSTALL_PACKAGES' "$OUT/badging.txt"
python3 - "$APK" "$CODE" "$NAME" "$OUT/update.json" <<'PY'
from pathlib import Path
from zipfile import ZipFile
import sys,json,hashlib
apk=Path(sys.argv[1])
with ZipFile(apk) as z:
    assert z.testzip() is None
    assert any(b'FSpeedUpdater' in z.read(n) for n in z.namelist() if n.startswith('classes') and n.endswith('.dex'))
    assert any(b'rivals-test-latest' in z.read(n) for n in z.namelist() if n.startswith('classes') and n.endswith('.dex'))
    for d in ('fleet','light'):
        matches=[n for n in z.namelist() if '/'+d+'/' in n and n.endswith('.fsc')]
        # Godot can export raw resources inside game PCK; explicit assets used by this project are expected.
        if matches: assert len(matches)==41,(d,len(matches))
Path(sys.argv[4]).write_text(json.dumps(dict(packageName='com.fatihkoc.fspeed.rivals.test',asset='F-SPEED-Test.apk',versionCode=int(sys.argv[2]),versionName=sys.argv[3],sha256=hashlib.sha256(apk.read_bytes()).hexdigest(),bytes=apk.stat().st_size),separators=(',',':'))+'\n')
PY
rm -f "$OUT/aligned.apk" "$OUT/unsigned.apk"
cat "$OUT/update.json"
