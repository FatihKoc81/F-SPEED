#!/usr/bin/env python3
"""Disposable Android emulator only. Real HID buttons + hybrid-source Android input."""
import pathlib,re,subprocess,sys,time,unicodedata,os
from PIL import Image, ImageOps
PKG="com.fatihkoc.fspeed.sekiz"
EV=pathlib.Path(sys.argv[1]); EV.mkdir(parents=True,exist_ok=True)
def run(*args,timeout=90,check=True):
    return subprocess.run(args,check=check,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=timeout)
def adb(*args,timeout=90,check=True): return run("adb",*args,timeout=timeout,check=check)
def image_capture(name):
    p=EV/(name+".png"); p.write_bytes(adb("exec-out","screencap","-p",timeout=30).stdout)
    im=Image.open(p).convert("RGB")
    return im
def delta(a,b):
    from PIL import ImageChops,ImageStat
    a=a.resize((160,72));b=b.resize((160,72))
    return sum(ImageStat.Stat(ImageChops.difference(a,b)).mean)/3
def home_focus(im):
    w,h=im.size
    roi=im.crop((int(w*.42),int(h*.74),int(w*.56),int(h*.84)))
    data=list(roi.getdata())
    return sum(r>135 and g<r*.65 and b<r*.65 for r,g,b in data)/len(data)>.8
def wait_image(name,predicate,timeout=45):
    end=time.monotonic()+timeout
    while True:
        im=image_capture(name)
        if predicate(im): return im
        if time.monotonic()>end: return None
        time.sleep(2)
def pause_text(name,im):
    w,h=im.size; roi=ImageOps.grayscale(im.crop((int(w*.22),int(h*.12),int(w*.78),int(h*.91))))
    p=EV/(name+"-ocr-crop.png"); roi.resize((roi.width*2,roi.height*2)).save(p)
    raw=run("tesseract",str(p),"stdout","--psm","11",timeout=45).stdout.decode("utf-8","replace")
    s="".join(c for c in unicodedata.normalize("NFD",raw.upper()) if unicodedata.category(c)!="Mn")
    (EV/(name+"-ocr.txt")).write_text(s)
    return bool(re.search(r"DURAKLAT|FOTO.RAF\s+MODU|YEN.DEN\s+BA.LA",s))
def logs(name):
    data=adb("logcat","-d","-s","godot","Godot","FSpeedPadRoute","AndroidRuntime","libc",timeout=45).stdout.decode("utf-8","replace")
    (EV/name).write_text(data); return data
def check_actions(content,label,expected):
    lines=[x for x in content.splitlines() if "FSPEED_NATIVE_PAD" in x and "scene=res://scenes/MainMenu.tscn" in x]
    missing=[]
    for action in expected:
        if not any(re.search(r"(?:actions=|,)"+re.escape(action)+r":1(?:,|$)",x) for x in lines):
            missing.append(action)
    assert not missing, label+": missing actual Android InputMap actions "+str(missing)
    # A press and release reached the actual Godot engine for held race actions.
    held={"throttle","brake","nitro","handbrake","steer_left","steer_right"}
    for action in held.intersection(expected):
        assert any(re.search(r"(?:actions=|,)"+re.escape(action)+r":0(?:,|$)",x) for x in lines), label+": missing release "+action
    print("PASS",label,expected,flush=True)
