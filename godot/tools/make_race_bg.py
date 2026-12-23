"""YARIŞ ORTAMI / KARİYER arka planı (assets/ui/backdrops/race.jpg): sahibin ana ekran resminden logo ve düğmeler
çıkarılmış, karartılmış sahne. Çalıştır: python3 godot/tools/make_race_bg.py (numpy + Pillow)."""
import os
import numpy as np
from PIL import Image, ImageFilter, ImageDraw
A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','ui','')
im=Image.open(A+'home/home_bg.jpg').convert('RGB')
a=np.asarray(im).astype(np.float32)[:, 226:1892]      # bulanık kenar dolguları dışarıda
H,W=a.shape[:2]
def _k(x,r,ax):   # kutu bulanıklığı, 3 geçiş ~ Gauss
    n=max(1,int(r))
    for _ in range(3):
        p=[(0,0)]*x.ndim; p[ax]=(n+1,n); c=np.cumsum(np.pad(x,p,mode='edge'),axis=ax,dtype=np.float64)
        L=x.shape[ax]; x=((np.take(c,range(2*n+1,2*n+1+L),ax)-np.take(c,range(0,L),ax))/(2*n+1)).astype(np.float32)
    return x
def blur(x,r): return _k(_k(x,r,0),r,1)
# logo maskesi
m=Image.new('L',(W,H),0); d=ImageDraw.Draw(m); o=226
d.polygon([(660-o,275),(660-o,140),(900-o,100),(1050-o,28),(1300-o,28),(1420-o,125),(1500-o,135),(1500-o,175),(1420-o,235),(1330-o,268)],fill=255)
M=np.asarray(m)>0
def fill(a,M):   # push-pull: çevreden yumuşak doldurma
    out=a.copy(); w=(~M).astype(np.float32); acc=np.zeros_like(a); done=np.zeros(M.shape,np.float32)
    for r in (6,12,24,48,96,160):
        n=blur(w,r); v=blur(a*w[...,None],r)/np.maximum(n,1e-4)[...,None]
        t=np.clip((n-0.12)/0.25,0,1)*(1-done); acc+=v*t[...,None]; done+=t
    acc/=np.maximum(done,1e-4)[...,None]
    s=blur(M.astype(np.float32),5); s=np.where(M,np.maximum(s,0),0)
    k=blur(M.astype(np.float32)*255,3)/255; k=np.clip(k*1.6,0,1)
    k=np.where(M,1,k)[...,None]
    base=blur(acc,8)
    return a*(1-k)+base*k,k
f,k=fill(a,M)
# bulut dokusu: gökyüzünün sağ parçasından yüksek frekans, geniş germe (ayna dikişi görünmesin)
p=a[0:200,1500-o:1890-o]; hp=p-blur(p,24)
def rs(x,w,h): return np.stack([np.asarray(Image.fromarray(x[...,c]).resize((w,h),Image.BICUBIC)) for c in range(3)],-1)
t=rs(hp[:,::-1],900,290)
t=t*np.clip(np.minimum(np.arange(900),899-np.arange(900))/90.0,0,1)[None,:,None]*np.clip((289-np.arange(290))/60.0,0,1)[:,None,None]
tex=np.zeros_like(a); tex[0:290,415:1315]=t
k=np.clip(blur(M.astype(np.float32),14)*1.5,0,1)[...,None]; k=np.maximum(k,M[...,None].astype(np.float32))
ks=np.clip(blur(M.astype(np.float32),34)*2.0,0,1); ks*=np.clip((520-np.arange(W))/90.0,0,1)[None,:]; ks*=np.clip((275-np.arange(H))/70.0,0,1)[:,None]; ks[:150]*=np.linspace(0,1,150)[:,None]; k=np.maximum(k,ks[...,None])   # sol kenar: dağ yumuşak bitsin
f,_=fill(a,M); b=fill(a,M)[0]; b=np.where(M[...,None],b,blur(b,6))
f=a*(1-k)+(b+tex*0.75)*k
S=2400/W
up=np.clip(f[:760],0,255).astype(np.uint8)
up=Image.fromarray(up).resize((2400,int(760*S)),Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.6,60,2))
u=np.asarray(up).astype(np.float32)
def compose(bottom):    # bottom: sahnede ekranın altına gelen satır (yerel px)
    y1=int(bottom*S); y0=y1-1080
    if y0<0:
        ext=blur(u[1:-y0+1][::-1],10)*np.linspace(0.45,1.0,-y0)[:,None,None]
        z=np.concatenate([ext,u[:y1]],0); zb=blur(z[:-y0+140],14)
        w=np.clip(1-np.abs(np.arange(-y0+140)+y0)/110.0,0,1); w[:-y0]=1; z[:-y0+140]=z[:-y0+140]*(1-w[:,None,None])+zb*w[:,None,None]
        return z
    return u[y0:y1]
def save(x,n,q=88):
    Image.fromarray(np.clip(x,0,255).astype(np.uint8)).save(n,quality=q,optimize=True,progressive=False)
x=compose(646)
Y,X=np.mgrid[0:1080,0:2400].astype(np.float32)
g=np.full((1080,2400),0.62,np.float32)
g-=0.34*np.clip((300-Y)/260,0,1)                                  # başlık şeridi
g-=0.10*np.exp(-((Y-548)/42)**2)                                   # SAAT / HAVA yazı satırı
g+=0.42*np.exp(-(((X-1186)/470)**4))*np.clip((Y-640)/140,0,1)      # öndeki araba aydınlık
g-=0.22*np.exp(-(((X-430)/190)**4)-((Y-822)/42)**4)                # özet yazısının altı
save(x*g[...,None],A+'backdrops/race.jpg')
