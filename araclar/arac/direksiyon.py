"""Ekran direksiyonları (kendi modellerimiz, marka yok): gerçek deri, alkantara, karbon ve dikişle -> saydam PNG
python3 direksiyon.py <çıktı klasörü> [boy] [spp] [gt,formula,klasik,yaris]"""
import sys, os, struct, subprocess, tempfile, numpy as np, sahne
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from arac import Arac, don
from sdf import smin, smax, kutu, dis, poli, yuvar
KOK=os.path.dirname(os.path.abspath(__file__))+'/../../godot/assets/'
rs=np.random.default_rng(7)
# ---------------------------------------------------------------- dokular (döşenebilir)
def _nor(H,g):
    dx=(np.roll(H,-1,1)-np.roll(H,1,1))*g; dy=(np.roll(H,-1,0)-np.roll(H,1,0))*g; n=np.stack([-dx,dy,np.ones_like(H)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); return Image.fromarray(((n*.5+.5)*255+.5).astype(np.uint8))
def _gur(n,r):
    a=np.fft.fft2(rs.standard_normal((n,n))); f=np.hypot(*np.meshgrid(np.fft.fftfreq(n)*n,np.fft.fftfreq(n)*n)); a=np.fft.ifft2(a*np.exp(-(f/r)**2)).real; return a/a.std()
def _hucre(n,k):
    p=rs.random((k,2))*n; g=int(np.sqrt(k)); Y,X=np.mgrid[0:n,0:n]; d1=np.full((n,n),1e9); d2=d1.copy()
    for a,b in p:
        d=np.hypot((X-a+n/2)%n-n/2,(Y-b+n/2)%n-n/2); m=d<d1; d2=np.where(m,d1,np.minimum(d2,d)); d1=np.where(m,d,d1)
    return d2-d1
def dokular():
    n=512; h=np.clip(_hucre(n,900)/7,0,1)**.6+.10*_gur(n,60); D={}; g=lambda a,c: Image.fromarray((np.clip(a[...,None]*np.array(c),0,1)*255).astype(np.uint8))
    D['deri']=(g(.80+.20*np.clip(h,0,1),(1,1,1)),_nor(h,1.5),.075)
    Y,X=np.mgrid[0:n,0:n]/n; q=8; u=(X*q); v=(Y*q*1.1547/1.1547); r=np.minimum(np.hypot(u%1-.5,v%1-.5),np.hypot((u+.5)%1-.5,(v+.5)%1-.5)); del_=1-np.clip((r-.135)/.05,0,1); hh=.5*h-1.6*del_; D['delikli']=(g((.80+.20*np.clip(h,0,1))*(1-.93*del_),(1,1,1)),_nor(hh,1.6),.26)
    t=_gur(n,150)*.5+_gur(n,70)*.5; b=_gur(n,7); D['alkan']=(g(np.clip(.78+.05*b+.10*t,.2,1),(1,1,1)),_nor(t,.55),.435)
    m=16; X,Y=np.mgrid[0:n,0:n][::-1]*m/n; i=np.floor(X).astype(int); j=np.floor(Y).astype(int); ust=((i-j)%4)<2; fx,fy=X%1-.5,Y%1-.5; H=np.where(ust,.5-2*fx**2,.5-2*fy**2); lif=np.where(ust,np.sin(fx*40),np.sin(fy*40))*.05
    D['karbon']=(g(np.where(ust,.46,1.)*(.86+lif+.14*H*2),(1,1,1.04)),_nor(H*3.2+lif,1.0),.20)
    f=_gur(n,200); f=np.cumsum(np.tile(rs.standard_normal((n,1)),(1,n))*0+f,1)*0+np.repeat(rs.standard_normal((n,1)),n,1)*.7+.3*f; D['firca']=(g(np.clip(.90+.05*f,0,1),(1,1,1)),_nor(f,.10),.5)
    w=X/m; y=Y/m; e=np.sin((y*9+.35*np.sin(w*6.283)+.20*_gur(n,3)*.35)*6.283); ince=_gur(n,120); tab=.62+.20*e+.05*ince; D['ahsap']=(Image.fromarray((np.clip(np.stack([tab*1.05,tab*.62,tab*.34],-1),0,1)*255).astype(np.uint8)),_nor(ince,.05),.9425)
    return D
# ad: (renk, metal, pürüz, doku)
M=dict(deri=((.040,.039,.040),0,.46,'deri'),delikli=((.042,.041,.042),0,.50,'delikli'),alkan=((.058,.058,.063),0,.97,'alkan'),karbon=((.105,.108,.118),.55,.20,'karbon'),siyah=((.010,.010,.012),.0,.16,None),mat=((.022,.022,.024),0,.55,None),
    koyu=((.085,.088,.096),.95,.34,'firca'),alu=((.62,.63,.66),1,.26,'firca'),krom=((.82,.83,.86),1,.09,None),ahsap=((.62,.60,.58),0,.17,'ahsap'),kaucuk=((.028,.028,.030),0,.72,None),
    kirmizi=((.62,.010,.010),0,.28,None),kirder=((.42,.012,.012),0,.50,'deri'),kiralk=((.50,.014,.014),0,.95,'alkan'),sari=((.88,.56,.02),0,.30,None),mavi=((.015,.13,.70),0,.26,None),yesil=((.015,.42,.12),0,.26,None),beyaz=((.78,.78,.80),0,.30,None),turuncu=((.90,.24,.015),0,.30,None),gri=((.16,.165,.18),0,.36,None),
    ipk=((.80,.030,.020),0,.62,None),ipb=((.62,.60,.55),0,.62,None),ipt=((.90,.30,.03),0,.62,None),ekran=((.004,.006,.010),0,.05,None))
IS=dict(ledy=(.05,1.,.22),leds=(1.,.62,.04),ledk=(1.,.05,.03),ledb=(.14,.5,1.),ledw=(.9,.95,1.))
def ortam():
    """fotoğraf stüdyosu: üstte geniş yumuşak ışık, solda ve sağda uzun şeritler, altta koyu zemin"""
    v=np.arange(512)/512; g=np.interp(v,[0,.12,.30,.42,.50,.56,.66,1],[.42,.30,.30,.78,.66,.40,.15,.07]); a=np.repeat((g[:,None]*np.ones(1024))[...,None],3,2)*np.array([.96,1.,1.06]); u=np.arange(1024)/1024; on=np.exp(-((u-.5)/.20)**2); a*=(.42+.58*on)[None,:,None]
    def k(x0,y0,x1,y1,v,c=(1,1,1.03)): a[y0:y1,x0:x1]=np.maximum(a[y0:y1,x0:x1],np.array(c)*v)
    k(300,50,724,128,1.0); k(150,90,206,350,.98); k(830,120,872,360,.90,(.84,.93,1.1)); k(395,196,629,214,.86); k(20,150,60,330,.8); k(964,150,1004,330,.8)
    im=Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)); return im.filter(ImageFilter.GaussianBlur(6))
