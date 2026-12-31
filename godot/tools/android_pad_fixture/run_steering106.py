#!/usr/bin/env python3
"""Exact signed original->candidate Android upgrade and native touch navigation, disposable CI."""
import pathlib,re,subprocess,sys,time,base64,io
from PIL import Image,ImageChops,ImageStat
P='com.fatihkoc.fspeed.sekiz.gamepadtest'
E=pathlib.Path(sys.argv[1]);E.mkdir(parents=True,exist_ok=True)
B='/data/user/0/'+P
def adb(*a,timeout=90):
    return subprocess.run(['adb',*map(str,a)],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=timeout,check=True).stdout
def t(*a,**kw):return adb(*a,**kw).decode('utf8','replace').replace('\r','').strip()
def shot(n):
    p=E/(n+'.png');p.write_bytes(adb('exec-out','screencap','-p',timeout=30));return Image.open(p).convert('RGB')
def d(a,b):
    return sum(ImageStat.Stat(ImageChops.difference(a.resize((160,72)),b.resize((160,72)))).mean)/3
def wait(n,pred,seconds=180):
    end=time.monotonic()+seconds
    while True:
        im=shot(n)
        if pred(im):return im
        # Real emulator run 52866189843 showed the separate Pixel Launcher ANR
        # overlaying a correctly launched old F-SPEED screen. Dismiss ONLY that
        # identified system-launcher dialog; never dismiss target-app ANR/crash.
        w,h=im.size
        if w>h:
            r,g,b=im.getpixel((int(w*.5),int(h*.4)))
            if min(r,g,b)>220 and max(r,g,b)-min(r,g,b)<35:
                try:
                    t('shell','uiautomator','dump','/data/local/tmp/fspeed-window.xml',timeout=20)
                    xml=t('shell','cat','/data/local/tmp/fspeed-window.xml')
                    if 'Pixel Launcher isn' in xml and 'responding' in xml and 'Close app' in xml:
                        t('shell','am','force-stop','com.google.android.apps.nexuslauncher')
                        print('Closed confirmed background Pixel Launcher ANR only',flush=True)
                except (subprocess.CalledProcessError,subprocess.TimeoutExpired):pass
        assert time.monotonic()<end,'screen not reached '+n
        time.sleep(2)
# Fixed reference obtained from actual original APK cold-start screenshot in CI 52864963070.
# Prior gamepad-focus solid-red detector was not valid without a physical controller.
_HOME_REF=Image.open(io.BytesIO(base64.b64decode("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"))).convert('RGB')
def home_focus(im):
    w,h=im.size
    if w<=h:return False
    crop=im.crop((int(w*230/1280),int(h*50/576),int(w*1020/1280),int(h*490/576))).resize((80,44))
    return sum(ImageStat.Stat(ImageChops.difference(crop,_HOME_REF)).mean)/3 < 12
def tap(im,x,y):
    w,h=im.size;t('shell','input','tap',int(x*w),int(y*h))
def package(v):
    info=t('shell','dumpsys','package',P)
    assert re.search(r'\bversionCode='+str(v)+r'\b',info)
    m=re.search(r'(?m)^package:'+re.escape(P)+r'\s+uid:(\d+)\b',t('shell','cmd','package','list','packages','-U',P))
    owner=t('shell','stat','-c','%u',B)
    assert m and owner==m.group(1)
    first=re.search(r'firstInstallTime=(.*)',info)
    return owner,first.group(1)
def start():
    t('shell','am','force-stop',P)
    t('shell','am','start','-W','-a','android.intent.action.MAIN','-c','android.intent.category.LAUNCHER','-p',P,timeout=120)
    # Pixel Launcher may be left in background once the actual app is foreground.
    t('shell','am','force-stop','com.google.android.apps.nexuslauncher')
def mode(v,seconds=30):
    end=time.monotonic()+seconds
    while True:
        try: s=t('shell','cat',B+'/files/fspeed.cfg')
        except subprocess.CalledProcessError: s=''
        if re.search(r'(?m)^control\s*=\s*'+str(v)+r'\s*$',s):return s
        assert time.monotonic()<end,'saved setting did not match '+str(v)
        time.sleep(.5)
def audit():
    s=t('logcat','-d','-s','godot','Godot','AndroidRuntime','libc',timeout=60)
    (E/'race-log.txt').write_text(s)
    return [tuple(map(float,m.groups())) for m in re.finditer(r'FSPEED_RACE_CONTROL state=racing gas=(\d+) brake=(\d+) nitro=(\d+) handbrake=(\d+) speed=([0-9.]+)',s)]
