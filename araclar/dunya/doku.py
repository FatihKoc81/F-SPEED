"""Eşya dokuları: reklam panoları (uydurma adlar), seyirci, lastik duvar, tel örgü; zemin dokuları"""
import sys,os; sys.path.insert(0,'/home/user/w/mod')
import numpy as np,kart as K,hdr,glob
from PIL import Image,ImageDraw,ImageFont,ImageFilter
from yapi import *; from gur import fbm
D='/home/claude/f-speed/godot/assets/dunya/'; os.makedirs(D,exist_ok=True); F=sorted(glob.glob('/home/claude/f-speed/godot/assets/fonts/*.ttf')+glob.glob('/home/claude/f-speed/godot/assets/fonts/*.otf'))
def imp(ad,tur='alb',boy=0,kalite=False):
    """Godot içe aktarma ayarı: VRAM sıkıştırma + mip"""
    nor=1 if tur=='nor' else 0
    open(D+ad+'.import','w').write(f'''[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/dunya/{ad}"

[params]

compress/mode=2
compress/high_quality={'true' if kalite else 'false'}
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map={nor}
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/fix_alpha_border={'true' if tur=='alfa' else 'false'}
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit={boy}
detect_3d/compress_to=0
''')
def kay(im,ad,tur='alb',q=90,kalite=False): im.save(D+ad,**(dict(quality=q,subsampling=0) if ad.endswith('jpg') else {})); imp(ad,tur,0,kalite)
PANO=[('F-SPEED','#c8102e','#ffffff',1),('VİRAJ LİGİ','#0b2a6b','#ffd200',0),('KORU PİSTİ','#0e5c33','#ffffff',0),('7000 DEVİR','#111111','#ff5a00',1),('TURBO LİGİ','#ffffff','#c8102e',1),('SON FREN','#e7b400','#111111',0),('HIZ GÜNLERİ','#1b1b1f','#38c6ff',1),('TAM GAZ','#e8ebee','#12306b',0)]
def pano():
    W=Image.new('RGB',(2048,1024)); 
    for i,(t,z,y,e) in enumerate(PANO):
        im=Image.new('RGB',(1024,256),z); d=ImageDraw.Draw(im); 
        if e: d.polygon([(0,256),(150,0),(215,0),(65,256)],fill=y); d.polygon([(90,256),(240,0),(262,0),(112,256)],fill=y)
        s=190
        while True:
            f=ImageFont.truetype(F[-1],s); b=d.textbbox((0,0),t,font=f); 
            if b[2]-b[0]<(690 if e else 930): break
            s-=6
        cx=(620 if e else 512); d.text((cx-(b[0]+b[2])/2,128-(b[1]+b[3])/2),t,font=f,fill=y); d.rectangle((0,0,1023,255),outline=tuple(int(c*.6) for c in im.getpixel((512,4))),width=5); W.paste(im,((i%2)*1024,(i//2)*256))
    n=fbm(*np.meshgrid(np.arange(2048)/60.,np.arange(1024)/60.),4,3); a=np.asarray(W).astype(float)*(.90+.2*n[...,None])*.93+4; kay(Image.fromarray(np.clip(a,0,255).astype(np.uint8)),'pano.jpg')
def kure(c,r,n=8): 
    t=np.linspace(0,np.pi,n//2+2); p=np.linspace(0,2*np.pi,n+1); T,Q=np.meshgrid(t,p,indexing='ij'); N=np.stack([np.sin(T)*np.cos(Q),np.cos(T),np.sin(T)*np.sin(Q)],-1); r=np.asarray(r); h,w=T.shape; a=np.arange(h*w).reshape(h,w); I=np.stack([a[:-1,:-1],a[1:,1:],a[1:,:-1],a[:-1,:-1],a[:-1,1:],a[1:,1:]],-1).reshape(-1); return (N*r+c).reshape(-1,3),N.reshape(-1,3),np.zeros((h*w,2)),I
def seyirci():
    rng=np.random.default_rng(8); S=np.zeros((512,1024,4),np.float32); ten=[(.62,.40,.28),(.50,.31,.2),(.72,.50,.38),(.36,.2,.13)]; giy=[(.75,.05,.05),(.85,.85,.85),(.05,.05,.06),(.05,.13,.42),(.8,.55,.05),(.12,.3,.13),(.35,.38,.42),(.75,.24,.04),(.02,.25,.5)]
    for sat in range(2):
      for sut in range(4):
        tr=[]
        def ek(p,c): 
            P,N,U,I=p; T=I.reshape(-1,3); q=P[T].copy(); q[...,0]=(q[...,0]/4+.5)*256; q[...,1]=(1-q[...,1]/4)*256; tr.append((q.astype(np.float32),N[T].astype(np.float32),U[T].astype(np.float32),np.clip(.55+.45*N[T][...,1]*.6+.25,0,1).astype(np.float32)*0+1,-1,tuple(np.array(c)*(1,1,1))))
        for k in range(8):
            if rng.random()<.08: continue
            x=-1.75+k*.5+rng.normal()*.04; b=1.0+rng.normal()*.06 if rng.random()<.3 else .62+rng.normal()*.05; t=ten[rng.integers(4)]; g=giy[rng.integers(len(giy))]; sac=(.02,.015,.01) if rng.random()<.7 else (.25,.15,.06)
            for kk in (-1,1): ek(kure((x+kk*.09,b-.42,.08),(.09,.42,.1)),(.03,.04,.09) if rng.random()<.7 else (.25,.2,.13))
            ek(kure((x,b+.12,0),(.21,.33,.14)),g); ek(kure((x,b+.60,.02),(.10,.13,.11)),t); ek(kure((x,b+.655,-.02),(.112,.10,.115)),g if rng.random()<.2 else sac)
            kal=rng.random()<.25
            for kk in (-1,1):
                a=np.array([x+kk*.2,b+.32,0]); e=a+([kk*.1,.38+rng.random()*.15,.1] if kal else [kk*.04,-.32,.14]); P=silindir(a,e,.055,.045,6); ek(P,g if rng.random()<.6 else t); ek(kure(e,.055),t)
        im=K.ras(tr,[],256,256,4); 
        c=im[...,:3]*(.45+.55*np.clip(im[...,4:5]*.6+.55,0,1)); X=sut*256; Y=sat*256; S[Y:Y+256,X:X+256,:3]=c; S[Y:Y+256,X:X+256,3]=im[...,7]
    from agac import tasir
    x=np.concatenate([hdr.srgb(tasir(S[...,:3],S[...,3])),S[...,3:]],-1); kay(Image.fromarray((np.clip(x,0,1)*255).astype(np.uint8)),'seyirci.png','alfa')
def lastik():
    """1,3 x 1,0 m lastik yığını dokusu: 2 sütun x 5 lastik (yan yatmış), renk + normal"""
    tr=[]; W,H=512,512; 
    for sx in range(-1,3):
        for j in range(-1,6):
            t=np.linspace(0,2*np.pi,25); p=np.linspace(0,2*np.pi,13); T,Q=np.meshgrid(t,p,indexing='ij'); R0,r0=.225,.098; x=(R0+r0*np.cos(Q))*np.cos(T)+ (sx+.5)*.65; z=(R0+r0*np.cos(Q))*np.sin(T); y=r0*np.sin(Q)*1.02+(j+.5)*.2; N=np.stack([np.cos(Q)*np.cos(T),np.sin(Q),np.cos(Q)*np.sin(T)],-1); X=np.stack([x/1.3*W,(1-y)*H,z*W/1.3],-1); a=np.arange(25*13).reshape(25,13); I=np.stack([a[:-1,:-1],a[1:,1:],a[1:,:-1],a[:-1,:-1],a[:-1,1:],a[1:,1:]],-1).reshape(-1,3); n=N.reshape(-1,3); tr.append((X.reshape(-1,3)[I].astype(np.float32),n[I].astype(np.float32),np.zeros((len(I),3,2),np.float32),np.clip(.35+.65*(z.reshape(-1)[I]/.3),.1,1).astype(np.float32),-1,(.5,.5,.5)))
    im=K.ras(tr,[],W,H,3); a=im[...,7:8]; c=(im[...,:3]*np.clip(im[...,6:7],.1,1)*a+.02*(1-a)); n=im[...,3:6]*a+np.array([0,0,1])*(1-a); n/=np.linalg.norm(n,axis=-1,keepdims=True)+1e-9
    kay(Image.fromarray((hdr.srgb(c)*255).astype(np.uint8)),'lastik.jpg'); kay(Image.fromarray(((n*.5+.5)*255).astype(np.uint8)),'lastik_n.jpg','nor')
def tel():
    s=256; im=Image.new('L',(s*2,s*2),0); d=ImageDraw.Draw(im); 
    for k in range(-4,9): d.line([(k*128,0),(k*128+512,512)],fill=255,width=11); d.line([(k*128,512),(k*128+512,0)],fill=255,width=11)
    a=np.asarray(im.resize((s,s),Image.LANCZOS)); o=np.zeros((s,s,4),np.uint8); o[...,:3]=(150,155,158); o[...,3]=a; kay(Image.fromarray(o),'tel.png','alfa')
def ph(repo,ad,k,cik,boy=None,ton=None,rough=True):
    p=f'/home/user/cc0/{repo}/{ad}/{k}k/{ad}_'; a=Image.open(f'{p}diff_{k}k.jpg').convert('RGB'); r=Image.open(f'{p}rough_{k}k.jpg').convert('L'); n=Image.open(f'{p}nor_gl_{k}k.jpg').convert('RGB'); birles(a,r,n,cik,boy,ton)
def acg(repo,ad,k,cik,boy=None,ton=None):
    p=f'/home/user/cc0/{repo}/{ad}/{k}K-JPG/{ad}_{k}K-JPG_'; birles(Image.open(p+'Color.jpg').convert('RGB'),Image.open(p+'Roughness.jpg').convert('L'),Image.open(p+'NormalGL.jpg').convert('RGB'),cik,boy,ton)
def birles(a,r,n,cik,boy,ton):
    if boy: a,r,n=[x.resize((boy,boy),Image.LANCZOS) for x in (a,r,n)]
    if ton: a=Image.fromarray((hdr.srgb(np.clip((((np.asarray(a)/255.+.055)/1.055)**2.4)*np.array(ton),0,1))*255).astype(np.uint8))
    x=np.asarray(a).astype(float); print(cik,'ort',x.mean((0,1)).round(),'puruz',np.asarray(r).mean().round()); kay(a,cik+'.jpg'); kay(n,cik+'_n.jpg','nor')
def zemin():
    ph('polyhaven-textures-asphalt-and-bitumen','asphalt_track',2,'asfalt'); acg('ambientcg-materials-grass','Grass004',2,'cim',1024); 
def gurultu():
    """kare döşenir gürültü 512: R geniş leke, G orta, B ince, A çizgi (dikeyde uzun)"""
    N=512; r=np.random.default_rng(12); fx=np.fft.fftfreq(N)[None]*N; fy=np.fft.fftfreq(N)[:,None]*N
    def al(s,p,fy_=1.): f=np.hypot(fx,fy*fy_); g=np.fft.fft2(r.normal(size=(N,N)))*np.where(f>0,1/np.maximum(f,1)**p,0)*np.exp(-(f/s)**2); x=np.real(np.fft.ifft2(g)); x=(x-x.mean())/x.std(); return np.clip(x*.18+.5,0,1)
    a=np.stack([al(26,1.3),al(120,.95),al(400,.45),al(260,.6,18.)],-1); Image.fromarray((a*255).astype(np.uint8)).save(D+'gurultu.png'); imp('gurultu.png','duz',0,True)
def gok(ad='koru',hd='kloofendal_48d_partly_cloudy_puresky',kaz=1.,dolgun=1.):
    a=np.load(f'/tmp/{hd}_2k.npy') if os.path.exists(f'/tmp/{hd}_2k.npy') else hdr.oku(f'/home/user/cc0/polyhaven-hdris-pure-skies/{hd}/{hd}_2k.hdr'); a=a[:512]*kaz; print('yüzdelik',np.percentile(a.mean(-1),[5,25,50,75,90,97,99.5]).round(2))
    x=a/(1+a); x=np.sqrt(np.clip(x,0,.985)); W=np.concatenate([x[:,-64:],x,x[:,:64]],1); up=np.stack([np.asarray(Image.fromarray(W[...,k].astype(np.float32)).resize((W.shape[1]*2,1024),Image.LANCZOS)) for k in range(3)],-1); 
    bl=np.stack([np.asarray(Image.fromarray(up[...,k]).filter(ImageFilter.GaussianBlur(2.2)) if False else Image.fromarray((np.clip(up[...,k],0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.2))).astype(float)/255 for k in range(3)],-1); up=up+(up-bl)*.55
    H,Wd=up.shape[:2]; doy=(up.max(-1)-up.min(-1))/np.maximum(up.max(-1),1e-3); bul=np.clip(1-doy/.22,0,1)*np.clip((up.mean(-1)-.35)/.3,0,1); g=np.random.default_rng(2); yy,xx=np.mgrid[0:H,0:Wd]; n=fbm(xx/9.,yy/9.,5,6)-.5; up*=(1+n*.10*bul)[...,None]; up=up[:,128:-128]
    r=g.uniform(-.5,.5,up.shape); Image.fromarray(np.clip(up*255+r,0,255).round().astype(np.uint8)).save(D+f'gok_{ad}.jpg',quality=94,subsampling=0); imp(f'gok_{ad}.jpg','alb',0,True); print(up.shape)
def zemin2():
    ph('polyhaven-textures-ground-and-terrain-2','gravel_floor',1,'cakil'); ph('polyhaven-textures-ground-and-terrain-5','withered_grass',1,'kuru'); 
def agacdoku():
    A='/home/user/w/uret/agac/'
    for f in ('yaprak','cam','uzak'): Image.open(A+f+'.png').save(D+f+'.png'); imp(f+'.png','alfa',0,True)
    b='/home/user/cc0/ambientcg-materials-bark/Bark012/1K-JPG/Bark012_1K-JPG_'; kay(Image.open(b+'Color.jpg').convert('RGB').resize((512,512)),'kabuk.jpg')
if __name__=='__main__':
    for x in sys.argv[1:]: globals()[x]()
