"""Şehir, kıyı, liman ve havalimanı parçaları"""
import numpy as np
from yapi import *; from gur import ss,fbm; import esya as E
from esya import GRI,KOYU,BEYAZ,KIRMIZI,PU
CEPHE=[('cephe0',19.,19.8,6),('cephe1',19.,19.8,6),('cephe2',38.,40.,12),('cephe3',28.,28.,8),('cephe4',30.,36.,10),('cephe5',38.,40.,12)] # ad, döşeme en, boy, kat
def don(x): x=np.array(x,float); x[1]=0; return x/np.linalg.norm(x)
def bina(G,c,on,w,dp,h,tip,r,dukkan=True,facade_tint=None):
    """c taban orta, on: cephenin baktığı yön"""
    on=don(on); x=np.cross((0,1,0),on); ad,tw,th,nk=CEPHE[tip]; kat=th/nk; alt=4.4 if dukkan else 0.; k=max(2,round((h-alt)/kat)); H=k*kat; y0=alt; M=lambda u,y,v: yer(c+x*u+on*v+[0,y,0],x)
    for d_,g,o in ((on,w,dp/2),(-on,w,dp/2),(x,dp,w/2),(-x,dp,w/2)):
        X=np.cross((0,1,0),d_); p=c+d_*o+[0,y0,0]; n=max(1,round(g/(tw/6)))*(tw/6)/tw; o0=r.integers(6)/6; v0=r.integers(nk)/nk; P,N,U,I=dort(p-X*g/2,p+X*g/2,p+X*g/2+[0,H,0],p-X*g/2+[0,H,0],(o0,v0+H/th),(o0+n,v0+H/th),(o0+n,v0),(o0,v0)); G.ek(ad,P,N,U,I,C=facade_tint,yer=c)
    cr=[(.55,.53,.49,1),(.42,.42,.43,1),(.62,.62,.62,1),(.30,.29,.28,1)][r.integers(4)]
    if dukkan:
        G.ek('cambina',*kutu(M(0,alt/2,0),(w/2-.25,alt/2,dp/2-.25),yuz='xXzZ'),yer=c); n=max(2,int(w/6))
        for j in range(n+1): G.ek('renk',*kutu(M(-w/2+j*w/n,alt/2,dp/2-.1),(.28,alt/2,.28),yuz='xXZ'),C=cr,yer=c)
        G.ek('renk',*kutu(M(0,alt-.25,0),(w/2+.12,.3,dp/2+.12)),C=cr,yer=c)
        for j in range(n):
            if r.random()<.5: a=M(-w/2+(j+.5)*w/n,3.1,dp/2+.75); a[:3,:3]=a[:3,:3]@np.array([[1,0,0],[0,.93,-.36],[0,.36,.93]]); G.ek('renk',*kutu(a,(w/n/2-.4,.04,.85)),C=[(.42,.03,.03,1),(.03,.16,.09,1),(.55,.33,.05,1),(.05,.09,.25,1),(.6,.58,.5,1)][r.integers(5)],yer=c)
    T=y0+H; G.ek('renk',*kutu(M(0,T+.35,0),(w/2+.18,.45,dp/2+.18)),C=cr,yer=c)
    for j in range(r.integers(1,4)): bx=r.uniform(1.2,3.2); G.ek('renk',*kutu(M(r.uniform(-.32,.32)*w,T+.8+bx*.4,r.uniform(-.28,.28)*dp),(bx,bx*.45,r.uniform(1,2.6)),yuz='xXzZY'),C=(.38,.39,.40,1),yer=c)