class D(Arac):
    def __init__(s): super().__init__(); s.uv={}; s.yazi=[]
    def ek(s,mat,P,N,I,ayna=False,grup='Body',U=None):
        P=np.asarray(P,float);N=np.asarray(N,float);I=np.asarray(I).reshape(-1)
        if ayna: raise ValueError
        s.p.setdefault((grup,mat),[]).append((P,N,I)); s.uv.setdefault((grup,mat),[]).append(U)
    def sdf(s,mat,f,lo,hi,h=.0065):
        from sdf import ag
        r=ag(f,lo,hi,h); 
        if r is None: print('boş',mat); return
        s.ek(mat,*r)
    def levha(s,mat,cok,z0,z1,pah=.010,delik=(),h=.0062,kub=None,ayna=True,egri=None):
        """pahlı kalın levha; cok sağ yarı ya da tam çokgen; delik: aynı biçimde çokgenler ya da (x,y,r)"""
        q=np.array(cok,float); q[:,0]=np.where(ayna&(np.abs(q[:,0])<1e-9),-.5,q[:,0]); X=q[:,0].max() if ayna else np.abs(q[:,0]).max(); kk=kub(np.linspace(-X,X,60)[:,None],np.linspace(q[:,1].min(),q[:,1].max(),60)) if kub else np.zeros(1); lo=(-X-.03 if ayna else q[:,0].min()-.03,q[:,1].min()-.03,z0+kk.min()-.03); hi=(X+.03 if ayna else q[:,0].max()+.03,q[:,1].max()+.03,z1+kk.max()+.03)
        def f(p):
            x=np.abs(p[:,0]) if ayna else p[:,0]; y=p[:,1]; z=p[:,2]-(kub(p[:,0],y) if kub else 0.); d=poli(x,y,q)
            for e in delik: d=smax(d,(e[2]-np.hypot(x-e[0],y-e[1])) if len(e)==3 and np.isscalar(e[0]) else -poli(x,y,np.asarray(e,float)),pah*.8)
            return smax(d,np.abs(z-(z0+z1)/2)-(z1-z0)/2,pah)
        s.sdf(mat,f,lo,hi,h)
    def halka(s,mat,x,y,z,R,r,n=48,m=12,yas=1.):
        a,b=np.meshgrid(np.linspace(0,2*np.pi,n+1),np.linspace(0,2*np.pi,m+1),indexing='ij'); P=np.stack([x+(R+r*np.cos(b))*np.cos(a),y+(R+r*np.cos(b))*np.sin(a),z+r*yas*np.sin(b)],-1).reshape(-1,3); N=np.stack([np.cos(b)*np.cos(a),np.cos(b)*np.sin(a),np.sin(b)],-1).reshape(-1,3); i=(np.arange(n)[:,None]*(m+1)+np.arange(m)).ravel(); I=np.concatenate([np.c_[i,i+m+1,i+1],np.c_[i+1,i+m+1,i+m+2]]); s.ek(mat,P,N,I)
    def dolu(s,mat,x,y,z,r,h,pah=.006,kub=0.,n=40):
        """pahlı düğme gövdesi (döner profil)"""
        pr=[(r,0)]+[(r-pah+pah*np.cos(t),h-pah+pah*np.sin(t)) for t in np.linspace(0,np.pi/2,5)]+[((r-pah)*k,h+kub*(1-k*k)) for k in (.75,.5,.25,0)]; pr=np.array(pr); t=np.gradient(pr,axis=0); nn=np.c_[t[:,1],-t[:,0]]; nn/=np.linalg.norm(nn,axis=1,keepdims=True)+1e-9; a=np.linspace(0,2*np.pi,n+1); P=np.stack([x+pr[:,0,None]*np.cos(a),y+pr[:,0,None]*np.sin(a),z+np.repeat(pr[:,1,None],n+1,1)],-1); N=np.stack([nn[:,0,None]*np.cos(a),nn[:,0,None]*np.sin(a),np.repeat(nn[:,1,None],n+1,1)],-1); m=n+1; i=(np.arange(len(pr)-1)[:,None]*m+np.arange(n)).ravel(); I=np.concatenate([np.c_[i,i+1,i+m],np.c_[i+1,i+m+1,i+m]]); P=P.reshape(-1,3);N=N.reshape(-1,3); g=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); f=(g*N[I].mean(1)).sum(1)<0; I[f]=I[f][:,::-1]; s.ek(mat,P,N,I)
    def dugme(s,x,y,z,renk,yazi='',r=.036,halka='krom',yaz_renk=(255,255,255)):
        s.dolu('siyah',x,y,z-.004,r*1.34,.012,.005); s.halka(halka,x,y,z+.008,r*1.16,.0045,m=8); s.dolu(renk,x,y,z+.004,r,.026,.008,.004)
        if yazi: s.yazi.append((x,y,z+.032,yazi,r*.78,yaz_renk))
    def ayar(s,x,y,z,r,renk,yazi='',aci=.5,disk='siyah'):
        """çevirmeli ayar: tırtıklı başlık, işaret, çevresinde kademe çizgileri"""
        s.dolu('siyah',x,y,z-.004,r*1.55,.010,.004); s.halka('koyu',x,y,z+.006,r*1.50,.0045,m=8)
        n=26; a=np.linspace(0,2*np.pi,n*4+1)[:-1]; R=r*(1+.055*np.cos(a*n)); 
        for zz0,zz1,k in ((0,.040,1.),): 
            P=np.concatenate([np.c_[x+R*np.cos(a),y+R*np.sin(a),np.full(len(a),z+zz0)],np.c_[x+R*.95*np.cos(a),y+R*.95*np.sin(a),np.full(len(a),z+zz1)]]); m=len(a); i=np.arange(m); j=(i+1)%m; I=np.concatenate([np.c_[i,j,i+m],np.c_[j,j+m,i+m]]); N=np.concatenate([np.c_[np.cos(a),np.sin(a),0*a+.15]]*2); T=np.gradient(R)*n*.6/r; N[:,0]-=np.tile(-np.sin(a)*T,2); N[:,1]-=np.tile(np.cos(a)*T,2); N/=np.linalg.norm(N,axis=1,keepdims=True); s.ek('mat',P,N,I)
        s.dolu(disk,x,y,z+.034,r*.95,.010,.004); s.kut(renk,(x-np.sin(aci)*r*.45,y+np.cos(aci)*r*.45,z+.045),(r*.085,r*.40,.003),.002,M=don('z',aci),ayna=False)
        for k in range(9): t=np.radians(90+(k-4)*30); s.kut('beyaz',(x+np.cos(t)*r*1.27,y+np.sin(t)*r*1.27,z+.007),(.0022,r*.09,.001),.0005,M=don('z',t-np.pi/2),ayna=False)
        if yazi: s.yazi.append((x,y-r*1.86,z+.01,yazi,r*.62,(225,228,235)))