def control(want,baseline,secs=60):
    end=time.monotonic()+secs
    while True:
        rows=audit()[baseline:]
        if rows and tuple(map(int,rows[-1][:4]))==want:return rows
        assert time.monotonic()<end,'native control missing '+str(want)
        time.sleep(.5)
t('root');t('wait-for-device');assert 'uid=0' in t('shell','id')
t('shell','wm','size','576x1280');t('shell','wm','density','160')
t('shell','settings','put','secure','immersive_mode_confirmations','confirmed')
t('shell','settings','put','system','accelerometer_rotation','0')
assert 'Success' in t('install','-g','qa/original-881.apk',timeout=180)
old=package(102);start();home=wait('old-home',home_focus,240)
uid=t('shell','stat','-c','%u:%g',B);assert re.fullmatch(r'\d+:\d+',uid)
t('shell','mkdir','-p',B+'/files')
for n,content in [('steering-preserve.txt','upgrade-keeps-private-data'),('fspeed_native_input_audit.enabled','1')]:
    f=B+'/files/'+n;t('shell',f'printf %s {content} > {f}');t('shell','chown',uid,f);t('shell','chmod','600',f)
t('shell','am','force-stop',P)
assert 'Success' in t('install','-r','-g','qa/F-SPEED.apk',timeout=180)
assert package(106)==old
assert t('shell','cat',B+'/files/steering-preserve.txt')=='upgrade-keeps-private-data'
print('PASS exact original Test 8.8.1 -> 8.8.5 in-place upgrade same UID, first install time and private data',flush=True)
t('logcat','-c');start();home=wait('new-home',home_focus,240)
tap(home,.715,.79)  # actual home settings artwork: center ((1291+224)/2119,744/941)
# use screenshot changed then wait title and top three rows fully rendered
settings=wait('new-settings',lambda im:d(im,home)>15,60);time.sleep(3);settings=shot('new-settings')
# three settings visible at rendered x=.09,.243,.395 y=.192; selection must persist on disk
for v,x in [(0,.09),(1,.243),(2,.395)]:
    tap(settings,x,.192);mode(v);time.sleep(1);shot('mode-'+str(v))
assert mode(2);start();home=wait('restart-home',home_focus,240);assert mode(2)
tap(home,.715,.79);settings=wait('restart-settings',lambda im:d(im,home)>15,60);time.sleep(2)
tap(settings,.09,.192);mode(0);shot('wheel-selected')
print('PASS Android actual settings taps for all three choices and Gamepad survives restart',flush=True)
tap(settings,.265,.690);home=wait('back-home',home_focus,90)
tap(home,.49,.79)
modes=wait('play-modes',lambda im:d(im,home)>15,90)
tap(modes,.08,.54)
env=wait('environment',lambda im:d(im,modes)>15,90)
tap(env,.18,.28);time.sleep(2);env=shot('selected-track')
tap(env,.77,.9)
end=time.monotonic()+420
while not audit():
    assert time.monotonic()<end,'ordinary UI never entered race'
    time.sleep(5)
im=shot('race-start');w,h=im.size
print('PASS Android ordinary UI entered real race',flush=True)
def swipe(x,y,x2,y2,ms):
    return subprocess.Popen(['adb','shell','input','swipe',str(round(x*w)),str(round(y*h)),str(round(x2*w)),str(round(y2*h)),str(ms)])
def crop(p):
    return p.crop((int(w*.035),int(h*.59),int(w*.20),int(h*.96)))
# Capture visible steering ring while actual OS touch holds displacement.
base=shot('wheel-neutral')
pr=swipe(.117,.790,.173,.790,4000);time.sleep(2)
held=shot('wheel-held-right');assert pr.wait(timeout=15)==0
time.sleep(1);released=shot('wheel-released')
# Steering region includes fixed background; actual race vehicle is stationary.
assert d(crop(base),crop(held))>1.0,'wheel image did not respond to actual native touch'
assert d(crop(base),crop(released))<d(crop(base),crop(held)),'wheel did not visually return toward neutral'
base_count=len(audit())
pr=swipe(.906,.862,.906,.862,7000)
rows=control((100,0,0,0),base_count);assert pr.wait(timeout=20)==0
control((0,0,0,0),base_count)
assert max(x[4] for x in audit()[base_count:])>.1,'real vehicle speed did not increase'
base_count=len(audit());pr=swipe(.823,.897,.823,.897,5000)
control((0,100,0,0),base_count);assert pr.wait(timeout=15)==0
control((0,0,0,0),base_count)
shot('race-final')
log=(E/'race-log.txt').read_text()
assert not re.search(r'FATAL EXCEPTION|SIGSEGV|Parse Error|SCRIPT ERROR',log)
print('PASS actual native touch wheel visible/recenters and gas/brake affect real race independently',flush=True)