class Dolu:
    """yerleşmiş dikdörtgenler: çakışma ve piste yakınlık denetimi"""
    def __init__(s,d): s.d=d; s.L=[]
    def nok(s,c,on,w,dp,n=5):
        on=don(on); x=np.cross((0,1,0),on); a=np.linspace(-.5,.5,n); return np.array([c+x*u*w+on*v*dp for u in a for v in a])
    def uygun(s,c,on,w,dp,pay=5.):
        from dunya import yakin
        q=s.nok(c,on,w,dp); o,ds,sd=yakin(s.d,q[:,0],q[:,2],2); B=np.where(sd>0,s.d.B[1][o],s.d.B[-1][o])
        if (ds-B).min()<pay: return False
        R=np.hypot(w,dp)/2
        for (c2,on2,w2,d2,R2) in s.L:
            if np.hypot(*(c-c2)[[0,2]])<R+R2:
                x2=np.cross((0,1,0),on2); e=q-c2
                if ((abs(e@x2)<w2/2+1.5)&(abs(e@on2)<d2/2+1.5)).any(): return False
                q2=s.nok(c2,on2,w2,d2); x=np.cross((0,1,0),don(on)); e=q2-c
                if ((abs(e@x)<w/2+1.5)&(abs(e@don(on))<dp/2+1.5)).any(): return False
        return True
    def koy(s,c,on,w,dp): s.L.append((np.array(c,float),don(on),w,dp,np.hypot(w,dp)/2))
def tribun_ekle(D,yas):
    for (cx,cz,cs,sn,hx,hz) in yas: D.koy((cx,0,cz),(-sn,0,cs),2*hx,2*hz)
def sokak(d,G,D,r,e0=9.,h=(16,34),tipler=(0,1,2,3,5),atla=()):
    """yol boyu ön sıra binalar"""
    from dunya import arz_h
    for s in (-1,1):
        i=0
        while i<d.n:
            w=r.uniform(17,34); m=int(w/2/d.ds)+1; dp=r.uniform(15,22); j=(i+m)%d.n
            if any(a<=i<b and t==s for a,b,t in atla): i+=6; continue
            p=d.P[j]+d.R[j]*s*(max(d.B[s][(j+k)%d.n] for k in range(-m,m,3))+e0+dp/2); on=-d.R[j]*s; p[1]=arz_h(d,p[0],p[2])-.15
            if D.uygun(p,on,w,dp,e0-2.5): bina(G,p,on,w,dp,r.uniform(*h),int(r.choice(tipler)),r); D.koy(p,on,w,dp); i+=2*m+int(r.uniform(1,4))
            else: i+=5
def dolgu(d,G,D,r,ara=40.,pay=330.,yuk=(26,120),en_yakin=38.,sey=.8,mer=None):
    """arkadaki şehir: ızgara üstünde yükselen bloklar"""
    from dunya import yakin,arz_h
    lo=d.P.min(0)-pay; hi=d.P.max(0)+pay; n=0
    for x in np.arange(lo[0],hi[0],ara):
        for z in np.arange(lo[2],hi[2],ara):
            if r.random()>sey: continue
            c=np.array([x+r.uniform(-4,4),0,z+r.uniform(-4,4)]); o,ds,sd=yakin(d,c[[0]],c[[2]],4); w,dp=r.uniform(20,30,2)
            if ds[0]<en_yakin or ds[0]>pay: continue
            on=(0,0,1) if r.random()<.5 else (1,0,0)
            if not D.uygun(c,on,w,dp,14): continue
            c[1]=arz_h(d,c[0],c[2])-.3; t=ss(40,240,ds[0]); hh=yuk[0]+(yuk[1]-yuk[0])*r.random()**2.2*(.35+.65*t); bina(G,c,on,w,dp,hh,int(r.choice([2,3,4,4,5,1])),r,dukkan=False); D.koy(c,on,w,dp); n+=1
    return n
def lambalar(d,G,s,a,b,adim=15,e=.9,h=8.5):
    for i in range(a,b,adim):
        p=E.zem(d,i,s,e); v=-d.R[i%d.n]*s; G.ek('renk',*silindir(p-[0,1,0],p+[0,h,0],.09,.06,6),C=KOYU); G.ek('renk',*silindir(p+[0,h,0],p+[0,h+.5,0]+v*2.2,.05,.04,5),C=KOYU); G.ek('renk',*kutu(yer(p+[0,h+.5,0]+v*2.6,v),(.5,.06,.16)),C=(.75,.76,.78,1))
def sira_agac(d,L,s,a,b,adim=7,e=4.,tur=2,ol=(.7,.95),r=None):
    from dunya import arz_h
    for i in range(a,b,adim): p=E.zem(d,i,s,e); L.append((p[0],arz_h(d,p[0],p[2])-.1,p[2],r.uniform(0,6.28),r.uniform(*ol),tur))
