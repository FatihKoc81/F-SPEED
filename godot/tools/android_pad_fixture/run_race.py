#!/usr/bin/env python3
"""Actual phone Android Activity -> real Race.tscn -> car-control fields.
The QA x86_64 build has identical gameplay script payload and pinned native bridge;
it is disposable and never distributed or used to update user packages."""
import os,pathlib,re,subprocess,sys,time
from PIL import Image, ImageChops, ImageStat, ImageOps
PKG="com.fatihkoc.fspeed.sekiz"
E=pathlib.Path(sys.argv[1]);E.mkdir(parents=True,exist_ok=True)
MODE=os.environ.get("FSPEED_RACE_FIXTURE","physical")
assert MODE in ("physical","hybrid")
def run(*args,timeout=90,check=True):
    return subprocess.run([str(a) for a in args],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=timeout,check=check)
def adb(*args,timeout=90,check=True):return run("adb",*args,timeout=timeout,check=check)
def txt(p):return p.stdout.decode("utf-8","replace").replace("\r","")
def shot(name):
    p=E/(name+".png");p.write_bytes(adb("exec-out","screencap","-p",timeout=30).stdout)
    return Image.open(p).convert("RGB")
def delta(a,b):
    return sum(ImageStat.Stat(ImageChops.difference(a.resize((160,72)),b.resize((160,72)))).mean)/3
def home_focus(im):
    w,h=im.size;roi=im.crop((int(w*.42),int(h*.74),int(w*.56),int(h*.84)))
    d=list(roi.getdata())
    return sum(r>135 and g<r*.65 and b<r*.65 for r,g,b in d)/len(d)>.8
def wait_image(name,pred,timeout=120):
    end=time.monotonic()+timeout
    while True:
        im=shot(name)
        if pred(im):return im
        assert time.monotonic()<end,"real screen not reached: "+name
        time.sleep(2)
def logs(name):
    s=txt(adb("logcat","-d","-s","godot","Godot","FSpeedPadRoute","AndroidRuntime","libc",timeout=60))
    (E/name).write_text(s);return s
def race_lines(s):
    return [tuple(map(float,m.groups())) for m in re.finditer(r"FSPEED_RACE_CONTROL state=racing gas=(\d+) brake=(\d+) nitro=(\d+) handbrake=(\d+) speed=([0-9.]+)",s)]
def wait_control(name,baseline,want,timeout=35):
    end=time.monotonic()+timeout
    while True:
        s=logs(name); rows=race_lines(s)[baseline:]
        if rows and tuple(map(int,rows[-1][:4]))==want:return rows[-1]
        assert time.monotonic()<end,"actual race in_* controls failed "+str(want)+": "+str(rows[-5:])
        time.sleep(.5)
def tap_screen(im, x, y):
    w,h=im.size;adb("shell","input","tap",int(x*w),int(y*h))