adb("root",check=False)
adb("wait-for-device")
assert "uid=0" in adb("shell","id").stdout.decode()
adb("install","-r","-g","qa/F-SPEED-QA.apk",timeout=180)
adb("install","-r","qa/fspeed-pad-fixture.apk",timeout=90)
base=f"/data/user/0/{PKG}"
uidgid=adb("shell","stat","-c","%u:%g",base).stdout.decode().strip()
assert re.fullmatch(r"\d+:\d+",uidgid),"unknown app-data owner"
adb("shell","mkdir","-p",base+"/files")
adb("shell","touch",base+"/files/fspeed_native_input_audit.enabled")
adb("shell","chown",uidgid,base+"/files",base+"/files/fspeed_native_input_audit.enabled")
adb("shell","chmod","700",base+"/files")
adb("shell","chmod","600",base+"/files/fspeed_native_input_audit.enabled")
adb("shell","restorecon",base+"/files",base+"/files/fspeed_native_input_audit.enabled",check=False)
adb("shell","wm","size","360x800")
adb("shell","wm","density","160")
adb("shell","settings","put","secure","immersive_mode_confirmations","confirmed",check=False)
adb("shell","settings","put","system","accelerometer_rotation","0")
adb("shell","settings","put","system","user_rotation","0")
adb("push","qa/fspeed-virtual-pad","/data/local/tmp/fspeed-virtual-pad")
adb("shell","chmod","755","/data/local/tmp/fspeed-virtual-pad")
err=open(EV/"virtual-pad-stderr.txt","w")
mode=os.environ.get("FSPEED_FIXTURE_MODE","hat")
pad=subprocess.Popen(["adb","shell","-T","/data/local/tmp/fspeed-virtual-pad",mode],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=err,text=True,bufsize=1)
try:
    hello=pad.stdout.readline().strip()
    assert hello.startswith("READY FSPEED QA USB Controller"),"uinput failed: "+hello
    time.sleep(4)
    devices=adb("shell","dumpsys","input").stdout.decode("utf-8","replace")
    (EV/"android-input-devices.txt").write_text(devices)
    assert "FSPEED QA USB Controller" in devices,"no registered virtual controller"
    print("PASS real Android InputReader registered virtual HID")
    def command(line,delay=.8):
        pad.stdin.write(line+"\n");pad.stdin.flush()
        assert pad.stdout.readline().strip()=="OK","failed uinput "+line
        time.sleep(delay)
    def tap(code,delay=1.0): command("tap "+str(code),delay)
    def axis(code,value,delay=.6): command(f"axis {code} {value}",delay)
    adb("logcat","-c")
    adb("shell","am","start","-W","-a","android.intent.action.MAIN","-c","android.intent.category.LAUNCHER","-p",PKG,timeout=120)
    home=wait_image("home",home_focus,timeout=120)
    assert home is not None,"actual static home focus not visible"
    time.sleep(5)
    # Home artwork is a baked raster; OCR on it is not a valid gate.
    # The focused Play red region is known from screenshots on both resolutions.
    tap(304)
    modes=wait_image("physical-a-modes",lambda im:delta(im,home)>15,timeout=40)
    assert modes is not None,"physical A did not change actual Home to game modes"
    tap(305)
    returned=wait_image("physical-b-home",lambda im:delta(im,home)<8 and home_focus(im),timeout=40)
    assert returned is not None,"physical B did not restore exact static Home"
    # Race scene is separately exercised by the real headless Godot engine.
    # Probe native InputMap actions here instead of waiting for 3D SwiftShader load.
    for code in [311,310,307,312,313,308,314,315]: tap(code,1.2)
    if mode in ("hat","standard"):
        for code,value in [(16,-1),(16,1),(17,-1),(17,1)]:
            axis(code,value,1.8);axis(code,0,1.8)
        # Stock analog trigger MotionEvent paths must also still reach Godot.
        for axis_code in ([2,5] if mode=='hat' else [10,9]):
            axis(axis_code,255,1.2);axis(axis_code,0,1.2)
    else:
        # Real key-only D-pad on a device with no Android HAT/trigger ranges.
        for code in [103,108,105,106]:
            tap(code,1.2)
    # Confirm actual physical steering-stick motion remains on the stock path.
    for axis_code in [0,3]:
        axis(axis_code,-32768,1.0);axis(axis_code,0,1.0)
        axis(axis_code,32767,1.0);axis(axis_code,0,1.0)
    time.sleep(12)
    physical=logs("native-physical-pad.log")
    expected=["throttle","brake","nitro","handbrake","ui_accept","ui_cancel"] if mode=="hat" else ["throttle","brake","nitro","handbrake","reset_car","pause","camera","steer_left","steer_right","shift_up","shift_down","ui_accept","ui_cancel"]
    check_actions(physical,"physical HID "+mode+" controls",expected)
    if mode in ("hat","standard"):
        for axis_index,action in [(4,"handbrake"),(5,"nitro")]:
            assert any(re.search(r"FSPEED_NATIVE_AXIS .*axis="+str(axis_index)+r" value=0\.[5-9]|FSPEED_NATIVE_AXIS .*axis="+str(axis_index)+r" value=1\.",l) and action+"=1" in l for l in physical.splitlines()), "missing analog trigger press "+action
            assert any("FSPEED_NATIVE_AXIS" in l and "axis="+str(axis_index)+" " in l and "value=0.000000" in l and action+"=0" in l for l in physical.splitlines()),"missing analog trigger release "+action
    for axis_index in [0,2]:
        values=[float(m.group(1)) for m in re.finditer(r"FSPEED_NATIVE_STICK device=0 axis="+str(axis_index)+r" value=([-\d.]+)",physical)]
        assert values and min(values)<-.8 and max(values)>.8 and any(abs(v)<.01 for v in values), "stock stick axis not preserved "+str(axis_index)
    # R1/L1 use exact native canonical digital events in every profile.
    for button,action in [(10,'throttle'),(9,'brake')]:
        for state in [0,1]:
            assert any('button='+str(button)+' down='+str(state) in l and action+':'+str(state) in l for l in physical.splitlines()), 'missing real shoulder '+action+'/'+str(state)
    if mode == 'digital':
        for button,action in [(15,'handbrake'),(16,'nitro')]:
            for state in [0,1]:
                assert any('button='+str(button)+' down='+str(state) in l and action+':'+str(state) in l for l in physical.splitlines()), 'missing physical digital trigger '+action+'/'+str(state)
    if mode in ("hat","standard"):
        for axis_index in [4,5]:
            routes=[line for line in physical.splitlines() if "canonicalAxisDevice=0 axis="+str(axis_index)+" " in line]
            assert any("normalized=1.0" in l for l in routes) and any("normalized=0.0" in l for l in routes),"raw range normalization not proved "+str(axis_index)
        # Confirm a newly held state, unplug immediately without clearing logcat,
        # and verify both actions are neutral by actual Android device removal.
        base_log=logs("native-before-hold.log")
        for code in ([2,5] if mode=="hat" else [10,9]):
            axis(code,255,.3)
        end=time.monotonic()+20
        while True:
            held=logs("native-held-before-disconnect.log")
            new=held.splitlines()[len(base_log.splitlines()):]
            if all(any("FSPEED_NATIVE_AXIS" in l and "axis="+str(i)+" " in l and "value=1.000000" in l and a+"=1" in l for l in new) for i,a in [(4,"handbrake"),(5,"nitro")]): break
            assert time.monotonic()<end, "held analog action not confirmed"
            time.sleep(.5)
        pad.stdin.write("quit\n");pad.stdin.flush();pad.wait(timeout=8)
        end=time.monotonic()+30
        while True:
            devices=adb("shell","dumpsys","input").stdout.decode("utf-8","replace")
            disconnected=logs("native-disconnect.log")
            new=disconnected.splitlines()[len(base_log.splitlines()):]
            def release_after(axis_index,action):
                seq=[l for l in new if "FSPEED_NATIVE_AXIS" in l and "axis="+str(axis_index)+" " in l]
                down=[j for j,l in enumerate(seq) if "value=1.000000" in l and action+"=1" in l]
                return bool(down and any("value=0.000000" in l and action+"=0" in l for l in seq[down[-1]+1:]))
            removed=not re.search(r"Device \d+: FSPEED QA USB Controller",devices)
            if removed and all(release_after(i,a) for i,a in [(4,"handbrake"),(5,"nitro")]): break
            assert time.monotonic()<end, "held analog action did not release by actual Android device removal"
            time.sleep(1)
        (EV/"android-input-after-removal.txt").write_text(devices)
    else:
        base_log=logs("native-before-hold.log")
        command("key 311 1",.3)
        end=time.monotonic()+20
        while True:
            held=logs("native-held-before-disconnect.log")
            new=held.splitlines()[len(base_log.splitlines()):]
            if any("button=10 down=1" in l and "throttle:1" in l for l in new): break
            assert time.monotonic()<end, "held digital R1 gas not confirmed"
            time.sleep(.5)
        pad.stdin.write("quit\n");pad.stdin.flush();pad.wait(timeout=8)
        end=time.monotonic()+30
        while True:
            devices=adb("shell","dumpsys","input").stdout.decode("utf-8","replace")
            disconnected=logs("native-disconnect.log")
            new=disconnected.splitlines()[len(base_log.splitlines()):]
            seq=[l for l in new if "button=10 down=" in l]
            presses=[j for j,l in enumerate(seq) if "button=10 down=1" in l and "throttle:1" in l]
            release=bool(presses and any("button=10 down=0" in l and "throttle:0" in l for l in seq[presses[-1]+1:]))
            removed=not re.search(r"Device \d+: FSPEED QA USB Controller",devices)
            if removed and release: break
            assert time.monotonic()<end, "held digital R1 gas did not release by actual Android device removal"
            time.sleep(1)
        (EV/"android-input-after-removal.txt").write_text(devices)
    print("FSPEED ANDROID PHYSICAL "+mode+" BUTTONS, STICKS, TRIGGERS AND DISCONNECT PASS",flush=True)
finally:
    try: logs("native-final-log.txt")
    except Exception: pass
    try: image_capture("native-final-screen")
    except Exception: pass
    try:
        pad.stdin.write("quit\n");pad.stdin.flush();pad.wait(timeout=6)
    except Exception: pad.terminate()
    err.close()
