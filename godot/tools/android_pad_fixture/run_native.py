#!/usr/bin/env python3
"""Disposable Android emulator only. Real HID buttons + hybrid-source Android input."""
import pathlib,re,subprocess,sys,time,unicodedata,os
from PIL import Image, ImageOps
PKG="com.fatihkoc.fspeed.gamepadtest"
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
    lines=[x for x in content.splitlines() if "FSPEED_NATIVE_PAD" in x and "scene=res://scenes/Race.tscn" in x]
    missing=[]
    for action in expected:
        if not any(re.search(r"(?:actions=|,)"+re.escape(action)+r":1(?:,|$)",x) for x in lines):
            missing.append(action)
    assert not missing, label+": missing actual race InputMap actions "+str(missing)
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
adb("shell","wm","size","720x1600")
adb("shell","wm","density","240")
adb("shell","settings","put","secure","immersive_mode_confirmations","confirmed",check=False)
adb("shell","settings","put","system","accelerometer_rotation","0")
adb("shell","settings","put","system","user_rotation","0")
adb("push","qa/fspeed-virtual-pad","/data/local/tmp/fspeed-virtual-pad")
adb("shell","chmod","755","/data/local/tmp/fspeed-virtual-pad")
err=open(EV/"virtual-pad-stderr.txt","w")
pad=subprocess.Popen(["adb","shell","-T","/data/local/tmp/fspeed-virtual-pad"],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=err,text=True,bufsize=1)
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
    tap(304)
    again=wait_image("physical-a-modes2",lambda im:delta(im,home)>15,timeout=40)
    assert again is not None,"physical A failed on repeat"
    # Mode selection starts focused on Kariyer; real physical D-pad down goes to Hızlı Yarış.
    axis(17,1); axis(17,0)
    image_capture("physical-dpad-mode")
    tap(304,2)
    # Actual focused selection must launch the race, as proven by the gameplay scene trace.
    time.sleep(15)
    for attempt in range(8):
        tap(307,2)  # X / nitro, safe while loading; provides action trace only in actual race
        content=logs("native-race-entry.log")
        if re.search(r"FSPEED_NATIVE_PAD scene=res://scenes/Race.tscn.*actions=.*nitro:1",content):
            break
        time.sleep(6)
    else:
        image_capture("race-entry-failed")
        raise AssertionError("physical A/D-pad did not enter actual race scene or private QA trace missing")
    print("PASS real Android physical A/B, D-pad selection, and race scene transition",flush=True)
    race=image_capture("physical-race")
    tap(315,2)
    paused=image_capture("native-pad-pause")
    assert pause_text("native-pad-pause",paused) or delta(paused,race)>8,"physical Start did not visibly change the actual race screen"
    time.sleep(2)
    still=image_capture("native-pad-pause-still")
    assert pause_text("native-pad-pause-still",still) or delta(paused,still)<3,"physical Start did not visibly freeze the race"
    tap(305,2)
    resumed=image_capture("physical-b-resume")
    assert delta(resumed,paused)>5,"physical B did not visibly close the pause panel"
    print("PASS physical Start/B pause and resume screen change",flush=True)
    for code in [311,310,307,305,312,313,308,314,304]: tap(code)
    for code,value in [(16,-1),(16,1),(17,-1),(17,1)]:
        axis(code,value);axis(code,0)
    time.sleep(2)
    image_capture("physical-controls-race")
    physical=logs("native-physical-pad.log")
    expected=["throttle","brake","nitro","handbrake","reset_car","camera","steer_left","steer_right","shift_up","shift_down"]
    check_actions(physical,"physical HID race controls",expected)
    adb("logcat","-c")
    result=adb("shell","am","instrument","-w","-r","-e","source","keyboard","-e","keys","96,97,99,100,102,103,104,105,106,107,109,19,20,21,22,108,97","com.fspeed.padfixture/.FsPadInstrumentation",timeout=120,check=False)
    (EV/"hybrid-injection.txt").write_bytes(result.stdout)
    print(result.stdout.decode("utf-8","replace"),flush=True)
    time.sleep(3)
    mixed=logs("native-hybrid-pad.log")
    image_capture("hybrid-controls")
    routes=[tuple(map(int,m.groups())) for m in re.finditer(r"FSpeedPadRoute.*?device=(\d+) key=(\d+) canonical=(\d+) originalSource=(\d+) normalizedSource=(\d+) action=(\d+)",mixed)]
    for key in [96,97,99,100,102,103,104,105,106,107,108,109,19,20,21,22]:
        for action in [0,1]:
            assert any(k==key and src==257 and norm==1025 and a==action for _,k,_,src,norm,a in routes),f"missing Android hybrid source route {key}/{action}"
    assert len({d for d,_,_,src,_,_ in routes if src==257})==1,"hybrid route changed native device ID"
    check_actions(mixed,"keyboard-stamped Android gamepad mapped race actions",expected)
    print("FSPEED ANDROID NATIVE BUTTONS PASS",flush=True)
finally:
    try: logs("native-final-log.txt")
    except Exception: pass
    try: image_capture("native-final-screen")
    except Exception: pass
    try:
        pad.stdin.write("quit\n");pad.stdin.flush();pad.wait(timeout=6)
    except Exception: pad.terminate()
    err.close()