def ev(G,c,on,r,w=11.,dp=9.,kat=2):
    """beyaz badanalı, kiremit çatılı sahil evi"""
    on=don(on); x=np.cross((0,1,0),on); H=3.1*kat; M=lambda u,y,v: yer(c+x*u+on*v+[0,y,0],x); D=[(.80,.78,.72,1),(.82,.72,.58,1),(.78,.80,.80,1),(.80,.62,.50,1)][r.integers(4)]; G.ek('renk',*kutu(M(0,H/2-1,0),(w/2,H/2+1,dp/2),yuz='xXzZ'),C=D,yer=c); K=(.42,.13,.06,1)
    a=c+[0,H,0]; k=[a-x*(w/2+.6)-on*(dp/2+.6),a+x*(w/2+.6)-on*(dp/2+.6),a+x*(w/2+.6)+on*(dp/2+.6),a-x*(w/2+.6)+on*(dp/2+.6)]; t0,t1=a-x*(w/2-dp/2.2)+[0,2.3,0],a+x*(w/2-dp/2.2)+[0,2.3,0]
    for q in ((k[3],k[2],t1,t0),(k[1],k[0],t0,t1)): G.ek('renk',*dort(*q),C=K,yer=c)
    for q in ((k[2],k[1],t1),(k[0],k[3],t0)): n=np.cross(q[1]-q[0],q[2]-q[0]); G.ek('renk',q,np.tile(n/np.linalg.norm(n),(3,1)),np.zeros((3,2)),[0,1,2],C=K,yer=c)
    for f in range(kat):
        for u in np.linspace(-w/2+1.6,w/2-1.6,3):
            for sg in (1,-1): G.ek('cambina',*kutu(M(u,1.55+3.1*f,sg*dp/2),(.62,.8,.03),yuz='zZ'),yer=c); [G.ek('renk',*kutu(M(u+t*.95,1.55+3.1*f,sg*(dp/2+.03)),(.28,.82,.04)),C=(.05,.17,.28,1) if D[2]>.7 else (.12,.22,.12,1),yer=c) for t in (-1,1)]
    G.ek('renk',*kutu(M(0,3.05,dp/2+.8),(w/2-.6,.09,.85)),C=(.7,.69,.66,1),yer=c)
def deniz(d,G,ic,y=0.,yari=2600.,ad=48):
    """su ızgarası: ic(x,z) kıyıya uzaklık (m, + açık deniz)"""
    c=(d.P.min(0)+d.P.max(0))/2; u=np.linspace(-1,1,ad*2+1); u=np.sign(u)*np.abs(u)**2.2*yari; X,Z=np.meshgrid(c[0]+u,c[2]+u); f=ic(X,Z); C=np.stack([ss(0,60,f),0*f,0*f,0*f+1],-1); from dunya import izgara; P=np.stack([X,0*X+y,Z],-1); 
    m=ad*2+1; a=np.arange(m*m).reshape(m,m); q=np.stack([a[:-1,:-1],a[1:,:-1],a[1:,1:],a[:-1,:-1],a[1:,1:],a[:-1,1:]],-1); tut=(f[:-1,:-1]>-140)|(f[1:,1:]>-140); q=q[tut].reshape(-1); P=P.reshape(-1,3); G.ek('su',P,np.tile([0,1.,0],(len(P),1)),P[:,[0,2]],q,C=C.reshape(-1,4),grup='su')
