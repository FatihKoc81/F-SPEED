"""Oyunun araç sesleri (hepsi bizim sentezimiz, kayıt yok): egzoz darbeleri + boru yankısı + emiş gürültüsü.
Kullanım: python3 ses.py <çıktı klasörü>. Döngüler tam çevrimde kapanır (dairesel süzgeç), dikişsiz döner."""
import sys,os,subprocess,wave
import numpy as np
SR=32000
def fsuz(x,H): return np.fft.irfft(np.fft.rfft(x)*H(np.fft.rfftfreq(len(x),1/SR)),len(x))
def bant(f0,q): return lambda f: 1/(1+1j*q*(f/f0-f0/np.maximum(f,1e-3)))
def al(fc,n=2): return lambda f: 1/(1+(1j*f/fc))**n
def yu(fc,n=2): return lambda f: ((1j*f/fc)/(1+1j*f/fc))**n
# ateşleme açıları (720 derece çevrim, banka/kolektör başına düzensiz): (açı, kolektör)
def atis(tip):
    if tip=='v8': s=[1,8,4,3,6,5,7,2]; return [(i*90.,0 if c%2 else 1) for i,c in enumerate(s)]      # çapraz krank: fokurtu
    if tip=='v10': return [(i*72.,i%2) for i in range(10)]
    if tip=='v12': return [(i*60.,i%2) for i in range(12)]
    if tip=='alti': return [(i*120.,i%2) for i in range(6)]
    return [(i*180.,0) for i in range(4)]
KIM=dict(v8=dict(boru=(4.6,17.5),yank=(.55,.42),form=[(95,1.3,1.5),(210,1.6,1.1),(520,1.8,.55),(1250,1.5,.30)],kes=2600,rasp=1.7,emis=.085),
 v10=dict(boru=(3.1,10.5),yank=(.50,.40),form=[(150,1.2,.9),(420,1.6,1.0),(980,1.7,.8),(2300,1.4,.45)],kes=5200,rasp=2.2,emis=.13),
 v12=dict(boru=(3.4,12.0),yank=(.45,.35),form=[(130,1.2,1.0),(340,1.5,1.0),(800,1.6,.55),(1900,1.4,.25)],kes=3600,rasp=1.3,emis=.09),
 alti=dict(boru=(3.8,13.0),yank=(.52,.42),form=[(120,1.2,1.0),(300,1.6,1.0),(760,1.8,.75),(1700,1.5,.35)],kes=4000,rasp=1.9,emis=.12),
 dort=dict(boru=(4.2,14.0),yank=(.50,.38),form=[(110,1.2,1.1),(260,1.5,1.0),(600,1.7,.5),(1400,1.4,.2)],kes=2600,rasp=1.4,emis=.085))
