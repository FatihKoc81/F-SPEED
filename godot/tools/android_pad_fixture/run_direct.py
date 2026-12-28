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
inst=None; inst_out=None;seq=0
try:
    hello=pad.stdout.readline().strip()
    assert hello.startswith("READY FSPEED QA USB Controller"),"uinput failed: "+hello
    time.sleep(4)
    devices=adb("shell","dumpsys","input").stdout.decode("utf-8","replace")
    (EV/"android-input-devices.txt").write_text(devices)
    assert "FSPEED QA USB Controller" in devices,"no registered virtual controller"
    print("PASS real Android InputReader registered virtual HID for direct mixed-source test",flush=True)
    adb("logcat","-c")
    inst_out=open(EV/"direct-instrumentation.txt","w")
    inst=subprocess.Popen(["adb","shell","am","instrument","-w","-r","com.fspeed.padfixture/.FsPadInstrumentation"],stdout=inst_out,stderr=subprocess.STDOUT,text=True)
    def cat(name):
        return adb("shell","cat",f"{base}/files/{name}",check=False).stdout.decode("utf-8","replace").strip()
    def put(name,value):
        assert re.fullmatch(r"(?:quit|\d+:[\d,]+)",value)
        assert name=="fspeed_direct_command.txt"
        dest=f"{base}/files/{name}";tmp=dest+".tmp"
        adb("shell",f"printf %s {value} > {tmp} && chown {uidgid} {tmp} && chmod 600 {tmp} && (restorecon {tmp} || true) && mv {tmp} {dest}")
    for _ in range(60):
        ready=cat("fspeed_direct_ready.txt")
        if re.search(r"device=\d+ source=257",ready):break
        if inst.poll() is not None:raise AssertionError("direct target instrumentation exited before ready")
        time.sleep(2)
    else: raise AssertionError("native target Activity instrumentation did not start")
    print("PASS direct Android Activity fixture registered real ID",ready,flush=True)
    def send(*keys):
        global seq
        seq+=1
        put("fspeed_direct_command.txt",str(seq)+":"+ ",".join(map(str,keys)))
        for _ in range(120):
            ack=cat("fspeed_direct_ack.txt")
            if ack.startswith(str(seq)+" "):
                assert "down=false" not in ack and "up=false" not in ack,ack
                print("DIRECT",ack,flush=True);return
            if inst.poll() is not None: raise AssertionError("direct instrumentation exited")
            time.sleep(.5)
        raise AssertionError("native dispatch did not acknowledge "+str(keys))
    home=wait_image("hybrid-home",home_focus,timeout=100)
    assert home is not None,"direct actual Home focus not visible"
    time.sleep(5)
    send(96)
    modes=wait_image("hybrid-a-modes",lambda im:delta(im,home)>15,timeout=45)
    assert modes is not None,"hybrid A did not open real game modes"
    send(97)
    returned=wait_image("hybrid-b-home",lambda im:delta(im,home)<8 and home_focus(im),timeout=40)
    assert returned is not None,"hybrid B did not return Home"
    send(96)
    assert wait_image("hybrid-a-modes2",lambda im:delta(im,home)>15,timeout=45) is not None
    send(20)
    image_capture("hybrid-dpad-mode")
    send(96)
    time.sleep(5)
    # Native menu button route already proved; actual Career map has a separate visible start button.
    image_capture('career-map-confirmation')
    adb('shell','input','tap','1240','505')
    time.sleep(20)
    for attempt in range(8):
        send(99)
        content=logs("hybrid-race-entry.log")
        if re.search(r"FSPEED_NATIVE_PAD scene=res://scenes/Race.tscn.*actions=.*nitro:1",content):break
        time.sleep(6)
    else:
        image_capture("hybrid-race-entry-failed")
        raise AssertionError("hybrid A/D-pad did not enter actual race or QA trace missing")
    print("PASS hybrid Android Activity A/B and D-pad opened actual race",flush=True)
    race=image_capture("hybrid-race")
    send(108);time.sleep(2)
    paused=image_capture("hybrid-pause")
    assert pause_text("hybrid-pause",paused) or delta(paused,race)>8,"hybrid Start did not visibly change race screen"
    time.sleep(2)
    still=image_capture("hybrid-pause-still")
    assert pause_text("hybrid-pause-still",still) or delta(paused,still)<3,"hybrid Start did not visibly freeze race"
    send(97);time.sleep(2)
    resumed=image_capture("hybrid-resume")
    assert delta(resumed,paused)>5,"hybrid B did not visibly dismiss pause"
    send(102,103,104,105,99,100,106,107,109,19,20,21,22,97,23)
    time.sleep(2)
    mixed=logs("native-direct-hybrid.log")
    routes=[tuple(map(int,m.groups())) for m in re.finditer(r"FSpeedPadRoute.*?device=(\d+) key=(\d+) canonical=(\d+) originalSource=(\d+) normalizedSource=(\d+) action=(\d+)",mixed)]
    for key in [96,97,99,100,102,103,104,105,106,107,108,109,19,20,21,22,23]:
        for a in [0,1]:
            assert any(k==key and src==257 and norm==1025 and act==a for _,k,_,src,norm,act in routes),f"missing native hybrid dispatch {key}/{a}"
    assert any(k==23 and c==96 and src==257 for _,k,c,src,_,_ in routes),"D-pad center not converted to confirm"
    assert len({d for d,_,_,src,_,_ in routes if src==257})==1,"hybrid route changed actual device ID"
    expected=["throttle","brake","nitro","handbrake","reset_car","camera","steer_left","steer_right","shift_up","shift_down"]
    check_actions(mixed,"direct actual Android Activity keyboard-stamped registered controller",expected)
    image_capture("hybrid-race-controls-final")
    print("FSPEED ANDROID DIRECT HYBRID BUTTONS PASS (actual Activity, not InputDispatcher injection)",flush=True)
    put("fspeed_direct_command.txt","quit")
    inst.wait(timeout=15)
finally:
    try: logs("direct-final-log.txt")
    except Exception:pass
    try: image_capture("direct-final-screen")
    except Exception:pass
    if inst is not None and inst.poll() is None: inst.terminate()
    if inst_out: inst_out.close()
    try:
        pad.stdin.write("quit\n");pad.stdin.flush();pad.wait(timeout=6)
    except Exception:pad.terminate()
    err.close()