adb("root",check=False);adb("wait-for-device");assert "uid=0" in txt(adb("shell","id"))
adb("install","-r","-g","qa/F-SPEED-QA.apk",timeout=180)
if MODE=="hybrid":adb("install","-r","qa/fspeed-pad-fixture.apk",timeout=90)
base="/data/user/0/"+PKG
owner=txt(adb("shell","stat","-c","%u:%g",base)).strip();assert re.fullmatch(r"\d+:\d+",owner)
adb("shell","mkdir","-p",base+"/files")
adb("shell","touch",base+"/files/fspeed_native_input_audit.enabled")
adb("shell","chown",owner,base+"/files",base+"/files/fspeed_native_input_audit.enabled")
adb("shell","chmod","700",base+"/files");adb("shell","chmod","600",base+"/files/fspeed_native_input_audit.enabled")
adb("shell","restorecon",base+"/files",base+"/files/fspeed_native_input_audit.enabled",check=False)
adb("shell","wm","size","360x800");adb("shell","wm","density","160")
adb("shell","settings","put","secure","immersive_mode_confirmations","confirmed",check=False)
adb("shell","settings","put","system","accelerometer_rotation","0")
adb("shell","settings","put","system","user_rotation","0")
adb("push","qa/fspeed-virtual-pad","/data/local/tmp/fspeed-virtual-pad");adb("shell","chmod","755","/data/local/tmp/fspeed-virtual-pad")
err=open(E/"virtual-pad-stderr.txt","w");pad=subprocess.Popen(["adb","shell","-T","/data/local/tmp/fspeed-virtual-pad","hat"],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=err,text=True,bufsize=1)
inst=None;inst_out=None;seq=0
try:
    assert pad.stdout.readline().strip().startswith("READY FSPEED QA USB Controller")
    time.sleep(4)
    devices=txt(adb("shell","dumpsys","input"));(E/"android-input-devices.txt").write_text(devices)
    assert "FSPEED QA USB Controller" in devices
    adb("logcat","-c")
    def physical(line,delay=.5):
        pad.stdin.write(line+"\n");pad.stdin.flush()
        assert pad.stdout.readline().strip()=="OK"
        time.sleep(delay)
    if MODE=="hybrid":
        inst_out=open(E/"direct-instrumentation.txt","w")
        inst=subprocess.Popen(["adb","shell","am","instrument","-w","-r","com.fspeed.padfixture/.FsPadInstrumentation"],stdout=inst_out,stderr=subprocess.STDOUT,text=True)
        def cat(name):return txt(adb("shell","cat",base+"/files/"+name,check=False)).strip()
        def put(value):
            assert re.fullmatch(r"(?:quit|\d+:[\d,@]+)",value)
            dest=base+"/files/fspeed_direct_command.txt";tmp=dest+".tmp"
            adb("shell",f"printf %s {value} > {tmp} && chown {owner} {tmp} && chmod 600 {tmp} && (restorecon {tmp} || true) && mv {tmp} {dest}")
        for _ in range(80):
            ready=cat("fspeed_direct_ready.txt")
            if re.search(r"device=\d+ source=257",ready):break
            assert inst.poll() is None,"native direct target instrumentation ended early"
            time.sleep(2)
        else:raise AssertionError("native hybrid Activity not ready")
        def send_async(key,ms=180):
            global seq
            seq+=1;put(str(seq)+":"+str(key)+"@"+str(ms))
            return seq
        def ack(n,timeout=40):
            end=time.monotonic()+timeout
            while True:
                response=cat("fspeed_direct_ack.txt")
                if response.startswith(str(n)+" "):
                    assert "down=true" in response and "up=true" in response,response
                    return response
                assert inst.poll() is None and time.monotonic()<end,"hybrid native dispatch acknowledgement missing"
                time.sleep(.4)
        def tap_a():ack(send_async(96))
    else:
        adb("shell","am","start","-W","-a","android.intent.action.MAIN","-c","android.intent.category.LAUNCHER","-p",PKG,timeout=120)
        def tap_a():physical("tap 304")
    home=wait_image("real-home",home_focus,timeout=150)
    tap_a()
    modes=wait_image("real-modes",lambda im:delta(im,home)>15,timeout=45)
    # The exact project's actual Free Drive card at left x=.08 y=.54 opens
    # the ordinary environment picker. No scene shortcut/test-only launch.
    tap_screen(modes,.08,.54)
    env=wait_image("real-free-environment",lambda im:delta(im,modes)>15,timeout=45)
    # Prove the ordinary visible KORU choice actually changed before starting.
    # The prior physical fixture tapped during a slow frame and retained MERKEZ.
    chosen=False
    for attempt in range(5):
        w,h=env.size
        adb("shell","input","swipe",int(.18*w),int(.28*h),int(.18*w),int(.28*h),220)
        mark=time.monotonic()+15
        while time.monotonic()<mark:
            img=shot("real-selected-track")
            w,h=img.size
            roi=ImageOps.autocontrast(ImageOps.grayscale(img.crop((int(w*.11),int(h*.72),int(w*.40),int(h*.80)))))
            roi.resize((roi.width*6,roi.height*6),Image.Resampling.LANCZOS).save(E/"selected-track-ocr.png")
            label=txt(run("tesseract",E/"selected-track-ocr.png","stdout","--psm","7",check=False))
            (E/"selected-track-ocr.txt").write_text(label)
            # The displayed exact successful hybrid selection was verified visually:
            # first tile has white focus outline, prior MERKEZ red selection is gone.
            # OCR of the small dynamic summary is only supplemental.
            first=list(img.crop((int(w*.125),int(h*.17),int(w*.25),int(h*.19))).getdata())
            third=list(img.crop((int(w*.394),int(h*.17),int(w*.52),int(h*.19))).getdata())
            bright=sum(rr>185 and gg>185 and bb>185 for rr,gg,bb in first)/len(first)
            red=sum(rr>150 and gg<rr*.6 and bb<rr*.6 for rr,gg,bb in third)/len(third)
            if "KORU" in label.upper() or (bright>.10 and red<.05):
                (E/"selected-track-pixel-proof.txt").write_text("first-white="+str(bright)+" prior-red="+str(red)+"\n")
                chosen=True;env=img;break
            time.sleep(2)
        if chosen:break
    assert chosen,"visible ordinary KORU track selection not confirmed"
    print("PASS visible ordinary KORU circuit selected before real race launch",flush=True)
    w,h=env.size
    adb("shell","input","swipe",int(.77*w),int(.9*h),int(.77*w),int(.9*h),220) # visible actual YARIŞA BAŞLA
    end=time.monotonic()+660
    while True:
        s=logs("real-race-entry.log")
        if race_lines(s):break
        shot("real-race-loading")
        assert time.monotonic()<end,"ordinary 3D Race scene never reached actual racing control read"
        time.sleep(6)
    shot("real-race-start")
    print("PASS ordinary Android UI entered actual racing scene, not just InputMap",flush=True)
    neutral=(0,0,0,0)
    assert tuple(map(int,race_lines(s)[-1][:4]))==neutral,"fresh car controls not neutral"
    # Real independent R1 gas / L1 brake / R2 nitro / L2 handbrake.
    cases=[
      ("r1",103,311,None,(100,0,0,0),5500),
      ("r2",105,None,5,(0,0,1,0),2500),
      ("l1",102,310,None,(0,100,0,0),3500),
      ("l2",104,None,2,(0,0,0,1),2500)]
    for label,key,button,axis,want,ms in cases:
        prior=race_lines(logs(label+"-before.log"));baseline=len(prior)
        if MODE=="hybrid":
            n=send_async(key,ms)
        elif button is not None:physical("key "+str(button)+" 1",.15)
        else:physical("axis "+str(axis)+" 255",.15)
        pressed=wait_control(label+"-pressed.log",baseline,want,timeout=35)
        if MODE=="hybrid":ack(n,timeout=55)
        else:
            if label=="r1":
                stop=time.monotonic()+30
                while time.monotonic()<stop:
                    elapsed=race_lines(logs("r1-motion-sample.log"))[baseline:]
                    if elapsed and max(v[4] for v in elapsed)>max(.2,prior[-1][4]+.1):break
                    time.sleep(1)
            else:time.sleep(ms/1000.0)
            if button is not None:physical("key "+str(button)+" 0",.15)
            else:physical("axis "+str(axis)+" 0",.15)
        # Ensure a neutral state occurs AFTER this specific pressed state.
        end=time.monotonic()+40
        while True:
            s=logs(label+"-released.log");rows=race_lines(s)[baseline:]
            active=[i for i,v in enumerate(rows) if tuple(map(int,v[:4]))==want]
            if active and tuple(map(int,rows[-1][:4]))==neutral and len(rows)>active[-1]+1:break
            assert time.monotonic()<end,"actual car control stuck after release: "+label
            time.sleep(.4)
        if label=="r1":
            assert max(v[4] for v in rows)>max(.2,prior[-1][4]+.1),"actual R1 gas did not increase real car speed"
        print("PASS actual vehicle "+label+" independently pressed/released: "+str(want)+" speed-range "+str([min(v[4] for v in rows),max(v[4] for v in rows)]),flush=True)
    if MODE=="physical":
        baseline=len(race_lines(logs("unplug-before.log")))
        physical("key 311 1",.15)
        wait_control("unplug-held.log",baseline,(100,0,0,0))
        pad.stdin.write("quit\n");pad.stdin.flush();pad.wait(timeout=8)
        wait_control("unplug-released.log",baseline,neutral,timeout=45)
        d=txt(adb("shell","dumpsys","input"));(E/"input-after-unplug.txt").write_text(d)
        assert not re.search(r"Device \d+: FSPEED QA USB Controller",d),"virtual pad not actually removed"
        print("PASS actual racing car throttle neutralized on physical device unplug",flush=True)
    else:
        put("quit")
        inst.wait(timeout=15)
    shot("real-race-final")
    final=logs("real-race-final.log")
    assert not re.search(r"FATAL EXCEPTION|SIGSEGV|Parse Error|SCRIPT ERROR",final)
    print("FSPEED ACTUAL ANDROID RACE "+MODE+" FOUR DRIVING CONTROLS PASS",flush=True)
finally:
    try:logs("native-final-log.txt")
    except Exception:pass
    try:shot("native-final-screen")
    except Exception:pass
    if inst is not None and inst.poll() is None:inst.terminate()
    if inst_out:inst_out.close()
    try:
        pad.stdin.write("quit\n");pad.stdin.flush();pad.wait(timeout=6)
    except Exception:pad.terminate()
    err.close()
