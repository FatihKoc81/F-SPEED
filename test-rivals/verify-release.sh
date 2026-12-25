#!/usr/bin/env bash
set -euo pipefail
APK="${1:?Signed APK path}"
META="${2:?update.json path}"
PRIOR_META="${3:-}"
SDK="${ANDROID_HOME:?Android SDK}/build-tools/36.1.0"
EXPECTED="ae57399358c202f264663d4df997a1a5f1ff924e322f0516fac34c35491906ec"
PKG="com.fatihkoc.fspeed.rivals.test"
SIGN="$("$SDK/apksigner" verify --print-certs "$APK")"
grep -Fx "Signer #1 certificate SHA-256 digest: $EXPECTED" <<< "$SIGN"
test "$(grep -c '^Signer #[0-9]* certificate SHA-256 digest:' <<< "$SIGN")" = 1
BADGING="$("$SDK/aapt2" dump badging "$APK")"
grep -Fx "application-label:'F-SPEED Test'" <<< "$BADGING"
grep -F 'android.permission.REQUEST_INSTALL_PACKAGES' <<< "$BADGING"
PKG="$PKG" BADGING="$BADGING" python3 - "$APK" "$META" "$PRIOR_META" <<'PY'
import hashlib,json,os,sys,zipfile
from pathlib import Path
apk,meta,prior=sys.argv[1:]
p=Path(apk); m=json.loads(Path(meta).read_text())
assert m["packageName"]==os.environ["PKG"]
assert m["asset"]=="F-SPEED-Test.apk"
assert m["versionCode"]>=91
assert m["sha256"]==hashlib.sha256(p.read_bytes()).hexdigest()
assert m["bytes"]==p.stat().st_size
assert f"package: name='{m['packageName']}' versionCode='{m['versionCode']}' versionName='{m['versionName']}'" in os.environ["BADGING"]
if prior:
    previous=json.loads(Path(prior).read_text())
    assert m["versionCode"]>previous["versionCode"],"Test versionCode must increase"
with zipfile.ZipFile(p) as z:
    assert z.testzip() is None
    dex=[z.read(n) for n in z.namelist() if n.startswith("classes") and n.endswith(".dex")]
    assert any(b"FSpeedUpdater" in d for d in dex),"Native updater missing"
    assert any(b"rivals-test-latest" in d for d in dex),"Stable feed mismatch"
    assert any(b"ae57399358c202f264663d4df997a1a5f1ff924e322f0516fac34c35491906ec" in d for d in dex),"Pinned signer missing"
print("Permanent Test APK verification passed:", m["versionName"], m["versionCode"], m["sha256"])
PY