# --- liman ---
KON=[(.45,.05,.04,1),(.04,.14,.32,1),(.05,.26,.15,1),(.52,.27,.03,1),(.46,.47,.48,1),(.24,.12,.07,1),(.05,.28,.36,1)]
def konteyner(G,c,x,renk,uz=6.05,yc=None):
    """12,2 x 2,6 x 2,44 m oluklu kutu; atlas: yan (0-.75) kapı (.75-1)"""
    x=don(x); M=yer(c+[0,1.3,0],x); X,Z=M[:3,0],M[:3,2]
    for n_,g,o,u0,u1 in ((Z,uz*2,1.22,0,.75),(-Z,uz*2,1.22,0,.75),(X,2.44,uz,.75,1.),(-X,2.44,uz,.75,1.)):
        t=np.cross((0,1,0),n_); p=c+n_*o; P,N,U,I=dort(p-t*g/2,p+t*g/2,p+t*g/2+[0,2.6,0],p-t*g/2+[0,2.6,0],(u0,1),(u1,1),(u1,0),(u0,0)); G.ek('konteyner',P,N,U,I,C=renk,yer=yc)
    P,N,U,I=dort(c+[0,2.6,0]-X*uz+Z*1.22,c+[0,2.6,0]+X*uz+Z*1.22,c+[0,2.6,0]+X*uz-Z*1.22,c+[0,2.6,0]-X*uz-Z*1.22,(0,1),(.75,1),(.75,0),(0,0)); G.ek('konteyner',P,N,U,I,C=renk,yer=yc)
def blok(G,c,x,nx,nz,r,kat=4,D=None):
    x=don(x); z=np.cross(x,(0,1,0))
    for i in range(nx):
        for j in range(nz):
            for k in range(int(r.integers(1,kat+1))): konteyner(G,c+x*((i-(nx-1)/2)*12.7)+z*((j-(nz-1)/2)*2.75)+[0,2.6*k,0],x*(1 if r.random()<.5 else -1),KON[r.integers(len(KON))],yc=c)
def vinc(G,c,x,z,renk=(.62,.16,.02,1),h=34.,kol=46.):
    """rıhtım vinci: x ray yönü, z denize"""
    x=don(x);z=don(z); K=lambda a,b,w: G.ek('renk',*kutu(np.array(_kiris(a,b)),(np.linalg.norm(np.subtract(b,a))/2,w,w)),C=renk,yer=c)
    q=lambda u,v,y: c+x*u+z*v+np.array([0,y,0])
    for u in (-9,9):
        for v in (-8,8): K(q(u,v,0),q(u*.8,v,h),.75)
        K(q(u,-8,11),q(u,8,11),.6); K(q(u*.8,-8,h),q(u*.8,8,h),.7); K(q(u*.9,-8,11),q(u*.8,8,h),.35)
        K(q(u*.35,-26,h+1),q(u*.35,kol,h+1),.8); K(q(0,0,h+17),q(u*.35,kol*.8,h+1.5),.18); K(q(0,0,h+17),q(u*.35,-24,h+1.5),.18); K(q(u*.8,0,h),q(0,0,h+17),.4)
    for v in (-8,8): K(q(-9,v,11),q(9,v,11),.6); K(q(-7.2,v,h),q(7.2,v,h),.7)
    G.ek('renk',*kutu(yer(q(0,-16,h+3.2),x),(4.2,2.2,5)),C=(.7,.71,.72,1),yer=c); G.ek('renk',*kutu(yer(q(0,14,h-2.2),x),(1.3,1.3,1.6)),C=(.75,.76,.78,1),yer=c)
def _kiris(a,b):
    a=np.array(a,float);b=np.array(b,float); x=(b-a)/np.linalg.norm(b-a); y=np.array([0,1.,0]) if abs(x[1])<.95 else np.array([1.,0,0]); return yer((a+b)/2,x,y)
