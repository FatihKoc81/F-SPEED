#!/usr/bin/env python3
"""Disposable CI: prove exact existing 8.8.0 package/data and separate Test app coexist.
Never uninstall or modify real user devices; only local emulator fixture marker."""
import os,pathlib,re,subprocess,sys
E=pathlib.Path(sys.argv[1]);E.mkdir(parents=True,exist_ok=True)
OLD="com.fatihkoc.fspeed.sekiz"
NEW="com.fatihkoc.fspeed.sekiz.gamepadtest"
def adb(*a,timeout=90):
    return subprocess.run(["adb",*map(str,a)],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=timeout,check=True).stdout.decode("utf-8","replace").replace("\r","")
def package(pkg,version):
    data=adb("shell","dumpsys","package",pkg)
    assert re.search(r"\bversionCode="+str(version)+r"\b",data),"package missing or wrong code "+pkg
    listed=adb("shell","cmd","package","list","packages","-U",pkg)
    m=re.search(r"(?m)^package:"+re.escape(pkg)+r"\s+uid:(\d+)\b",listed)
    actual=adb("shell","stat","-c","%u","/data/user/0/"+pkg).strip()
    assert m and actual==m.group(1),"actual PackageManager UID and private data ownership not matched "+pkg
    (E/(pkg+"-uid.txt")).write_text("PackageManager="+m.group(1)+" dataOwner="+actual+"\n")
    return actual
def old_hash():
    p=adb("shell","pm","path",OLD).strip().splitlines()
    base=[x.removeprefix("package:") for x in p if x.endswith("/base.apk")]
    assert len(base)==1
    return adb("shell","sha256sum",base[0]).split()[0]
adb("root");adb("wait-for-device")
assert "uid=0" in adb("shell","id")
assert "Success" in adb("install","-g","qa/F-SPEED-8.8.0_.apk",timeout=180)
oldid=package(OLD,101)
assert old_hash()=="4ed176606dcf9bf12f6e287f5cd944630e281fe367eed9bd5d2f3b9cbdc2794e"
base="/data/user/0/"+OLD
uidgid=adb("shell","stat","-c","%u:%g",base).strip();assert re.fullmatch(r"\d+:\d+",uidgid)
adb("shell","mkdir","-p",base+"/files")
marker=base+"/files/old-sekiz-preserved-fixture.txt"
adb("shell",f"printf '%s' original-package-stays > {marker}")
adb("shell","chown",uidgid,base+"/files",marker)
adb("shell","chmod","600",marker)
env=dict(os.environ,FSPEED_FIXTURE_MODE="digital")
# This script installs only the different NEW package from disposable QA-signed evidence.
subprocess.run([sys.executable,"godot/tools/android_pad_fixture/run_native.py",str(E)],env=env,check=True,timeout=800)
newid=package(NEW,102)
newbase=[x.removeprefix("package:") for x in adb("shell","pm","path",NEW).strip().splitlines() if x.endswith("/base.apk")]
assert len(newbase)==1
newhash=adb("shell","sha256sum",newbase[0]).split()[0]
assert newhash=="39ef4af5d1e7a66eb26f210efe296308d952652b4aef1d2cc12db9b6663fd56c","Android installed separate owner-signed APK does not match approved exact SHA"
(E/"new-installed-signed-sha.txt").write_text(newhash+"\n")
assert newid!=oldid and package(OLD,101)==oldid
assert old_hash()=="4ed176606dcf9bf12f6e287f5cd944630e281fe367eed9bd5d2f3b9cbdc2794e"
assert adb("shell","cat",marker)=="original-package-stays"
(E/"coexistence-proof.txt").write_text("Original exact APK remains installed code101 uid="+oldid+"\nSeparate native Test code102 uid="+newid+"\nOriginal private fixture marker intact and original APK SHA unchanged.\n")
print("PASS original 8.8.0 exact installed package and private data remain untouched; separate 8.8.1 native Test installed alongside and gamepad smoke passed",flush=True)
