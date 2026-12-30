#!/usr/bin/env python3
"""Exact signed original->candidate Android upgrade and native touch navigation, disposable CI."""
import pathlib,re,subprocess,sys,time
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
        assert time.monotonic()<end,'screen not reached '+n
        time.sleep(2)
def home_focus(im):
    w,h=im.size; roi=im.crop((int(w*.42),int(h*.74),int(w*.56),int(h*.84)))
    pix=list(roi.getdata())
    return w>h and sum(r>135 and g<r*.65 and b<r*.65 for r,g,b in pix)/len(pix)>.8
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
