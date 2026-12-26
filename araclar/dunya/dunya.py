"""Dünya üretici: python3 dunya.py koru -> godot/assets/dunya/koru.{glb,json} ; şerit yol + kenar + bordür + arazi + eşya + ağaç yerleşimi + pişmiş gölge"""
import sys,json,pickle,base64,os,time; sys.path.insert(0,'/home/user/w/mod')
import numpy as np, glt, kart as K
from gur import *; from yolcizgi import *; from yapi import *
from PIL import Image
CIK='/home/claude/f-speed/godot/assets/dunya/'; AG='/home/user/w/uret/agac/'
class D: pass
def kur(T):
    d=D(); d.t=T; P,L=egri(T['cp']); d.P=P; d.n=n=len(P); d.T,d.R=cerceve(P); d.ds=L/n; d.k=egrilik(P); d.hw=T['en']/2; d.y=ideal(P,d.R,d.hw); d.v,d.f=hiz(P,d.R,d.y,vm=T.get('vmax',82.),g=T.get('g',15.))
    k=dalga2(d.k,6); d.B={}
    ak=np.abs(k); yav=np.maximum(0,-(np.roll(d.f,-12)**2-d.f**2)/(2*24)) # m/s2 yavaşlama
    d.fren=dalga2(np.clip(yav/9,0,1),4)
    fr=genislet(np.roll(d.fren,14),10); d.k_s=k
    for s in (-1,1):
        dis=ss(.004,.012,-s*k); ic=ss(.004,.012,s*k); b=T['duvar']+dis*(T['kacis']*(.35+.65*fr))+ic*3.; b=np.minimum(b,np.where(s*k>1e-3,1/np.maximum(s*k,1e-3)-7,1e9)); b=genislet(b,3) if T['kacis']>8 else b
        for i0,i1,ss_,v in T.get('duvar_ozel',[]):
            if ss_==s: m=np.zeros(n); q=np.arange(i0,i1)%n; m[q]=1; m=dalga2(genislet(m,6),4); b=b*(1-m)+v*m
        d.B[s]=dalga2(b,8)
    # bordür: apeks içi + çıkış dışı
    d.bor={}
    for s in (-1,1):
        m=(s*k>.0085).astype(float); m=genislet(m,2); ck=((-s*np.roll(k,14)>.0085)&(-s*k<.0075)&(ak<.012)).astype(float); m=np.maximum(m,genislet(ck,3)); gr=((-s*np.roll(k,-18)>.011)&(ak<.006)).astype(float)*0; d.bor[s]=(dalga2(np.maximum(m,gr),1)>.5) if T['bordur'] else np.zeros(n,bool)
    d.cakil={s:ss(.006,.013,-s*dalga2(np.roll(k,6),8))*(T['cakil']) for s in (-1,1)}
    return d