def gemi(G,c,x,r,L=190.,W=28.,H=13.):
    x=don(x); z=np.cross(x,(0,1,0)); t=np.linspace(-1,1,25); en=W/2*np.clip(np.minimum(1,(1-t)/.28),0,1)**.55*np.clip(np.minimum(1,(1.02+t)/.10),.72,1); 
    for sg in (-1,1):
        A=c+np.outer(t*L/2,x)*[1,0,1]+np.outer(en*.86*sg,z)-[0,1,0]; B=c+np.outer(t*L/2+ss(.6,1,t)*6,x)+np.outer(en*sg,z)+np.outer(H+4*ss(.7,1,t),(0,1,0)); mid=A*(1-.28)+B*.28
        for a,b,C in ((A,mid,(.30,.04,.03,1)),(mid,B,(.03,.05,.09,1))):
            P,N,U,I=serit(a,b,0,1,t*10); 
            if (N@(z*sg)).sum()<0: P,N,U,I=serit(a,b,0,1,t*10,True)
            G.ek('renk',P,N,U,I,C=C,yer=c)
        if sg<0: S0=B
    P,N,U,I=serit(S0,B,0,1,t*10); 
    if N[:,1].sum()<0: P,N,U,I=serit(S0,B,0,1,t*10,True)
    G.ek('renk',P-[0,.6,0],N,U,I,C=(.28,.10,.06,1),yer=c)
    for i in range(9):
        for j in range(int(W/2.75)-1):
            for k in range(int(r.integers(2,6))): konteyner(G,c+x*(-L*.24+i*13.4)+z*((j-(W/2.75-2)/2)*2.75)+[0,H-.6+2.6*k,0],x,KON[r.integers(7)],yc=c)
    u=c-x*L*.38; G.ek('renk',*kutu(yer(u+[0,H+10,0],x),(6,10.5,W*.42)),C=(.78,.79,.80,1),yer=c); G.ek('cambina',*kutu(yer(u+[0,H+18.6,0],x),(6.05,.9,W*.42+.05),yuz='xXzZ'),yer=c); G.ek('renk',*kutu(yer(u+[0,H+21,0],x),(5,.3,W*.5)),C=(.78,.79,.80,1),yer=c); G.ek('renk',*kutu(yer(u-x*9+[0,H+12,0],x),(2.2,8,3)),C=(.42,.05,.04,1),yer=c)
def ambar(G,c,on,w,dp,h,renk):
    """oluklu saç depo, beşik çatı"""
    on=don(on); x=np.cross((0,1,0),on); 
    for d_,g,o in ((on,w,dp/2),(-on,w,dp/2),(x,dp,w/2),(-x,dp,w/2)):
        X=np.cross((0,1,0),d_); p=c+d_*o; P,N,U,I=dort(p-X*g/2-[0,1,0],p+X*g/2-[0,1,0],p+X*g/2+[0,h,0],p-X*g/2+[0,h,0],(0,h/2.6),(g/12*.75,h/2.6),(g/12*.75,0),(0,0)); G.ek('sac',P,N,U,I,C=renk,yer=c)
    a=[c+x*u*(w/2+.5)+on*v*(dp/2+.5)+[0,h,0] for u,v in ((-1,1),(1,1),(1,-1),(-1,-1))]; t0,t1=c-x*(w/2+.5)+[0,h+dp*.13,0],c+x*(w/2+.5)+[0,h+dp*.13,0]; Cc=(.50,.51,.53,1)
    for q in ((a[0],a[1],t1,t0),(a[2],a[3],t0,t1)): P,N,U,I=dort(*q,(0,dp/10),(w/12*.75,dp/10),(w/12*.75,0),(0,0)); G.ek('sac',P,N,U,I,C=Cc,yer=c)
    for q in ((a[1],a[2],t1),(a[3],a[0],t0)): n=np.cross(q[1]-q[0],q[2]-q[0]); G.ek('renk',q,np.tile(n/np.linalg.norm(n),(3,1)),np.zeros((3,2)),[0,1,2],C=renk,yer=c)
    n=int(w/9)
    for j in range(n): u=-w/2+(j+.5)*w/n; G.ek('renk',*kutu(yer(c+x*u+on*(dp/2+.03)+[0,2.3,0],x),(1.9,2.3,.05)),C=(.60,.61,.62,1),yer=c)