def motor(tip,rpm,yuk,sure=1.3,tohum=1):
    k=KIM[tip]; rng=np.random.default_rng(tohum+int(rpm)); cev=120./rpm; N=max(4,int(round(sure/cev))); n=int(round(N*cev*SR)); t=np.arange(n)/SR; T=n/SR
    A=atis(tip); sil=1+.13*rng.standard_normal(len(A)); kol=np.zeros((2,n)); zarf=np.zeros(n); gen=.0011+.0016*(1-rpm/9000.); dik=.00022+.00026*(1-rpm/9000.)+(.00018 if not yuk else 0)
    for c in range(N):
        for j,(a,b) in enumerate(A):
            t0=(c+a/720.)*T/N+rng.normal(0,.00006); g=sil[j]*(1+rng.normal(0,.05 if yuk else .14)); d=np.mod(t-t0,T); m=d<.035; dd=d[m]
            kol[b,m]+=g*(.55*(dd/gen)*np.exp(1-dd/gen)-.25*np.exp(-((dd-gen*4.2)/(gen*2.2))**2)+1.0*(dd/dik)*np.exp(1-dd/dik)-.55*np.exp(-((dd-dik*5)/(dik*2.4))**2)); zarf[m]+=g*np.exp(-dd/.006)
    x=np.zeros(n); f=np.fft.rfftfreq(n,1/SR)
    for b in (0,1):
        L1,L2=k['boru'][0]*(1+.07*b)/1000,k['boru'][1]*(1+.05*b)/1000; r1,r2=k['yank']; H=1/(1+r1*np.exp(-2j*np.pi*f*L1)*al(3800,1)(f))/(1-r2*np.exp(-2j*np.pi*f*L2)*al(1700,1)(f)); x+=np.fft.irfft(np.fft.rfft(kol[b])*H,n)*(1 if b==0 else .86)
    x-=x.mean(); x/=np.abs(x).max()+1e-9; dr=k['rasp']*(1.0 if yuk else .55); x=np.tanh(dr*x+.18*dr*x*x)-.0; x-=x.mean()
    F=sum(g*bant(f0,q)(f) for f0,q,g in k['form']); kes=k['kes']*(1.0 if yuk else .42)*(.62+.55*rpm/7000.); y=np.fft.irfft(np.fft.rfft(x)*(F+.35)*(.30+yu(1100,1)(f)*2.6)*al(kes*1.5,2)(f)*yu(45,2)(f),n)
    gur=np.fft.irfft(np.fft.rfft(rng.standard_normal(n))*bant(900 if yuk else 600,.7)(f),n); gur*=(.35+zarf/zarf.max()); y=y/np.sqrt((y**2).mean())+gur/np.sqrt((gur**2).mean())*k['emis']*(1.6 if yuk else .8)*(.6+rpm/7000.)
    # mekanik/şanzıman ıslığı (döngüye tam sığan frekans)
    for o,g in ((5.0,.035),(11.0,.018)): fr=round(rpm/60*o*T)/T; y+=g*(1+(yuk>0))*np.sin(2*np.pi*fr*t+rng.uniform(0,6))
    if not yuk: # gaz kesikken seyrek patlama
        for _ in range(3): t0=rng.uniform(0,T); d=np.mod(t-t0,T); y+=1.1*np.exp(-d/.008)*np.sin(2*np.pi*140*d)*(rpm>3500)
    return y
def elektrik(oran,yuk,sure=1.2):
    n=int(sure*SR); t=np.arange(n)/SR; f0=round(420*oran*sure)/sure; y=np.zeros(n)
    for h,g in ((1,.55),(2,.22),(3,.16),(6,.13),(6.5,.05),(12,.07),(18,.03)): fr=round(f0*h*sure)/sure; y+=g*np.sin(2*np.pi*fr*t+h)*(1+.12*np.sin(2*np.pi*round(7*sure)/sure*t))
    fp=round(8200*sure)/sure; y+=.03*yuk*np.sin(2*np.pi*fp*t+.6*np.sin(2*np.pi*f0*t)); r=np.random.default_rng(5).standard_normal(n); f=np.fft.rfftfreq(n,1/SR); return y+.10*np.fft.irfft(np.fft.rfft(r)*bant(1400*oran,.8)(f),n)
def gurultu(sure,H,tohum,mod=None):
    n=int(sure*SR); r=np.random.default_rng(tohum).standard_normal(n); y=fsuz(r,H); t=np.arange(n)/SR; return y if mod is None else y*mod(t,sure)
def yavas(tohum,der,adet=9):
    def m(t,s):
        r=np.random.default_rng(tohum); return 1+der*sum(np.sin(2*np.pi*k*t/s+r.uniform(0,6))*r.uniform(.3,1)/np.sqrt(adet) for k in range(1,adet+1))
    return m
def lastik():
    s=2.; n=int(s*SR); t=np.arange(n)/SR; r=np.random.default_rng(8); faz=np.cumsum(1+.035*yavas(3,1.,24)(t,s)); faz=faz/faz[-1]; y=0
    for f0,g in ((640,1.),(655,.7),(1010,.45),(1290,.5),(1940,.22),(2600,.12)): y=y+g*np.sin(2*np.pi*round(f0*s)*faz+r.uniform(0,6))*yavas(int(f0),.55,30)(t,s)
    g=gurultu(s,lambda f: bant(1500,.9)(f),9); return y/np.std(y)+.75*g/np.std(g)
def carpma(tohum,sert):
    n=int(1.1*SR); t=np.arange(n)/SR; r=np.random.default_rng(tohum); y=1.6*np.exp(-t/.05)*np.sin(2*np.pi*(62-20*np.minimum(t/.1,1))*t)+np.exp(-t/.018)*r.standard_normal(n)*.9
    for _ in range(16+int(10*sert)): f0=r.uniform(260,3600); y+=r.uniform(.05,.28)*sert*np.exp(-t/r.uniform(.03,.22))*np.sin(2*np.pi*f0*t+r.uniform(0,6))
    for _ in range(int(14*sert)): t0=r.uniform(.03,.55); d=np.maximum(t-t0,0); y+=(t>t0)*r.uniform(.05,.22)*np.exp(-d/.012)*np.sin(2*np.pi*r.uniform(1800,6500)*d)
    return np.tanh(1.4*y)*np.minimum(1,(1.1-t)/.1)