def simit(A,yol,bolum,en=(.092,.100),kalin=None,dikis='ipk',h=.0072,dikis_ara=.034,yuva=.0045,dikis_bol=None):
    """yol(x,y): simidin orta eğrisine 2B işaretli uzaklık; bolum: [(a0,a1,malzeme)] derece (0 üst, 180 alt; iki yana bakışık)"""
    kal=kalin or (lambda a: np.zeros_like(a)); sin_=sorted({b for a0,a1,_ in bolum for b in (a0,a1) if 0<b<180})
    aci=lambda x,y: np.degrees(np.arctan2(np.abs(x),y))
    def f(p):
        a=aci(p[:,0],p[:,1]); d=yol(p[:,0],p[:,1]); k=kal(a); r=np.hypot(p[:,0],p[:,1])+1e-9; q=(np.hypot(d/(en[0]+k),p[:,2]/(en[1]+k*.6))-1)*(en[0]+k*.5)
        for b in sin_: q=q+yuva*np.exp(-(np.radians(a-b)*r/.0055)**2)     # iki kaplamanın birleştiği ince oluk
        return q
    from sdf import ag
    P,N,I=ag(f,(-1.12,-1.12,-.17),(1.12,1.12,.17),h); T=np.asarray(I).reshape(-1,3); c=P[T].mean(1); ac=aci(c[:,0],c[:,1]); d=yol(P[:,0],P[:,1]); th=np.arctan2(d,P[:,2]); al=np.arctan2(P[:,0],P[:,1]); U=np.stack([al*.90,th*.098],-1)
    for a0,a1,m in bolum:
        F=T[(ac>=a0)&(ac<a1)]
        if not len(F): continue
        u=U[F].copy()
        for k,per in ((0,2*np.pi*.90),(1,2*np.pi*.098)):
            v=u[...,k]; v-=per*np.round((v-v[:,:1])/per); u[...,k]=v
        A.ek(m,P[F].reshape(-1,3),N[F].reshape(-1,3),np.arange(len(F)*3),U=u.reshape(-1,2))
    # dikiş: ön yüzün iç yanında iki kenarı birbirine bağlayan çapraz ip
    def nokta(a,t):
        """a derece (işaretli), t kesit açısı: yüzey noktası ve normali"""
        r=np.radians(a); e=np.array([np.sin(r),np.cos(r)]); lo,hi=.3,1.2
        for _ in range(30): m=(lo+hi)/2; lo,hi=(m,hi) if yol(np.array([e[0]*m]),np.array([e[1]*m]))[0]<0 else (lo,m)
        C=e*lo; g=np.array([(yol(np.array([C[0]+h_]),np.array([C[1]]))-yol(np.array([C[0]-h_]),np.array([C[1]])))[0] for h_ in (1e-3,)]+[(yol(np.array([C[0]]),np.array([C[1]+1e-3]))-yol(np.array([C[0]]),np.array([C[1]-1e-3])))[0]]); g/=np.linalg.norm(g); k=kal(np.array([abs(a)]))[0]; R=en[0]+k; Z=en[1]+k*.6; return np.array([*(C+g*R*np.sin(t)),Z*np.cos(t)]),np.array([*(g*np.sin(t)/R),np.cos(t)/Z])
    for a0,a1 in (dikis_bol or []):
        for sg in (-1,1):
            a=a0+.6
            while a<a1-.6:
                da=np.degrees(dikis_ara/.88); t0,t1=-.86,-1.16
                for (aa,ta),(ab,tb) in (((a,t0),(a+da*.62,t1)),((a+da*.62,t0),(a,t1))):
                    p,n1=nokta(sg*aa,ta); q,n2=nokta(sg*ab,tb); m,n3=nokta(sg*(aa+ab)/2,(ta+tb)/2); n1,n2,n3=[v/np.linalg.norm(v) for v in (n1,n2,n3)]; p=p-n1*.001; q=q-n2*.001; m=m+n3*.0045
                    for u,v in ((p,m),(m,q)): A.sil(dikis,u,v,.0044,n=7,ayna=False)
                a+=da
    return nokta