def ucak(G,c,x,ol=1.,kuyruk=(.05,.13,.32,1)):
    """uydurma yolcu uçağı (38 m): gövde, kanat, motor, kuyruk"""
    x=don(x); z=np.cross(x,(0,1,0)); t=np.array([-19,-18,-15,-11,-6,0,8,13,16,17.6,18.6,19]); R=np.array([.15,.7,1.3,1.75,1.98,1.98,1.98,1.98,1.75,1.25,.62,.1]); yc=np.array([1.5,1.25,.75,.3,0,0,0,0,-.08,-.22,-.36,-.42]); an=np.linspace(0,2*np.pi,17); q=lambda a,b,y: c+(x*a+z*b+np.array([0,y,0]))*ol
    V=np.array([[q(t[i],R[i]*np.sin(a),3.6+yc[i]+R[i]*np.cos(a)) for a in an] for i in range(len(t))]); from dunya import izgara
    h,w=V.shape[:2]; a=np.arange(h*w).reshape(h,w); I=np.stack([a[:-1,:-1],a[1:,1:],a[1:,:-1],a[:-1,:-1],a[:-1,1:],a[1:,1:]],-1).reshape(-1); N=np.array([[z*np.sin(b)+np.array([0,np.cos(b),0]) for b in an] for i in range(h)]).reshape(-1,3); P=V.reshape(-1,3); f=np.cross(P[I[1]]-P[I[0]],P[I[2]]-P[I[0]]); I=I if f@N[I[0]]>0 else I.reshape(-1,3)[:,::-1].reshape(-1); G.ek('renk',P,N,np.zeros((len(P),2)),I,C=(.80,.81,.82,1),yer=c)
    for sg in (-1,1):
        for k in range(-13,15): 
            if abs(k)==1: continue
            G.ek('renk',*kutu(yer(q(k*.98,sg*1.975,3.95),x),(.14*ol,.2*ol,.03*ol),yuz='zZ'),C=(.03,.04,.05,1),yer=c)
        def kanat(k0,k1,kal,C):
            (a0,b0,y0,w0),(a1,b1,y1,w1)=k0,k1; K=[q(a0,b0*sg,y0),q(a0-w0,b0*sg,y0),q(a1-w1,b1*sg,y1),q(a1,b1*sg,y1)]
            for s2 in (1,-1):
                P=[p+np.array([0,s2*kal*ol*(1 if i<2 else .4),0]) for i,p in enumerate(K)]; P,N,U,I=dort(*P); 
                if N[0,1]*s2<0: P,N,U,I=dort(P[3],P[2],P[1],P[0])
                G.ek('renk',P,N,U,I,C=C,yer=c)
        kanat((4.5,1.6,2.6,7.),(-4.,17.,3.9,1.7),.32,(.62,.63,.65,1)); kanat((-13.5,.6,4.6,3.6),(-17.,6.4,5.1,1.5),.14,(.70,.71,.73,1))
        G.ek('renk',*silindir(q(4.2,sg*5.6,1.55),q(.2,sg*5.6,1.6),1.05*ol,.72*ol,14),C=(.72,.73,.75,1),yer=c); G.ek('renk',*silindir(q(4.25,sg*5.6,1.55),q(4.0,sg*5.6,1.55),.02,.92*ol,14),C=(.03,.03,.035,1),yer=c); G.ek('renk',*kutu(yer(q(1.6,sg*5.6,2.6),x),(1.6*ol,.5*ol,.1*ol)),C=(.6,.61,.63,1),yer=c)
        for a_ in (-1.5,): G.ek('renk',*silindir(q(a_,sg*2.6,0),q(a_,sg*2.6,2.4),.12*ol,.12*ol,6),C=GRI,yer=c); G.ek('renk',*silindir(q(a_,sg*2.3,.55),q(a_,sg*2.9,.55),.55*ol,.55*ol,10),C=KOYU,yer=c)
        P,N,U,I=dort(q(-12.5,sg*.12,5.3),q(-18.2,sg*.12,5.4),q(-19.6,sg*.05,11.2),q(-17.2,sg*.05,11.2)); 
        if N[0]@z*sg<0: P,N,U,I=dort(P[3],P[2],P[1],P[0])
        G.ek('renk',P,N,U,I,C=kuyruk,yer=c)
        G.ek('renk',*kutu(yer(q(17.2,sg*.62,4.25),x),(.55*ol,.28*ol,.62*ol)),C=(.02,.025,.03,1),yer=c)
    G.ek('renk',*silindir(q(13.6,0,0),q(13.6,0,2),.1*ol,.1*ol,6),C=GRI,yer=c); G.ek('renk',*silindir(q(13.6,-.35,.4),q(13.6,.35,.4),.4*ol,.4*ol,10),C=KOYU,yer=c)