def tek(ad):
    r=np.random.default_rng(4)
    if ad=='vites': n=int(.32*SR); t=np.arange(n)/SR; y=np.exp(-t/.02)*np.sin(2*np.pi*95*t)*1.2+np.exp(-t/.05)*fsuz(r.standard_normal(n),bant(620,.8))*1.4+(t>.05)*np.exp(-np.maximum(t-.05,0)/.03)*fsuz(r.standard_normal(n),bant(1100,.8))*.9; return y*np.minimum(1,(.32-t)/.05)
    if ad=='patlama': n=int(.55*SR); t=np.arange(n)/SR; y=0*t; [y.__iadd__((t>q)*np.exp(-np.maximum(t-q,0)/.016)*(np.sin(2*np.pi*170*(t-q))+.9*fsuz(r.standard_normal(n),bant(900,.7)))*g) for q,g in ((0,1.),(.075,.7),(.13,.85),(.24,.5),(.33,.35))]; return y
    if ad=='turbo': n=int(.7*SR); t=np.arange(n)/SR; g=fsuz(r.standard_normal(n),bant(3300,1.2)); return g*np.exp(-t/.16)*(1+.8*np.sin(2*np.pi*26*t*np.exp(-t)))+.15*np.sin(2*np.pi*(5200*t-3300*t*t))*np.exp(-t/.12)
    if ad=='nitro': n=int(2*SR); return gurultu(2.,lambda f: bant(700,.5)(f)+.5*bant(3200,.7)(f),12,yavas(4,.25,20))
def yaz(kl,ad,y,rms=.16,tepe=.92):
    y=y-np.mean(y); y=y/np.sqrt(np.mean(y**2))*rms; m=np.abs(y).max(); y=y*min(1,tepe/m) if m<tepe*1.6 else np.tanh(y/tepe)*tepe
    w=wave.open(f'/tmp/_{ad}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(y,-1,1)*32767).astype('<i2').tobytes()); w.close()
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i',f'/tmp/_{ad}.wav','-c:a','libvorbis','-q:a','4',f'{kl}/{ad}.ogg'],check=True); os.remove(f'/tmp/_{ad}.wav')
RPM=(1200,2600,4200,6000,7600)
if __name__=='__main__':
    kl=sys.argv[1]; os.makedirs(kl,exist_ok=True)
    for tip in KIM:
        for r in RPM:
            yaz(kl,f'{tip}_{r}_g',motor(tip,r,1),.17)
            if r in (1200,2600,4200,6000): yaz(kl,f'{tip}_{r}_k',motor(tip,r,0),.12)
    for i,o in enumerate((.5,1.,2.,3.6)): yaz(kl,f'elektrik_{i}',elektrik(o,1),.10)
    yaz(kl,'ruzgar',gurultu(3.,lambda f: bant(420,.45)(f)*al(2600,1)(f)+.25*bant(1700,.6)(f),1,yavas(2,.22,14)),.15); yaz(kl,'yol',gurultu(2.5,lambda f: bant(85,.6)(f)*1.4+.5*bant(240,.8)(f)+.10*bant(1100,.5)(f),2,yavas(5,.15,20)),.16)
    yaz(kl,'cim',gurultu(2.,lambda f: bant(130,.6)(f)+.55*bant(900,.4)(f)+.35*bant(3800,.6)(f),3,yavas(6,.6,60)),.16); n=int(1.0*SR); t=np.arange(n)/SR; yaz(kl,'bordur',(np.abs(np.sin(np.pi*17*t))**6)*(fsuz(np.random.default_rng(6).standard_normal(n),bant(150,.7))+.4*fsuz(np.random.default_rng(7).standard_normal(n),bant(800,.7)))+.8*np.sin(2*np.pi*68*t)*np.abs(np.sin(np.pi*17*t))**4,.17)
    yaz(kl,'lastik',lastik(),.13); yaz(kl,'nitro',tek('nitro'),.14); [yaz(kl,a,tek(a),.16) for a in ('vites','patlama','turbo')]; [yaz(kl,f'carpma_{i}',carpma(20+i,s),.17) for i,s in enumerate((.5,1.,1.5))]
