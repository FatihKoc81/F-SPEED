#!/usr/bin/env python3
"""Disposable Android emulator only. Real HID buttons + hybrid-source Android input."""
import pathlib,re,subprocess,sys,time,unicodedata,os
from PIL import Image, ImageOps
PKG="com.fatihkoc.fspeed.gamepadtest"
EV=pathlib.Path(sys.argv[1]); EV.mkdir(parents=True,exist_ok=True)
def run(*args,timeout=90,check=True):
    return subprocess.run(args,check=check,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=timeout)
def adb(*args,timeout=90,check=True): return run("adb",*args,timeout=timeout,check=check)
def capture(name):
    p=EV/(name+".png"); p.write_bytes(adb("exec-out","screencap","-p",timeout=30).stdout)
    im=Image.open(p).convert("RGB")
    w,h=im.size
    full=EV/(name+"-upscaled.png")
    factor=max(1, int(1600/w)+1) if w<1600 else 1
    im.resize((w*factor,h*factor),Image.Resampling.LANCZOS).save(full)
    bottom=EV/(name+"-homecrop.png")
    roi=ImageOps.grayscale(im.crop((int(w*.10),int(h*.69),int(w*.91),int(h*.90))))
    roi.resize((roi.width*3,roi.height*3),Image.Resampling.LANCZOS).save(bottom)
    raw=run("tesseract",str(full),"stdout","--psm","11",timeout=45).stdout.decode("utf-8","replace")
    raw+="\n"+run("tesseract",str(bottom),"stdout","--psm","6",timeout=45).stdout.decode("utf-8","replace")
    n="".join(c for c in unicodedata.normalize("NFD",raw.upper()) if unicodedata.category(c)!="Mn")
    (EV/(name+"-ocr.txt")).write_text(n); return n
def wait_screen(name,wanted,timeout=60,exclude=None):
    end=time.monotonic()+timeout
    while True:
        s=capture(name)
        if re.search(wanted,s) and (not exclude or not re.search(exclude,s)): return True
        if time.monotonic()>end: return False
        time.sleep(3)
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
    assert wait_screen("home",r"GARA[J5S]|KARIYER|OYNA|AYARLAR|FSPEED|F.SPEED",timeout=120),"actual home failed"
    time.sleep(5)
    # Home opens actual mode list via physical A; B returns to home.
    menu=r"HIZLI\s+YARI|YARI.A\s+BA.LA|KOVALAMACA"
    tap(304)
    assert wait_screen("physical-a-modes",menu,timeout=60),"physical A failed to open game modes"
    tap(305)
    assert wait_screen("physical-b-home",r"GARA[J5S]|OYNA|KARIYER|AYARLAR",timeout=40,exclude=menu),"physical B failed to return home"
    tap(304)
    assert wait_screen("physical-a-modes2",menu,timeout=40),"physical A failed on repeat"
    # Mode selection starts focused on Kariyer. Physical hat-down goes to Hızlı Yarış.
    axis(17,1); axis(17,0); tap(304,2)
    # Actual game has intro/countdown; wait for live rendering and try Start pause.
    time.sleep(12)
    pause=r"DURAKLAT|FOTO.RAF\s+MODU|YEN.DEN\s+BA.LA"
    for attempt in range(8):
        tap(315,1.5)
        if wait_screen("native-pad-pause",pause,timeout=8): break
        time.sleep(6)
    else: raise AssertionError("physical Start did not open actual race Pause")
    print("PASS physical A/B/D-pad and Start changed actual user screens")
    tap(305,1.5)
    assert wait_screen("physical-b-resume",r"KM|TUR|POZ|NITRO|SURE",timeout=30,exclude=pause),"physical B failed to resume"
    # Physical race actions including both digital triggers and both shoulders.
    for code in [311,310,307,305,312,313,308,314,304]: tap(code)
    for code,value in [(16,-1),(16,1),(17,-1),(17,1)]:
        axis(code,value); axis(code,0)
    time.sleep(2)
    physical=logs("native-physical-pad.log")
    expected=["throttle","brake","nitro","handbrake","reset_car","camera","steer_left","steer_right","shift_up","shift_down"]
    check_actions(physical,"physical HID race controls",expected)
    # Hybrid controllers: actual Android KeyEvent with KEYBOARD source but registered pad device ID.
    # UiAutomation injects through Android input manager, not through a Godot mock.
    adb("logcat","-c")
    result=adb("shell","am","instrument","-w","-e","source","keyboard","-e","keys","96,97,99,100,102,103,104,105,106,107,109,19,20,21,22,108,97","com.fspeed.padfixture/.FsPadInstrumentation",timeout=120)
    (EV/"hybrid-injection.txt").write_bytes(result.stdout)
    print(result.stdout.decode("utf-8","replace"),flush=True)
    assert b"INSTRUMENTATION_CODE: -1" in result.stdout,"hybrid Android instrumentation failed"
    time.sleep(3)
    mixed=logs("native-hybrid-pad.log")
    routes=[tuple(map(int,m.groups())) for m in re.finditer(r"FSpeedPadRoute.*?device=(\d+) key=(\d+) canonical=(\d+) originalSource=(\d+) normalizedSource=(\d+) action=(\d+)",mixed)]
    for key in [96,97,99,100,102,103,104,105,106,107,108,109,19,20,21,22]:
        for action in [0,1]:
            assert any(k==key and src==257 and norm==1025 and a==action for _,k,_,src,norm,a in routes),f"missing Android hybrid source route {key}/{action}"
    assert len({d for d,_,_,src,_,_ in routes if src==257})==1, "hybrid route changed native device ID"
    check_actions(mixed,"keyboard-stamped Android gamepad mapped race actions",expected)
    print("FSPEED ANDROID NATIVE BUTTONS PASS",flush=True)
finally:
    try:
        pad.stdin.write("quit\n");pad.stdin.flush();pad.wait(timeout=6)
    except Exception: pad.terminate()
    err.close()