def kule(G,c,h=34.):
    G.ek('beton',*silindir(c-[0,1,0],c+[0,h,0],3.4,2.6,14),yer=c); G.ek('renk',*silindir(c+[0,h,0],c+[0,h+2.4,0],2.6,6.2,14),C=(.70,.71,.72,1),yer=c); G.ek('cambina',*silindir(c+[0,h+2.4,0],c+[0,h+6.4,0],6.0,6.9,14),yer=c); G.ek('renk',*silindir(c+[0,h+6.4,0],c+[0,h+7.4,0],7.3,6.6,14),C=(.72,.73,.74,1),yer=c); G.ek('renk',*silindir(c+[0,h+7.4,0],c+[0,h+13,0],.12,.05,5),C=KIRMIZI,yer=c)
def hangar(G,c,on,w=52.,dp=46.,h=15.,renk=(.55,.57,.60,1)):
    """kemer çatılı uçak hangarı"""
    on=don(on); x=np.cross((0,1,0),on); a=np.linspace(0,np.pi,15); X=np.cos(a)*w/2; Y=2.5+np.sin(a)*(h-2.5); A=np.array([c+x*u+on*dp/2+[0,y,0] for u,y in zip(X,Y)]); B=A-on*dp; P,N,U,I=serit(A,B,0,dp/12*.75,np.linspace(0,1,15)*w*1.3/2.6); 
    if N[7,1]<0: P,N,U,I=serit(A,B,0,dp/12*.75,np.linspace(0,1,15)*w*1.3/2.6,True)
    G.ek('sac',P,N,U,I,C=renk,yer=c)
    for f,q in ((on,A),(-on,B)):
        m=c+f*dp/2; 
        for i in range(14):
            T=[m+[0,0,0],q[i],q[i+1]]; n=np.cross(T[1]-T[0],T[2]-T[0]); T=T if n@f>0 else T[::-1]; G.ek('renk',T,np.tile(f,(3,1)),np.zeros((3,2)),[0,1,2],C=renk,yer=c)
        G.ek('renk',*kutu(yer(m+f*.05+[0,h*.36,0],x),(w*.36,h*.36,.08)),C=(.32,.34,.37,1),yer=c)
        for j in range(-3,4): G.ek('renk',*kutu(yer(m+f*.14+x*j*w*.1+[0,h*.36,0],x),(.12,h*.36,.08)),C=(.5,.52,.55,1),yer=c)
    for sg in (-1,1): G.ek('renk',*kutu(yer(c+x*sg*w/2+[0,.8,0],x),(.2,1.9,dp/2)),C=renk,yer=c)
def terminal(G,c,on,w=170.,dp=34.,h=15.):
    on=don(on); x=np.cross((0,1,0),on); M=lambda u,y,v: yer(c+x*u+on*v+[0,y,0],x); G.ek('cambina',*kutu(M(0,h/2,0),(w/2,h/2,dp/2),yuz='xXzZ'),yer=c); n=int(w/7)
    for j in range(n+1): G.ek('renk',*kutu(M(-w/2+j*w/n,h/2,dp/2+.12),(.16,h/2,.2)),C=(.80,.81,.82,1),yer=c)
    for y in (.4,5.4,10.2): G.ek('renk',*kutu(M(0,y,0),(w/2+.25,.32,dp/2+.25)),C=(.78,.79,.80,1),yer=c)
    a=np.linspace(-1,1,21); A=np.array([c+x*0+on*(dp/2+7)+x*(u*(w/2+5))+[0,h+1+2.6*np.cos(u*np.pi*1.5)*.5+1.2,0] for u in a]); B=A-on*(dp+12); P,N,U,I=serit(A,B,0,1,a*10); 
    if N[:,1].sum()<0: P,N,U,I=serit(A,B,0,1,a*10,True)
    G.ek('renk',P,N,U,I,C=(.78,.79,.80,1),yer=c); G.ek('renk',P-[0,.7,0],-N,U,I.reshape(-1,3)[:,::-1].reshape(-1),C=(.55,.56,.57,1),yer=c); P2,N2,U2,I2=serit(A,A-[0,.7,0],0,1,a*10); G.ek('renk',P2,np.tile(on,(len(P2),1)),U2,np.concatenate([I2,I2.reshape(-1,3)[:,::-1].reshape(-1)]),C=(.78,.79,.80,1),yer=c)