def uv_v(i,ds): return i*ds
def seritler(d,G):
    """yol, kenar ve bordür; döngü 40 örneklik parçalara bölünür"""
    n=d.n; hw=d.hw; P,R=d.P,d.R; yol_u=np.linspace(-hw,hw,11); par=80
    for c in range(0,n,par):
        q=np.arange(c,min(c+par,n)+1); i=q%n; v=(q-c)*2.0; ad=('y%03d'%(c//par))
        # yol
        X=P[i][:,None]+R[i][:,None]*yol_u[None,:,None]; ru=np.exp(-((yol_u[None]-d.y[i][:,None])/1.5)**2); ru=ru*(.35+.65*np.clip(np.abs(d.k_s[i])*90+d.fren[i]*1.3,0,1))[:,None]; to=ss(hw-1.3,hw,np.abs(yol_u))[None]*np.ones((len(i),1))
        izgara(G,'yol',ad,X,np.broadcast_to(yol_u,(len(i),11)),np.repeat(v[:,None],11,1),np.stack([ru,to,np.broadcast_to(d.fren[i][:,None],ru.shape),np.ones_like(ru)],-1),True)
        for s in (-1,1):
            B=d.B[s][i]; t=np.array([0,.35,1.0,1.7,2.6]); 
            u=np.concatenate([np.broadcast_to(t,(len(i),5)),2.6+(B-hw-2.6)[:,None]*np.linspace(0,1,8)[None,1:]],1) # kenardan uzaklık
            dus=-.015*np.minimum(u,4)-.035*np.maximum(u-4,0)*.5; bk=d.bor[s][i]; dus=dus-.03*(u>.01); ca=d.cakil[s][i][:,None]*ss(3.6,4.6,u)*(1-ss(-1.2,-.2,u-(B-hw)[:,None])); dus-=ca*.10
            X=P[i][:,None]+R[i][:,None]*(s*(hw+u))[...,None]; X[...,1]+=dus; bo=np.repeat(genislet2(d.bor[s],5)[i][:,None],u.shape[1],1)*(1-ss(2.9,3.0,u)); kir=np.exp(-u/.5)*.8+.35*np.exp(-((u-2.2)/.9)**2)
            izgara(G,'kenar',ad,X,s*(hw+u),np.repeat(v[:,None],u.shape[1],1),np.stack([ca,bo,kir,np.ones_like(u)],-1),s>0)
            if bk.any():
                ub=np.array([-.08,.0,.35,.75,1.05,1.25,1.3]); hb=np.array([-.01,.012,.035,.060,.064,.05,-.06]); m=bk.astype(float); 
                a=0
                while a<len(i):
                    if not bk[a]: a+=1; continue
                    b=a
                    while b+1<len(i) and bk[b+1]: b+=1
                    if b>a:
                        j=i[a:b+1]; w=np.ones(len(j)); 
                        if a>0 or not d.bor[s][(i[0]-1)%n]: w[0]=.05
                        if b<len(i)-1 or not d.bor[s][(i[-1]+1)%n]: w[-1]=.05
                        X=P[j][:,None]+R[j][:,None]*(s*(hw+ub))[None,:,None]; X[...,1]+=hb*w[:,None]-.012*np.arange(7)/6*0
                        izgara(G,'bordur',ad,X,np.broadcast_to(ub,(len(j),7)),np.repeat(v[a:b+1][:,None],7,1),np.ones((len(j),7,4)),s>0)
                    a=b+1
def genislet2(m,k): return dalga2(genislet(m.astype(float),k),2)
def izgara(G,mat,grup,X,U,V,C,saat):
    h,w=X.shape[:2]; a=np.arange(h*w).reshape(h,w); q=np.stack([a[:-1,:-1],a[1:,1:],a[1:,:-1],a[:-1,:-1],a[:-1,1:],a[1:,1:]],-1).reshape(-1,3)
    P=X.reshape(-1,3); n=np.cross(P[q[:,1]]-P[q[:,0]],P[q[:,2]]-P[q[:,0]]); 
    if n[:,1].sum()<0: q=q[:,::-1]; n=-n
    N=np.zeros_like(P); 
    for k in range(3): np.add.at(N,q[:,k],n)
    N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12; G.ek(mat,P,N,np.stack([np.asarray(U).reshape(-1),np.asarray(V).reshape(-1)],1),q,C=np.asarray(C).reshape(-1,4),grup=grup)
def yakin(d,x,z,ad=1):
    """(x,z) dizileri -> en yakın örnek, uzaklık, taraf"""
    Q=d.P[::ad][:,[0,2]]; o=np.zeros(len(x),int); ds=np.zeros(len(x)); X=np.stack([x,z],1)
    for a in range(0,len(x),20000): e=((X[a:a+20000,None]-Q[None])**2).sum(-1); o[a:a+20000]=e.argmin(1)*ad; ds[a:a+20000]=np.sqrt(e.min(1))
    s=np.sign(((X-d.P[o][:,[0,2]])*d.R[o][:,[0,2]]).sum(1)); s[s==0]=1; return o,ds,s
def yukseklik(d,x,z):
    x=np.asarray(x,float).ravel(); z=np.asarray(z,float).ravel(); o,ds,s=yakin(d,x,z,2); B=np.where(s>0,d.B[1][o],d.B[-1][o]); e=ds-B; t=d.t; hp=d.P_yum[o]; ke=hp-.06-.0175*np.maximum(np.minimum(B-d.hw,40)-4,0)-.06
    se=t.get('set',4.)*ss(.48,.68,fbm(o*d.ds/90.+s*7,s*3.+0*x,3,11)); h=ke+se*ss(2.5,15,e)*(1-.6*ss(18,60,e)); te=t.get('tepe',30.)*(fbm(x/330.,z/330.,5,21)-.36)*ss(25,260,e)+t.get('sirt',55.)*ss(230,620,e)*(.35+1.1*fbm(x/420.,z/420.,4,5)); h=h+te
    if t.get('dag'):
        A=yamac(d,o,s,x,z); u=np.maximum(e-t.get('pay',1.2),0); kes=A*t['dag']*(ss(0,11,u)*.78+ss(11,42,u)*.42+.16*fbm(x/17.,z/17.,3,61)*ss(1,8,u)*2); vad=np.minimum(A,0)*0+A*t.get('vadi',15.)*ss(1,36,u)
        h=ke+np.where(A>0,kes,vad)+.8*(fbm(x/9.,z/9.,3,62)-.5)*ss(2,9,u)+te*ss(18,95,u)
    if 'deniz' in t:
        f=t['deniz'](x,z); m=ss(-t.get('kiyi',26.),6,f)*ss(1.5,9,e); h=h*(1-m)+np.minimum(h,-5.)*m
    h=np.where(e<-1.2,ke-1.1,h); return h,o,e,s
def yamac(d,o,s,x,z):
    """-1 vadi .. +1 kesik yamaç"""
    a=fbm(o*d.ds/210.+s*13.7,s*5.+0*o,3,71); a=np.clip((a-.5)*5.2+.18+d.t.get('yan',0)*s,-1,1); 
    for i0,i1,ss_,v in d.t.get('yamac_ozel',[]): m=((o-i0)%d.n)<((i1-i0)%d.n); a=np.where(m&(s==ss_),v,a) if ss_ else np.where(m,v,a)
    return a
def blur2(H,s):
    k=int(3*s); w=np.exp(-.5*(np.arange(-k,k+1)/s)**2); w/=w.sum(); f=lambda A: np.apply_along_axis(lambda v: np.convolve(np.pad(v,k,mode='edge'),w,'valid'),0,A); return f(f(H).T).T
def ufuk(d,G,pay=470.,R1=2600.,na=110,nr=9,boy=260.,ic=.9):
    """uzak sırtlar: dünya kenarından ufka halka"""
    lo=d.P.min(0)-pay+30; hi=d.P.max(0)+pay-30; c=(lo+hi)/2; an=np.linspace(0,2*np.pi,na+1); hx=(hi[0]-lo[0])/2; hz=(hi[2]-lo[2])/2; ca,sa=np.cos(an),np.sin(an); r0=np.minimum(hx/np.maximum(abs(ca),1e-6),hz/np.maximum(abs(sa),1e-6)); f=np.linspace(0,1,nr)**1.5; r=r0[None]*(1-f[:,None])+R1*f[:,None]; x=c[0]+r*ca; z=c[2]+r*sa; 
    n=1-np.abs(fbm(x/900.+3,z/900.,5,81)*2-1); y=arz_h(d,np.clip(x,lo[0],hi[0]),np.clip(z,lo[2],hi[2])); taban=np.mean(y[0]); y=y*(1-f[:,None])+taban*f[:,None]+boy*np.clip(n-.52,0,1)*2.2*ss(0,.45,f)[:,None]; y[0]-=2.; X=np.stack([x,y,z],-1); C=np.stack([0*x,np.clip(fbm(x/300.,z/300.,3,82),0,1),0*x,0*x+1],-1); 
    for a in range(0,na,22): q=slice(a,a+23); izgara(G,'arazi','h%d'%(a//22),X[:,q],X[:,q,0],X[:,q,2],C[:,q],True)
def arazi(d,G,adim=7.,pay=470.):
    lo=d.P.min(0)-pay; hi=d.P.max(0)+pay; nx=int((hi[0]-lo[0])/adim)+1; nz=int((hi[2]-lo[2])/adim)+1; xs=lo[0]+np.arange(nx)*adim; zs=lo[2]+np.arange(nz)*adim; X,Z=np.meshgrid(xs,zs); h,o,e,s=yukseklik(d,X,Z); H=h.reshape(nz,nx); e=e.reshape(nz,nx);
    if d.t.get('dag'):
        for sg,a0,a1 in ((2.5,16,40),(5,30,80),(9,60,140)): B_=blur2(H,sg*7./adim); w=ss(a0,a1,e); H=H*(1-w)+B_*w
    d.arz=(lo,adim,nx,nz,H,e); P=np.stack([X,H,Z],-1); N=np.stack([-np.gradient(H,adim,axis=1),np.ones_like(H),-np.gradient(H,adim,axis=0)],-1); N/=np.linalg.norm(N,axis=-1,keepdims=True)
    or_=orman(d,X.ravel(),Z.ravel(),e.ravel()).reshape(nz,nx); kuru=np.clip(ss(.40,.66,fbm(X/140.,Z/140.,4,31)),0,1); C=np.stack([np.zeros_like(H),kuru,or_,np.ones_like(H)],-1); b=28
    for i in range(0,nz-1,b):
        for j in range(0,nx-1,b):
            i1=min(i+b,nz-1);j1=min(j+b,nx-1); g=lambda A: A[i:i1+1,j:j1+1]
            if g(e).max()<-3: continue
            ad4=4 if (i1-i==b and j1-j==b and g(e).min()>130) else 1; g=lambda A,k=ad4: A[i:i1+1:k,j:j1+1:k]
            p=g(P).copy(); hh,ww=p.shape[:2]; eteklik(G,p,g(N),g(C),'a%02d_%02d'%(i//b,j//b)) if ad4>1 else None; a=np.arange(hh*ww).reshape(hh,ww); q=np.stack([a[:-1,:-1],a[1:,:-1],a[1:,1:],a[:-1,:-1],a[1:,1:],a[:-1,1:]],-1).reshape(-1,3); G.ek('arazi',p.reshape(-1,3),g(N).reshape(-1,3),p[...,[0,2]].reshape(-1,2)-np.floor(p[0,0,[0,2]]/8)*8,q,C=g(C).reshape(-1,4),grup='a%02d_%02d'%(i//b,j//b))
def eteklik(G,p,N,C,grup):
    for q,n,c in ((p[0],N[0],C[0]),(p[-1],N[-1],C[-1]),(p[:,0],N[:,0],C[:,0]),(p[:,-1],N[:,-1],C[:,-1])):
        a=q-[0,7.,0]; m=len(q); i=np.arange(m-1); I=np.concatenate([np.stack([i,i+1,m+i+1,i,m+i+1,m+i],1),np.stack([i,m+i+1,i+1,i,m+i,m+i+1],1)]).reshape(-1); G.ek('arazi',np.concatenate([q,a]),np.concatenate([n,n]),np.concatenate([q,a])[:,[0,2]],I,C=np.concatenate([c,c]),grup=grup)
def arz_h(d,x,z):
    lo,a,nx,nz,H,_=d.arz; u=np.clip((np.asarray(x)-lo[0])/a,0,nx-1.001); v=np.clip((np.asarray(z)-lo[2])/a,0,nz-1.001); i=u.astype(int);j=v.astype(int);fu=u-i;fv=v-j; return (H[j,i]*(1-fu)+H[j,i+1]*fu)*(1-fv)+(H[j+1,i]*(1-fu)+H[j+1,i+1]*fu)*fv
def orman(d,x,z,e): t=d.t; f=fbm(x/95.,z/95.,4,41); return np.clip(ss(.50,.60,f+.16*ss(60,220,e))*ss(4,14,e)*t.get('orman',1.),0,1)
def agaclar(d,yasak):
    rng=np.random.default_rng(7); t=d.t; lo=d.P.min(0)-430; hi=d.P.max(0)+430; a=t.get('agac_ara',6.6); X,Z=np.meshgrid(np.arange(lo[0],hi[0],a),np.arange(lo[2],hi[2],a)); x=(X+rng.uniform(-2.8,2.8,X.shape)).ravel(); z=(Z+rng.uniform(-2.8,2.8,X.shape)).ravel(); o,ds,s=yakin(d,x,z,2); e=ds-np.where(s>0,d.B[1][o],d.B[-1][o]); f=orman(d,x,z,e); u=rng.random(len(x)); sy=t.get('seyrek',1.);
    sey=1-.72*ss(90,190,e); ok=(e>t.get('agac_pay',5.5))&(u<(f*.62*sey+.012*ss(7,20,e))*sy); 
    for (cx,cz,cs,sn,hx,hz) in yasak: rx=(x-cx)*cs+(z-cz)*sn; rz=-(x-cx)*sn+(z-cz)*cs; ok&=~((abs(rx)<hx+4)&(abs(rz)<hz+4))
    if 'deniz' in t: ok&=t['deniz'](x,z)<-t.get('agac_kiyi',32.)
    x,z,e,f=x[ok],z[ok],e[ok],f[ok]; r=rng.random(len(x)); m=fbm(x/60.,z/60.,3,51); tur=np.where(m>t.get('cam_esik',.60),np.where(r<.6,4,5),np.where(r<.36,0,np.where(r<.66,1,np.where(r<.86,2,3)))); tur=np.where((f<.35)&(r>.45)&(tur<4),3,tur); ol=rng.uniform(.78,1.25,len(x))*np.where(e>150,1.25,1.); y=arz_h(d,x,z)-.15-(.35 if t.get('dag') else 0); yon=rng.uniform(0,6.283,len(x)); return np.stack([x,y,z,yon,ol,tur],1).astype(np.float32)
def golge(d,G,ag,M,gunes,piksel=.42):
    """güneşten bakan derinlik haritası -> her köşenin aydınlığı (0..1) ve ağaç altı kararması"""
    g=np.array(gunes,float); g/=np.linalg.norm(g); Mz=K.baz(g,(0,1,0)); lo=d.P.min(0)-130; hi=d.P.max(0)+130; kos=np.array([[x,y,z] for x in (lo[0],hi[0]) for y in (-20,40) for z in (lo[2],hi[2])])@Mz.T; a=kos.min(0);b=kos.max(0); W=int((b[0]-a[0])/piksel);H=int((b[1]-a[1])/piksel); tr=[]
    def ekle(P,U,t):
        p=P@Mz.T; p[...,0]=(p[...,0]-a[0])/piksel; p[...,1]=(p[...,1]-a[1])/piksel; q=(p[...,0].max(1)>0)&(p[...,0].min(1)<W); p=p[q]; tr.append((p.astype(np.float32),np.zeros_like(p,np.float32),U[q].astype(np.float32),p[...,2].astype(np.float32),t,(1,1,1)))
    tex=[Image.open(AG+'yaprak.png').resize((512,256)),Image.open(AG+'cam.png').resize((512,512))]; tid=dict(yaprak=0,cam=1,kabuk=-1)
    for ti,(ad,A) in enumerate(M.items()):
        q=ag[ag[:,5]==ti]; q=q[(q[:,0]>lo[0])&(q[:,0]<hi[0])&(q[:,2]>lo[2])&(q[:,2]<hi[2])]; 
        if not len(q): continue
        c,s_=np.cos(q[:,3]),np.sin(q[:,3])
        for (_,m),P,N,U,I,C in A.al():
            t=I.reshape(-1,3); T=P[t]; w=np.empty((len(q),)+T.shape,np.float32); w[...,0]=(T[None,...,0]*c[:,None,None]+T[None,...,2]*s_[:,None,None])*q[:,4][:,None,None]+q[:,0][:,None,None]; w[...,1]=T[None,...,1]*q[:,4][:,None,None]+q[:,1][:,None,None]; w[...,2]=(-T[None,...,0]*s_[:,None,None]+T[None,...,2]*c[:,None,None])*q[:,4][:,None,None]+q[:,2][:,None,None]; ekle(w.reshape(-1,3,3),np.broadcast_to(U[t],(len(q),)+U[t].shape).reshape(-1,3,2),tid[m])
    for (gr,m),P,N,U,I,C in G.al():
        if m in ('yol','kenar','bordur','iz','tel','bayrak') or (m=='arazi' and not (d.t.get('dag') and str(gr)[0]=='a')): continue
        T=P[I.reshape(-1,3)]; ekle(T.reshape(-1,3,3),np.zeros(T.shape[:2]+(2,)),-1)
    r=K.ras(tr,tex,W,H,1); dep=np.where(r[...,7]>0,r[...,6],-1e9); d.gh=(Mz,a,piksel,W,H,dep); return d
def isik(d,P,N,yari=1.1,orn=14):
    Mz,a,px,W,H,dep=d.gh; rng=np.random.default_rng(3); p=P@Mz.T; u=(p[:,0]-a[0])/px; v=(p[:,1]-a[1])/px; S=np.zeros(len(P)); 
    for i in range(orn): an=i*2.4; rr=yari/px*np.sqrt((i+.5)/orn); x=np.clip((u+np.cos(an)*rr).astype(int),0,W-1); y=np.clip((v+np.sin(an)*rr).astype(int),0,H-1); S+=(dep[y,x]<p[:,2]+.45+rr*px*.4)
    ic=(u>0)&(u<W)&(v>0)&(v<H); return np.where(ic,S/orn,1.)
def glb(d,G,yol,isikli=True):
    W=glt.W(); mats=sorted({m for (_,m),*_ in G.al()}); W.j['materials']=[dict(name=m) for m in mats]; top=0
    for (gr,m),P,N,U,I,C in sorted(G.al(),key=lambda x:(str(x[0][0]),x[0][1])):
        if isikli and m not in ('iz','uzak'): C=C.copy(); C[:,3]=isik(d,P,N)
        W.j['meshes'].append(dict(name=f'{m}_{gr}',primitives=[W.prim(P,N,U,I,mats.index(m),C=C)])); W.j['nodes'].append(dict(name=f'{m}_{gr}'.replace(', ','_').replace('(','').replace(')',''),mesh=len(W.j['meshes'])-1)); W.j['scenes'][0]['nodes'].append(len(W.j['nodes'])-1); top+=len(I)//3
    W.save(yol); return top
def carpisma(d):
    """duvar çizgileri: her örnekte sol/sağ bariyer noktası"""
    o={}
    for s in (-1,1): q=d.P+d.R*(s*d.B[s])[:,None]; o[s]=q
    return o
b64=lambda a: base64.b64encode(np.asarray(a,np.float32).tobytes()).decode()