def duz_alt(R=.885,alt=.735,k=.30): return lambda x,y: smax(np.hypot(x,y)-R,-(y+alt),k)
def yuvarlak(R=.885): return lambda x,y: np.hypot(x,y)-R
def mal(S):
    dk=dokular(); O={}
    def m(ad):
        if ad not in O:
            if ad in IS: O[ad]=S.mat(dict(col=[0,0,0,1],rough=.5,metal=0,em=[x*2.4 for x in IS[ad]]))
            else:
                c,me,pu,d=M[ad]; k=dict(col=[*c,1],metal=me,rough=pu)
                if d: k.update(alb=dk[d][0],nor=dk[d][1])
                O[ad]=S.mat(k)
        return O[ad],(1. if ad in IS or not M[ad][3] else 1/dk[M[ad][3]][2])
    return m
def ciz(A,yol,boy=1024,spp=96,yari=1.02,egim=0.,fov=16.,logo=None,isik=1.55):
    """logo: (x,y,z,genişlik)"""
    S=sahne.Scene(); S.env=(ortam(),isik,.5); S.sun((-.42,-.80,-.50),(2.0,1.95,1.85),.16); S.sun((.75,-.10,-.45),(.28,.34,.46),.3); m=mal(S)
    for k,l in A.p.items():
        i,ol=m(k[1])
        for (P,N,I),U in zip(l,A.uv[k]):
            if U is None:
                T=np.asarray(I).reshape(-1,3); Q=P[T].reshape(-1,3); NN=N[T].reshape(-1,3); fn=np.repeat(np.abs(NN.reshape(-1,3,3).mean(1)).argmax(1),3); U=np.where((fn==2)[:,None],Q[:,[0,1]],np.where((fn==0)[:,None],Q[:,[2,1]],Q[:,[0,2]])); S.add(Q,NN,U*ol,np.arange(len(Q)),i)
            else: S.add(P,N,U*ol,I,i)
    ss=2; W=H=boy*ss; t=np.tan(np.radians(fov)/2); uz=yari/t; a=np.radians(egim); eye=uz*np.array([0,np.sin(a),np.cos(a)]); z=-eye/uz; x=np.cross(z,(0,1,0)); x/=np.linalg.norm(x); y=np.cross(x,z)
    fd,f=tempfile.mkstemp()
    with os.fdopen(fd,'wb') as h: S._write(h); h.write(struct.pack('<ii12ff',W,H,*eye,*x,*y,*z,t))
    subprocess.run([sahne.HERE+'/iz',f,'cam',f+'o',str(spp),'5'],check=True); o=np.fromfile(f+'o',np.float32).reshape(H,W,9); os.remove(f); os.remove(f+'o')
    al=(np.linalg.norm(o[...,6:9],axis=-1)>.05).astype(np.float32); c=sahne.denoise(o,2)*.66; c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14); c=np.clip(c,0,1)**(1/2.2)
    # ışık taşması: yanan lambaların çevresi
    k=np.concatenate([c*al[...,None],al[...,None]],-1).reshape(H//ss,ss,W//ss,ss,4).mean((1,3)); al=k[...,3:]; c=np.where(al>1e-3,k[...,:3]/np.maximum(al,1e-3),0); im=Image.fromarray((np.concatenate([c,al],-1)*255+.5).astype(np.uint8))
    def iz_(p): v=np.array(p,float)-eye; d=v@z; return boy/2*(1+v@x/(d*t)),boy/2*(1-v@y/(d*t))
    K=4; u=Image.new('RGBA',(boy*K,boy*K),(0,0,0,0)); d=ImageDraw.Draw(u)
    for X,Y,Z,s_,b,r in A.yazi:
        q=iz_((X,Y,Z)); ft=ImageFont.truetype(KOK+'fonts/BarlowCondensed-SemiBoldItalic.ttf',max(8,int(b*boy*K/2/yari*1.5))); d.text((q[0]*K,q[1]*K),s_,font=ft,fill=(*r,255),anchor='mm')
    u=u.resize((boy,boy),Image.LANCZOS); im.alpha_composite(u)
    if logo:
        L=Image.open(KOK+'ui/logo.png').convert('RGBA'); L=L.crop(L.getbbox()); q=iz_(logo[:3]); w=int(logo[3]*boy/2/yari); L=L.resize((w,int(L.size[1]*w/L.size[0])),Image.LANCZOS); im.alpha_composite(L,(int(q[0]-w/2),int(q[1]-L.size[1]/2)))
    im.save(yol,optimize=True); return im
def pul(A,x,y,z,r=.016,mat='alu'):
    """altı köşe havşa başlı cıvata"""
    A.dolu(mat,x,y,z-.004,r,.012,.004,.002,n=24); A.dolu('siyah',x,y,z+.0085,r*.50,.0022,.0006,n=6)
def kulak(A,mat='karbon',bas=.22,uc=.60,y0=.02,y1=.37,z=-.10,kenar='alu'):
    """vites kulakçıkları: kolların arkasında, kavisli karbon levha ve ince metal kenar"""
    q=yuvar([(bas,y0),(uc-.06,y0+.03),(uc,y0+.12),(uc-.02,y1-.04),(uc-.12,y1),(bas+.10,y1-.10),(bas,y1-.15)],[.02,.05,.05,.05,.07,.10,.03]); kub=lambda x,y: .10*np.clip((np.abs(x)-bas)/(uc-bas),0,1)**2
    A.levha(mat,q,z-.012,z+.012,.008,kub=kub); d=lambda p: poli(np.abs(p[:,0]),p[:,1],q)
    A.sdf(kenar,lambda p: smax(np.abs(d(p)+.006)-.0055,np.abs(p[:,2]-kub(p[:,0],p[:,1])-z)-.0155,.004),(-uc-.03,y0-.03,z-.03),(uc+.03,y1+.03,z+.14),.0055)
def isaret(A,yol,mat,en=(.092,.100),yar=.036,kal=0.):
    A.sdf(mat,lambda p: smax((np.hypot(yol(p[:,0],p[:,1])/(en[0]+kal),p[:,2]/(en[1]+kal*.6))-1)*en[0]-.0035,np.abs(p[:,0])-yar,.004),(-.08,.72,-.2),(.08,1.08,.2),.0055)
def gt():
    """GT: altı düz, delikli deri + alkantara, karbon göbek, alüminyum kol kenarı"""
    A=D(); yol=duz_alt(); kal=lambda a: np.exp(-((a-57)/12)**2)*.020+np.exp(-((a-112)/22)**2)*.008
    simit(A,yol,[(0,38,'alkan'),(38,128,'delikli'),(128,180.1,'alkan')],kalin=kal,dikis='ipk',dikis_bol=[(3.2,36.5),(39.5,126.5),(129.5,151)]); isaret(A,yol,'kirder')
    kulak(A,uc=.655,y0=.055,y1=.42)
    kub=lambda x,y: .052-.075*np.clip((np.abs(x)-.24)/.60,0,1)**1.7-.05*np.clip((-y-.30)/.45,0,1)**1.5
    dis_=yuvar([(0,.262),(.250,.262),(.420,.190),(.815,.100),(.815,-.060),(.520,-.135),(.365,-.240),(.225,-.700),(.128,-.700),(.105,-.415),(.070,-.365),(0,-.365)],[0,.10,.12,0,0,.14,.12,0,0,.05,.04,0])
    A.levha('mat',dis_,-.050,.030,.030,kub=kub,h=.0075); dis_[np.abs(dis_[:,0])<1e-9,0]=-.5
    # alüminyum kol çerçevesi: üst ve alt kenarda ince parlak şerit
    d=lambda p: poli(np.abs(p[:,0]),p[:,1],dis_)
    A.sdf('alu',lambda p: smax(smax(np.abs(d(p)+.020)-.0085,np.abs(p[:,2]-kub(p[:,0],p[:,1])-.030)-.0125,.006),.235-np.abs(p[:,0]),.004),(-.83,-.72,-.12),(.83,.30,.12),.0060)
    # karbon düğme yatağı
    yat=yuvar([(.262,.196),(.405,.150),(.690,.080),(.690,-.040),(.505,-.092),(.345,-.186),(.262,-.186)],[.03,.07,.03,.03,.08,.05,.03]); A.levha('karbon',yat,.026,.044,.010,kub=kub)
    alt=yuvar([(.168,-.330),(.292,-.330),(.200,-.640),(.152,-.640)],[.02,.04,.015,.015]); A.levha('karbon',alt,.026,.040,.008,kub=kub)
    z=lambda x,y: kub(np.array([x]),np.array([y]))[0]+.044
    # göbek: deri kapak, dikişli halka, fırçalı alüminyum bilezik
    A.sdf('alu',lambda p: smax(np.abs(np.hypot(p[:,0],p[:,1])-.236)-.012,np.abs(p[:,2]-.105)-.036,.010),(-.27,-.27,.04),(.27,.27,.17),.0055)
    A.sdf('siyah',lambda p: smax(np.abs(np.hypot(p[:,0],p[:,1])-.219)-.008,np.abs(p[:,2]-.100)-.030,.004),(-.25,-.25,.04),(.25,.25,.17),.0055)
    A.sdf('deri',lambda p: smax(np.hypot(p[:,0],p[:,1])-.213,np.abs(p[:,2]-.085-.050*np.clip(1-(p[:,0]**2+p[:,1]**2)/.055,0,1))-.030,.022),(-.24,-.24,.0),(.24,.24,.20),.0062)
    for i in range(44):
        a=i*2*np.pi/44; r=.182; c,s_=np.cos(a),np.sin(a); zz=.115+.050*(1-r*r/.055); q=np.array([c*r,s_*r,zz+.0005]); u=np.array([-s_,c,0]); A.sil('ipk',q-u*.0085,q+u*.0085,.0036,n=7,ayna=False)
    # vites lambaları: göbeğin üstünde parlak siyah yay
    A.sdf('siyah',lambda p: smax(np.abs(np.hypot(p[:,0],p[:,1]+.62)-.868)-.024,np.maximum(np.abs(p[:,0])-.225,np.abs(p[:,2]-.092)-.018),.012),(-.27,.12,.04),(.27,.30,.15),.0055)
    for i in range(-4,5):
        t=np.radians(90-i*3.35); c=np.array([.868*np.cos(t),.868*np.sin(t)-.62,.108]); A.kut(('ledy','ledy','ledy','leds','leds','leds','ledk','ledk','ledb')[i+4],c,(.0165,.0085,.004),.002,M=don('z',t-np.pi/2),ayna=False)
    # düğmeler
    for x,y,m,yz in ((-.352,.098,'kirmizi','N'),(-.470,.062,'gri','DRS'),(-.588,.036,'gri','PIT'),(.352,.098,'gri','P'),(.470,.062,'gri','OK'),(.588,.036,'sari','ABS')): A.dugme(x,y,z(x,y),m,yz,.0345 if m!='gri' else .031)
    A.ayar(-.372,-.068,z(-.372,-.068),.050,'kirmizi','TC',.55); A.ayar(.372,-.068,z(.372,-.068),.050,'kirmizi','MOD',-.55)
    for sx in (-1,1):
        for x,y in ((.660,.052),(.660,-.018)): pul(A,sx*x,y,z(sx*x,y),.0135)
        pul(A,sx*.190,-.615,z(sx*.190,-.615)-.004,.0135)
    return A,dict(logo=(0,.004,.17,.33))
def formula():
    """Formula: karbon gövde, ekran, süet tutamak, çevirmeli ayarlar"""
    A=D(); kub=lambda x,y: .018-.05*np.clip((np.abs(x)-.45)/.45,0,1)**2
    gov=yuvar([(0,.500),(.470,.500),(.640,.555),(.800,.500),(.800,-.500),(.640,-.590),(.455,-.500),(.360,-.560),(0,-.560)],[0,.10,.10,.08,.08,.10,.10,.08,0]); bos=yuvar([(.560,.330),(.700,.300),(.712,-.300),(.560,-.345),(.520,-.10),(.520,.10)],[.05,.05,.05,.05,.06,.06])
    A.levha('karbon',gov,-.050,.034,.026,delik=[bos],kub=kub,h=.0072)
    kulak(A,bas=.30,uc=.700,y0=.10,y1=.50,z=-.13)
    # tutamaklar: parmak yuvalı, süet kaplı
    def tut(p):
        x,y,zz=np.abs(p[:,0]),p[:,1],p[:,2]; e=.838+.060*np.cos(np.clip(y/.60,-1,1)*np.pi*.5)-.050*np.clip((np.abs(y)-.38)/.2,0,1); r=.088+.010*np.cos(y*21.)*np.exp(-(y/.34)**4)*(x<e)-.012*np.clip((np.abs(y)-.44)/.16,0,1); return smax((np.hypot((x-e)/r,(zz-.005)/(r*1.12))-1)*r,np.abs(y+.01)-.545,.075)
    A.sdf('alkan',tut,(-1.02,-.60,-.16),(1.02,.60,.18),.0075)
    for sg in (-1,1):       # tutamak dikişi
        for y in np.arange(-.44,.45,.030):
            e=.838+.060*np.cos(np.clip(y/.60,-1,1)*np.pi*.5)-.050*np.clip((abs(y)-.38)/.2,0,1); lo=.0
            def zy(x,yy):
                a,b=.0,.3
                for _ in range(24): m=(a+b)/2; a,b=(m,b) if tut(np.array([[x,yy,m]]))[0]<0 else (a,m)
                return a
            for (xa,ya),(xb,yb) in (((e-.066,y),(e-.046,y+.017)),((e-.046,y+.017),(e-.066,y+.028))):
                p,q=np.array([sg*xa,ya,zy(xa,ya)+.001]),np.array([sg*xb,yb,zy(xb,yb)+.001]); A.sil('ipk',p,q,.0040,n=7,ayna=False)
    z=lambda x,y: kub(np.array([x]),np.array([y]))[0]+.034
    # ekran
    A.levha('siyah',yuvar([(0,.352),(.300,.352),(.300,.020),(0,.020)],[0,.03,.03,0]),.030,.060,.008,kub=kub); A.levha('ekran',[(0,.335),(.282,.335),(.282,.037),(0,.037)],.055,.063,.002,kub=kub)
    A.levha('siyah',yuvar([(0,.462),(.352,.462),(.372,.392),(0,.392)],[0,.02,.02,0]),.028,.056,.008,kub=kub)
    for i in range(15): x=(i-7)*.0455; A.kut('ledy' if i<5 else 'ledk' if i<10 else 'ledb',(x,.427,z(x,.427)+.023),(.0155,.0125,.004),.002,ayna=False)
    for x,y,m,yz in ((-.400,.330,'kirmizi','N'),(-.400,.205,'sari','PIT'),(-.400,.080,'mavi','DRS'),(.400,.330,'yesil','P'),(.400,.205,'beyaz','R'),(.400,.080,'turuncu','OT'),(-.640,.430,'gri','-10'),(.640,.430,'gri','+10'),(-.640,-.440,'mavi','BB-'),(.640,-.440,'kirmizi','BB+')): A.dugme(x,y,z(x,y),m,yz,.036 if abs(x)<.6 else .031,yaz_renk=(20,20,24) if m in ('sari','beyaz') else (255,255,255))
    for x,y,r,m,yz,a in ((-.330,-.135,.062,'kirmizi','TC',.5),(.330,-.135,.062,'mavi','FREN',-.5),(0,-.150,.070,'sari','MOTOR',.25),(-.215,-.385,.052,'yesil','DİF',-.7),(.215,-.385,.052,'turuncu','LASTİK',.8)): A.ayar(x,y,z(x,y),r,m,yz,a)
    for sx in (-1,1):
        for x,y in ((.455,.445),(.470,-.420),(.080,-.505)): pul(A,sx*x,y,z(sx*x,y),.014)
    return A,dict(logo=(0,-.455,.08,.26))
def klasik():
    """Klasik: cilalı ahşap simit, perçinler, delikli parlak alüminyum kollar"""
    A=D(); yol=yuvarlak(.900); en=(.072,.076); simit(A,yol,[(0,180.1,'ahsap')],en=en,yuva=0.)
    A.sdf('alu',lambda p: smax(np.abs(yol(p[:,0],p[:,1]))-.0790,np.abs(p[:,2])-.0085,.004),(-1.0,-1.0,-.03),(1.0,1.0,.03),.0062)
    for i in range(24): a=np.radians(i*15+7.5); A.dolu('krom',.900*np.sin(a),.900*np.cos(a),.0735,.0125,.0050,.003,.0015,n=20)
    kub=lambda x,y: -.055*np.clip((np.hypot(x,y)-.24)/.62,0,1)+.060
    def kol(ay,g0,g1):
        c,s_=np.cos(ay),np.sin(ay); dl=[(.345,.0,.0520),(.480,.0,.0455),(.600,.0,.0385),(.705,.0,.0320)]
        def f(p):
            u=p[:,0]*c+p[:,1]*s_; v=-p[:,0]*s_+p[:,1]*c; zz=p[:,2]-kub(p[:,0],p[:,1]); g=np.interp(u,[.18,.40,.80,.90],[g0*1.25,g0,g1,g1*1.35]); d=smax(np.abs(v)-g,np.maximum(.10-u,u-.880),.004)
            for a,b,r in dl: d=smax(d,r-np.hypot(u-a,v-b),.008)
            return smax(d,np.abs(zz)-.015,.009)
        e=np.array([c,s_]); n=np.array([-s_,c]); q=np.array([e*.1-n*.16,e*.1+n*.16,e*.90-n*.16,e*.90+n*.16]); A.sdf('alu',f,(*q.min(0),-.05),(*q.max(0),.12),.0058)
    for a in (0,180,270): kol(np.radians(a),.092,.066)
    A.sdf('alu',lambda p: smax(np.hypot(p[:,0],p[:,1])-.262,np.abs(p[:,2]-.066)-.022,.012),(-.29,-.29,.02),(.29,.29,.12),.0062)
    for i in range(9): a=np.radians(i*40); pul(A,.228*np.sin(a),.228*np.cos(a),.088,.0150,'krom')
    A.sdf('krom',lambda p: smax(np.abs(np.hypot(p[:,0],p[:,1])-.182)-.014,np.abs(p[:,2]-.105)-.032,.012),(-.22,-.22,.05),(.22,.22,.17),.0052)
    A.sdf('siyah',lambda p: smax(np.hypot(p[:,0],p[:,1])-.172,np.abs(p[:,2]-.090-.045*np.clip(1-(p[:,0]**2+p[:,1]**2)/.034,0,1))-.030,.012),(-.19,-.19,.02),(.19,.19,.19),.0052)
    return A,dict(logo=(0,.002,.17,.27))
def ralli():
    """Ralli: derin, tam yuvarlak süet simit, sarı orta işaret, delikli siyah kollar"""
    A=D(); yol=yuvarlak(.892); en=(.084,.094); simit(A,yol,[(0,180.1,'alkan')],en=en,dikis='ips',dikis_bol=[(3.,177)],yuva=0.); isaret(A,yol,'sarder',en)
    kub=lambda x,y: -.02-.13*np.clip((.80-np.hypot(x,y))/.45,0,1)**1.3
    ko=yuvar([(0,.235),(.235,.215),(.400,.105),(.840,.082),(.840,-.082),(.420,-.115),(.262,-.215),(.105,-.420),(.085,-.840),(0,-.840)],[0,.12,.14,0,0,.12,.10,.12,0,0])
    dl=[yuvar([(.400,.050),(.745,.036),(.745,-.036),(.400,-.054)],.030),(0.,-.390,.0360),(0.,-.505,.0330),(0.,-.615,.0300),(0.,-.715,.0270)]
    A.levha('siyahm',ko,-.013,.013,.007,delik=dl,kub=kub,h=.0060)
    A.sdf('mat',lambda p: smax(np.hypot(p[:,0],p[:,1])-.205,np.abs(p[:,2]+.125)-.030,.010),(-.24,-.24,-.18),(.24,.24,-.05),.0060)
    for i in range(6): a=np.radians(i*60+30); pul(A,.168*np.sin(a),.168*np.cos(a),-.098,.0170,'alu')
    A.sdf('alu',lambda p: smax(np.abs(np.hypot(p[:,0],p[:,1])-.124)-.009,np.abs(p[:,2]+.085)-.028,.008),(-.15,-.15,-.13),(.15,.15,-.03),.0045)
    A.sdf('siyah',lambda p: smax(np.hypot(p[:,0],p[:,1])-.117,np.abs(p[:,2]+.095-.030*np.clip(1-(p[:,0]**2+p[:,1]**2)/.016,0,1))-.026,.010),(-.13,-.13,-.15),(.13,.13,-.02),.0045)
    A.dugme(-.300,.075,kub(-.300,.075)+.013,'kirmizi','N',.036); A.dugme(.300,.075,kub(.300,.075)+.013,'mavi','K',.036)
    return A,dict(logo=(0,.0,-.03,.19))
M.update(ips=((.90,.62,.02),0,.62,None),sarder=((.80,.50,.015),0,.55,'deri'),siyahm=((.030,.031,.034),.75,.33,'firca'))
TUR=dict(gt=gt,formula=formula,klasik=klasik,ralli=ralli)
if __name__=='__main__':
    o=sys.argv[1]; boy=int(sys.argv[2]) if len(sys.argv)>2 else 1024; spp=int(sys.argv[3]) if len(sys.argv)>3 else 96; os.makedirs(o,exist_ok=True)
    for k in (sys.argv[4].split(',') if len(sys.argv)>4 else TUR): A,kw=TUR[k](); ciz(A,f'{o}/{k}.png',boy,spp,**kw); print(k,flush=True)
