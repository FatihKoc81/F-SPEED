"""Pist eşyası: bariyer, lastik duvarı, pano, tribün, bina, kemer, bayrak, direk, iz"""
import numpy as np
from yapi import *; from gur import ss,dalga2,genislet
RK=lambda r,g,b: (r,g,b,1)
GRI=RK(.32,.33,.35); KOYU=RK(.035,.037,.042); BEYAZ=RK(.72,.73,.74); KIRMIZI=RK(.52,.02,.025); TURUNCU=RK(.75,.17,.01); LACI=RK(.02,.05,.18)
PU=lambda k: ((k%2)*.5,(k//2)*.25,(k%2)*.5+.5,(k//2)*.25+.25)
def nk(d,i,s,yan,h=0.): i=int(i)%d.n; return d.P[i]+d.R[i]*(s*yan)+np.array([0,h,0])
def zem(d,i,s,e): 
    """bariyerden e metre dışarıda arazi noktası"""
    from dunya import arz_h; i=int(i)%d.n; p=d.P[i]+d.R[i]*(s*(d.B[s][i]+e)); p[1]=arz_h(d,p[0],p[2]); return p
def kenar_y(d,s): return d.P_yum*0+d.P[:,1]-.06-.0175*np.maximum(np.minimum(d.B[s]-d.hw,40)-4,0)-.06
def bariyer(d,G,atla=()):
    n=d.n; pr=np.array([(0,.36),(.045,.40),(.045,.46),(0,.505),(.045,.55),(.045,.61),(0,.65)]); 
    for s in (-1,1):
        y=kenar_y(d,s); var=np.ones(n,bool)
        for a,b,t in atla:
            if t==s: var[np.arange(a,b)%n]=False
        B0=d.P+d.R*(s*(d.B[s]+.05))[:,None]; B0[:,1]=y
        for c in range(0,n,80):
            q=np.arange(c,min(c+80,n)+1); i=q%n
            if not var[i].any(): continue
            for kat in (0,.36):
                X=B0[i][:,None]-d.R[i][:,None]*(s*pr[:,0])[None,:,None]+np.array([0,1.,0])*pr[:,1][None,:,None]; X[...,1]+=kat; X=np.where(var[i][:,None,None],X,B0[i][:,None]-[0,1.5,0]); from dunya import izgara
                h,w=X.shape[:2]; a=np.arange(h*w).reshape(h,w); I=np.stack([a[:-1,:-1],a[1:,1:],a[1:,:-1],a[:-1,:-1],a[:-1,1:],a[1:,1:]],-1).reshape(-1,3); P=X.reshape(-1,3); f=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); N=np.zeros_like(P); 
                for k in range(3): np.add.at(N,I[:,k],f)
                if (N*np.repeat(-d.R[i]*s,w,0)).sum()<0: N=-N; I=I[:,::-1]
                N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9; U=np.stack([np.tile(pr[:,1],h)*2,np.repeat((q-c)*d.ds/2,w)],1); G.ek('celik',P,N,U,I,grup='b%03d'%(c//80))
            for j in range(0,len(q)-1,2):
                k=i[j]
                if var[k]: M=yer(B0[k]+d.R[k]*s*.10+[0,.45,0],d.T[k]); G.ek('renk',*kutu(M,(.05,.62,.07),yuz='xXzZY'),C=GRI,grup='b%03d'%(c//80))
def beton(d,G,a,b,s,h=1.05):
    y=kenar_y(d,s); 
    for c in range(a,b,40):
        i=np.arange(c,min(c+41,b+1))%d.n; T=d.P[i]+d.R[i]*(s*d.B[s][i])[:,None]; T[:,1]=y[i]-.05; v=np.arange(len(i))*d.ds/2; D=d.R[i]*s
        for A,Bb,u0,u1 in ((T,T+[0,h,0],0,h/2),(T+[0,h,0],T+[0,h,0]+D*.3,h/2,h/2+.15),(T+[0,h,0]+D*.3,T+D*.3-[0,.5,0],h/2+.15,1)):
            P,N,U,I=serit(A,Bb,u0,u1,v); 
            hed=(-D if A is T else D*.01+[0,1,0]); hed=np.concatenate([hed,hed]) if A is not T+D else hed
            if (N*hed).sum()<0: P,N,U,I=serit(A,Bb,u0,u1,v,True)
            G.ek('beton',P,N,U,I)
def lastik_duvar(d,G,s,maske):
    y=kenar_y(d,s); m=genislet(maske.astype(float),2)>.5; n=d.n; i=0; bas=np.where(m&~np.roll(m,1))[0]
    for a in bas:
        b=a
        while m[(b+1)%n]: b+=1
        if b-a<4: continue
        for c in range(a,b,10):
            q=np.arange(c,min(c+11,b+1)); i=q%n; T=d.P[i]+d.R[i]*(s*(d.B[s][i]-1.15))[:,None]; T[:,1]=y[i]; D=d.R[i]*s; v=(q-a)*d.ds/1.3; h=1.0
            for t in range(0,len(q)-1,2):
                e=min(t+3,len(q)); sl=slice(t,e); C=[RK(.42,.03,.03),RK(.62,.62,.62)][((c-a)//2+t//2)%2]; 
                for A,Bb,u in ((T,T+[0,h,0],(0,1)),(T+[0,h,0],T+[0,h,0]+D*.9,(0,.62))):
                    P,N,U,I=serit(A[sl],Bb[sl],u[0],u[1],v[sl]); 
                    if ((N*np.concatenate([-D[sl]+[0,.5,0]]*2)).sum())<0: P,N,U,I=serit(A[sl],Bb[sl],u[0],u[1],v[sl],True)
                    U=np.stack([U[:,1],1-U[:,0]],1); G.ek('lastik',P,N,U,I,C=C)
def pano_dizi(d,G,s,a,b,adim=4,e=.75,h0=1.15,h=1.15,ras=0):
    y=kenar_y(d,s)
    for j,c in enumerate(range(a,b-adim+1,adim)):
        p=nk(d,c,s,d.B[s][c%d.n]+e); q=nk(d,c+adim,s,d.B[s][(c+adim)%d.n]+e); p[1]=y[c%d.n]+h0; q[1]=y[(c+adim)%d.n]+h0; p,q=(q,p) if s>0 else (p,q); q=p+(q-p)*.985; u=PU((j//2+ras+(s>0)*3)%8); up=np.array([0,h,0]); P,N,U,I=dort(p,q,q+up,p+up,(u[0],u[3]),(u[2],u[3]),(u[2],u[1]),(u[0],u[1])); G.ek('pano',P,N,U,I)
        P2,N2,U2,I2=dort(q,p,p+up,q+up); G.ek('renk',P2+N2*.03,N2,U2,I2,C=KOYU)
        for w in (p,q): G.ek('renk',*silindir(w-[0,h0+.6,0]-N[0]*.08,w+up-N[0]*.08,.05,.05,5),C=KOYU)
def buyuk_pano(d,G,i,s,e=9,k=0,w=11.,h=4.4,ay=5.):
    p=zem(d,i,s,e); f=-d.T[i%d.n]*.86-d.R[i%d.n]*s*.5; x=np.cross((0,1,0),f); M=yer(p+[0,ay+h/2,0],x); u=PU(k); u=(u[0],u[1]+.0,u[2],u[3]); X,Y,Z=M[:3,0],M[:3,1],M[:3,2]; q=M[:3,3]; P,N,U,I=dort(q-X*w/2-Y*h/2,q+X*w/2-Y*h/2,q+X*w/2+Y*h/2,q-X*w/2+Y*h/2,(u[0],u[3]),(u[2],u[3]),(u[2],u[1]),(u[0],u[1])); G.ek('pano',P+Z*.16,N,U,I); G.ek('renk',*kutu(M,(w/2+.12,h/2+.12,.12)),C=KOYU)
    for t in (-.32,.32): G.ek('renk',*silindir(p+X*w*t-Z*.3-[0,1,0],p+X*w*t-Z*.3+[0,ay+h*.9,0],.2,.17,8),C=GRI)
def tribun(d,G,i0,i1,s,e=5.,kat=11,cati=True,yasak=None,renk=(.05,.10,.30,1)):
    """bariyer dışında, yola bakan basamaklı tribün"""
    a=nk(d,i0,s,d.B[s][i0%d.n]+e); b=nk(d,i1,s,d.B[s][i1%d.n]+e); z0=min(zem(d,(i0*(4-k)+i1*k)//4,s,e+6)[1] for k in range(5)); a[1]=b[1]=z0; L=np.linalg.norm(b-a); x=(b-a)/L; dis=np.cross(x,(0,1,0)); dis*=np.sign((dis*d.R[((i0+i1)//2)%d.n]*s).sum()); on=-dis; x=np.cross((0,1,0),on); c=(a+b)/2; 
    M=lambda u,h,w: yer(c+x*u+dis*w+[0,h,0],x)
    if yasak is not None: yasak.append((c[0]+dis[0]*(kat*.4+1),c[2]+dis[2]*(kat*.4+1),x[0],x[2],L/2+3,kat*.45+4))
    G.ek('beton',*kutu(M(0,.9,.0),(L/2,.95,.12)),yer=c)
    for k in range(kat):
        h=1.4+k*.48; w=1.0+k*.82; G.ek('beton',*kutu(M(0,h-.24,w+.41),(L/2,.24,.43),yuz='YZ'),yer=c); m=int(L/4)
        G.ek('renk',*kutu(M(0,h+.2,w+.62),(L/2,.2,.05),yuz='YZ'),C=renk,yer=c)
        for j in range(m):
            if (j%7==6): continue
            r=(j*7+k*13)%8; q=c+x*(-m*2+4*j+2)+dis*(w+.42)+[0,h-.05,0]; u0=(r%4)/4; v0=(r//4)*.5; P=np.array([q-x*2,q+x*2,q+x*2+[0,1.9,0],q-x*2+[0,1.9,0]]); N=np.tile(on*.6+[0,.8,0],(4,1)); vv=v0+.5*(1-1.9/4); G.ek('seyirci',P,N,[(u0,v0+.5),(u0+.25,v0+.5),(u0+.25,vv),(u0,vv)],[0,1,2,0,2,3],C=(1,.8+.4*((j*5+k)%3)/2,0,1),yer=c)
    W=1+kat*.82; H=1.4+kat*.48
    for t in (-1,1): 
        P=np.array([c+x*t*L/2+dis*1,c+x*t*L/2+dis*(W+.8),c+x*t*L/2+dis*(W+.8)+[0,H+1,0],c+x*t*L/2+dis*1+[0,1.4,0]]); n=x*t; I=[0,1,2,0,2,3] if np.dot(np.cross(P[1]-P[0],P[2]-P[0]),n)>0 else [0,2,1,0,3,2]; G.ek('renk',P,np.tile(n,(4,1)),np.zeros((4,2)),I,C=BEYAZ,yer=c)
    G.ek('renk',*kutu(M(0,H/2+.5,W+.8),(L/2,H/2+1.5,.1)),C=(.45,.47,.5,1),yer=c)
    if cati:
        for t in np.linspace(-.48,.48,max(3,int(L/11))): 
            q=c+x*t*L+dis*(W+.5); G.ek('renk',*silindir(q,q+[0,H+4.4,0],.16,.16,6),C=GRI,yer=c); G.ek('renk',*silindir(q+[0,H+4.4,0],q-dis*(W-.5)+[0,H+5.4,0],.13,.09,5),C=GRI,yer=c)
        MM=yer(c+dis*(W*.5)+[0,H+5.0,0],x,(0,1,0)+dis*.10); G.ek('renk',*kutu(MM,(L/2+.5,.10,W/2+.8)),C=(.70,.72,.74,1),yer=c); 
        q=c-dis*.25+[0,H+4.95,0]; 
        for j in range(int(L/8)): u=PU((j+2)%8); p=q+x*(-L/2+8*j+.2); P,N,U,I=dort(p,p+x*7.6,p+x*7.6+[0,1.2,0],p+[0,1.2,0],(u[0],u[3]),(u[2],u[3]),(u[2],u[1]),(u[0],u[1])); G.ek('pano',P,N,U,I,yer=c)
def pit_bina(d,G,i0,i1,s,e=7.,yasak=None):
    a=nk(d,i0,s,d.B[s][i0]+e); b=nk(d,i1,s,d.B[s][i1]+e); a[1]=b[1]=(a[1]+b[1])/2-.2; L=np.linalg.norm(b-a); x=(b-a)/L; dis=d.R[(i0+i1)//2]*s; dis=dis-x*np.dot(dis,x); dis/=np.linalg.norm(dis); on=-dis; x=np.cross((0,1,0),on); c=(a+b)/2; M=lambda u,h,w: yer(c+x*u+dis*w+[0,h,0],x)
    if yasak is not None: yasak.append((c[0]+dis[0]*7,c[2]+dis[2]*7,x[0],x[2],L/2+4,12))
    ey=lambda m,M_,b,**k: G.ek(m,*kutu(M_,b),yer=c,**k)
    ey('renk',M(0,2.1,8),(L/2,2.1,6),C=(.62,.63,.64,1)); n=int(L/6)
    for j in range(n): u=-L/2+3+j*6; ey('renk',M(u,1.75,1.98),(2.4,1.7,.05),C=[(.42,.02,.02,1),(.05,.05,.06,1),(.6,.6,.62,1)][j%3])
    for k in range(3):
        h=4.2+k*3.3; ey('renk',M(0,h+.18,6.6-k*.0),(L/2+.6,.18,7.6),C=(.80,.81,.82,1)); ey('cam_bina',M(0,h+1.55,7.4),(L/2-.4,1.25,5.6)); ey('renk',M(0,h+.75,-.75),(L/2+.4,.42,.05),C=(.80,.81,.82,1))
        for j in range(n+1): ey('renk',M(-L/2+j*L/n,h+1.6,1.5),(.12,1.6,.12),C=(.75,.76,.78,1))
    ey('renk',M(0,14.3,6.2),(L/2+1.2,.22,8.6),C=(.82,.83,.84,1))
    for j in range(int(L/16)): u=PU((j*3)%8); q=c+x*(-L/2+4+16*j)-dis*2.45+[0,12.1,0]; P,N,U,I=dort(q,q+x*9,q+x*9+[0,1.6,0],q+[0,1.6,0],(u[0],u[3]),(u[2],u[3]),(u[2],u[1]),(u[0],u[1])); G.ek('pano',P,N,U,I,yer=c)
def kemer(d,G,i,k=0,h=6.6,kal=2.0,renk=KOYU):
    i%=d.n; g=max(d.B[1][i],d.B[-1][i])+1.6; c=d.P[i]; M=yer(c+[0,h+kal/2,0],d.R[i]); G.ek('renk',*kutu(M,(g,kal/2,.7)),C=renk); 
    for s in (-1,1): G.ek('renk',*kutu(yer(c+d.R[i]*s*g+[0,h/2+.5,0],d.R[i]),(.7,h/2+1.5,.8)),C=renk)
    for t in (-1,1):
        X=d.R[i]*(1 if t<0 else -1)*1.; f=-d.T[i] if t<0 else d.T[i]; X=np.cross((0,1,0),f); q=c+f*.72+[0,h+.12,0]; w=(kal-.24)*4; m=int((2*g-3)/w); u=PU(k)
        for j in range(m): p=q+X*(-m*w/2+j*w); P,N,U,I=dort(p,p+X*w,p+X*w+[0,kal-.24,0],p+[0,kal-.24,0],(u[0],u[3]),(u[2],u[3]),(u[2],u[1]),(u[0],u[1])); G.ek('pano',P,N,U,I,yer=c)
def bayraklar(d,G,s,a,b,adim=5,renk=KIRMIZI,e=1.6):
    for j,i in enumerate(range(a,b,adim)):
        p=zem(d,i,s,e); X=d.T[i%d.n]; G.ek('renk',*silindir(p-[0,.5,0],p+[0,4.6,0],.035,.02,5),C=BEYAZ); C=renk if j%2 else (.75,.75,.76,1); h=np.linspace(1.2,4.5,6); w=.75*np.sqrt(np.clip(1-((h-2.4)/2.35)**2,0,1))+.02; A=p+np.outer(h,(0,1,0)); Bb=A+X*w[:,None]+d.R[i%d.n]*np.sin(h*1.7+j)[:,None]*.06; P,N,U,I=serit(A,Bb,0,1,h); G.ek('bayrak',P,N,U,I,C=C)
def direkler(d,G,s,a,b,adim=22,e=4.,h=16):
    for i in range(a,b,adim):
        p=zem(d,i,s,e); G.ek('renk',*silindir(p-[0,1,0],p+[0,h,0],.24,.13,8),C=GRI); M=yer(p+[0,h,0]-d.R[i%d.n]*s*.4,d.T[i%d.n]); G.ek('renk',*kutu(M,(1.5,.55,.12)),C=KOYU); 
        for t in (-1,0,1): G.ek('renk',*kutu(yer(p+[0,h,0]-d.R[i%d.n]*s*.58+d.T[i%d.n]*t*.95,d.T[i%d.n]),(.36,.36,.05)),C=(.9,.9,.88,1))
def tel_orgu(d,G,s,a,b,h=3.2,e=.35):
    y=kenar_y(d,s)
    for c in range(a,b,20):
        i=np.arange(c,min(c+21,b+1))%d.n; T=d.P[i]+d.R[i]*(s*(d.B[s][i]+e))[:,None]; T[:,1]=y[i]+.9; P,N,U,I=serit(T,T+[0,h,0],h/1.0,0,np.arange(len(i))*d.ds); U=U[:,::-1]; G.ek('tel',P,N,U,I)
        for j in range(0,len(i),2): G.ek('renk',*silindir(T[j]-[0,1,0],T[j]+[0,h,0],.045,.045,5),C=GRI)
def tabela(d,G,s,i,metin_renk,e=-1.3): 
    p=nk(d,i,s,d.B[s][i%d.n]+e); p[1]=kenar_y(d,s)[i%d.n]; f=-d.T[i%d.n]; x=np.cross((0,1,0),f); G.ek('renk',*kutu(yer(p+[0,1.0,0],x),(.55,.45,.03)),C=BEYAZ)
    for k in range(metin_renk): G.ek('renk',*kutu(yer(p+[0,.78+k*.22,0]+f*.035,x),(.42,.07,.01),yuz='Z'),C=KIRMIZI)
def cadir(d,G,i,s,e,n=1,yasak=None,renk=BEYAZ):
    for j in range(n):
        p=zem(d,i+j*3,s,e); 
        if yasak is not None: yasak.append((p[0],p[2],1,0,3,3))
        x=d.T[i%d.n]; z=np.cross(x,(0,1,0)); K=[p+x*a*2.6+z*b*2.6 for a,b in ((-1,-1),(1,-1),(1,1),(-1,1))]; t=p+[0,4.3,0]
        for k in range(4):
            a,b=K[k]+[0,2.5,0],K[(k+1)%4]+[0,2.5,0]; n_=np.cross(b-a,t-a); 
            if n_[1]<0: a,b=b,a; n_=-n_
            G.ek('renk',[a,b,t],np.tile(n_/np.linalg.norm(n_),(3,1)),np.zeros((3,2)),[0,1,2],C=renk); G.ek('renk',*silindir(K[k]-[0,.3,0],K[k]+[0,2.5,0],.05,.05,5),C=GRI)
            o=np.cross(b-a,(0,1,0)); 
            for q_ in ((a,b),(b,a)): G.ek('renk',*dort(q_[0]-[0,.35,0],q_[1]-[0,.35,0],q_[1],q_[0]),C=renk)
def izler(d,G,tohum=4,yogun=1.):
    """fren ve viraj lastik izleri: yola yapışık şeritler, C.a saydamlık"""
    r=np.random.default_rng(tohum); n=d.n; w=d.fren+np.clip(np.abs(d.k_s)*60,0,1)*.55; aday=np.where(w>.22)[0]; m=int(len(aday)*.32*yogun)
    for k in range(m):
        i0=int(aday[r.integers(len(aday))]); L=int(r.integers(6,24)); kay=r.normal()*1.5; q=np.arange(i0,i0+L); i=q%n; y=d.y[i]+kay+np.linspace(0,1,L)**2*r.normal()*1.1; al=np.sin(np.linspace(0.12,np.pi,L))**.6*r.uniform(.35,.95)
        for t in (-.78,.78) if r.random()<.75 else (.78,):
            e=.115*r.uniform(.8,1.3); yy=np.clip(y+t,-d.hw+.3,d.hw-.3); A=d.P[i]+d.R[i]*(yy-e)[:,None]+[0,.006,0]; Bb=d.P[i]+d.R[i]*(yy+e)[:,None]+[0,.006,0]; P,N,U,I=serit(A,Bb,0,1,(q-i0)*d.ds/2)
            if N[:,1].sum()<0: P,N,U,I=serit(A,Bb,0,1,(q-i0)*d.ds/2,True)
            C=np.zeros((2*L,4)); C[:,3]=np.concatenate([al,al]); C[:,:3]=1; G.ek('iz',P,N,U,I,C=C,grup='i%03d'%(i0//80))

LU={'yon1':(0,0,1,.25),'yon2':(0,.25,1,.5),'ok':(0,.5,.25,.75),'viraj':(.25,.5,.5,.75),'hiz':(.5,.5,.75,.75),'km':(.75,.5,1,.75),'yon3':(0,.75,1,1)}
def levha(G,p,on,w,h,ad,ters=False,yer=None):
    """p orta nokta, on: baktığı yön; levha + koyu arka"""
    on=np.array(on,float); on[1]=0; on/=np.linalg.norm(on); X=np.cross((0,1,0),on); u=LU[ad]; u0,u1=(u[2],u[0]) if ters else (u[0],u[2]); q=lambda a,b: p+X*w*a+np.array([0,h*b,0]); P,N,U,I=dort(q(-.5,-.5),q(.5,-.5),q(.5,.5),q(-.5,.5),(u0,u[3]),(u1,u[3]),(u1,u[1]),(u0,u[1])); G.ek('levha',P,N,U,I,yer=yer); P,N,U,I=dort(q(.5,-.5)-on*.04,q(-.5,-.5)-on*.04,q(-.5,.5)-on*.04,q(.5,.5)-on*.04); G.ek('renk',P,N,U,I,C=GRI,yer=yer)
def ok_dizisi(d,G,esik=.0042,adim=6):
    """viraj dışına sarı ok levhaları"""
    y={s:kenar_y(d,s) for s in (-1,1)}; k=d.k_s
    for i in range(0,d.n,adim):
        if abs(k[i])<esik: continue
        s=-1 if k[i]>0 else 1; p=nk(d,i,s,d.B[s][i]+.55); p[1]=y[s][i]+1.75; on=-d.T[i]*.9-d.R[i]*s*.35; levha(G,p,on,1.05,1.05,'ok',ters=s>0); G.ek('renk',*silindir(p-[0,2.1,0]-on*.06,p+[0,.4,0]-on*.06,.04,.04,5),C=GRI)
def tabelalar(d,G,L):
    y={s:kenar_y(d,s) for s in (-1,1)}
    for i,s,ad,w,h in L: p=nk(d,i,s,d.B[s][i%d.n]+w*.5+.3); p[1]=y[s][i%d.n]+1.9+h/2; levha(G,p,-d.T[i%d.n],w,h,ad); [G.ek('renk',*silindir(p+d.R[i%d.n]*t*w*.35+d.T[i%d.n]*.08-[0,h/2+2.6,0],p+d.R[i%d.n]*t*w*.35+d.T[i%d.n]*.08+[0,h/2,0],.05,.05,6),C=GRI) for t in ((-1,1) if w>1.5 else (0,))]
def portal(d,G,i,ads=('yon1','yon2'),h=6.3):
    """yol üstü yeşil yön levhası taşıyan çelik portal"""
    i%=d.n; T,R=d.T[i],d.R[i]; a=d.P[i]-R*(d.B[-1][i]+.9); b=d.P[i]+R*(d.B[1][i]+.9); a=a*[1,0,1]+[0,d.P[i][1],0]; b=b*[1,0,1]+[0,d.P[i][1],0]
    for q in (a,b): G.ek('renk',*silindir(q-[0,1.2,0],q+[0,h+2.6,0],.19,.16,8),C=GRI,yer=a)
    for t in (.4,2.3): G.ek('renk',*silindir(a+[0,h+t,0],b+[0,h+t,0],.11,.11,6),C=GRI,yer=a)
    L=np.linalg.norm(b-a); n=int(L/1.9); 
    for k in range(n): u=a+(b-a)*k/n; v=a+(b-a)*(k+1)/n; G.ek('renk',*silindir(u+[0,h+(.4 if k%2 else 2.3),0],v+[0,h+(2.3 if k%2 else .4),0],.055,.055,5),C=GRI,yer=a)
    for k,ad in enumerate(ads): levha(G,(a+b)/2+R*(( k-.5*(len(ads)-1))*8.6)+[0,h+1.45,0]-T*.3,-T,8.2,2.05,ad,yer=a)
def elektrik(d,G,s,a,b,adim=26,e=9.,h=11.):
    """ahşap elektrik direkleri ve sarkan teller"""
    on=None; KAH=(.13,.085,.055,1)
    for i in range(a,b,adim):
        p=zem(d,i,s,e); T=d.T[i%d.n]; R=d.R[i%d.n]; G.ek('renk',*silindir(p-[0,1.5,0],p+[0,h,0],.17,.12,7),C=KAH); G.ek('renk',*kutu(yer(p+[0,h-.7,0],R),(1.3,.07,.07)),C=KAH); G.ek('renk',*kutu(yer(p+[0,h-1.9,0],R),(1.0,.07,.07)),C=KAH)
        uc=[p+R*x+[0,h-.7+.16,0] for x in (-1.2,-.5,.5,1.2)]
        for q in uc: G.ek('renk',*silindir(q-[0,.15,0],q+[0,.04,0],.05,.04,5),C=(.5,.55,.55,1))
        if on is not None:
            for u,v in zip(on,uc):
                t=np.linspace(0,1,9)[:,None]; q=u*(1-t)+v*t; q[:,1]-=1.1*4*(t*(1-t))[:,0]; A,Bb=q-[0,.012,0],q+[0,.012,0]; P,N,U,I=serit(A,Bb,0,1,t[:,0]); G.ek('renk',P,N,U,np.concatenate([I,I.reshape(-1,3)[:,::-1].reshape(-1)]),C=(.02,.02,.022,1))
        on=uc
def ust_gecit(d,G,i,h=6.4,en=4.6,yasak=None):
    """yolu dik kesen beton köprü"""
    i%=d.n; T,R=d.T[i],d.R[i]; T=T*[1,0,1]; T/=np.linalg.norm(T); c=d.P[i]; g=max(d.B[1][i],d.B[-1][i]); W=g+26
    G.ek('beton',*kutu(yer(c+[0,h+.55,0],R),(W,.55,en)),yer=c); 
    for t in (-1,1):
        G.ek('beton',*kutu(yer(c+T*t*en+[0,h+1.6,0],R),(W,.55,.16)),yer=c); G.ek('celik',*silindir(c+T*t*en-R*W+[0,h+2.5,0],c+T*t*en+R*W+[0,h+2.5,0],.06,.06,5),yer=c)
        for s in (-1,1):
            G.ek('beton',*silindir(c+R*s*(g+1.6)+T*t*en*.6-[0,2,0],c+R*s*(g+1.6)+T*t*en*.6+[0,h,0],.55,.55,10),yer=c); G.ek('beton',*kutu(yer(c+R*s*(W-1)+[0,h/2-1,0],R),(1.2,h/2+1.5,en+.6)),yer=c)
    G.ek('beton',*kutu(yer(c+R*(g+1.6)+[0,h-.35,0],T),(en*.95,.35,.7)),yer=c); G.ek('beton',*kutu(yer(c-R*(g+1.6)+[0,h-.35,0],T),(en*.95,.35,.7)),yer=c)
def kayalar(d,yogun=1.,tohum=9):
    """yamaç ve kıyı kayaları: (x,y,z,yön,ölçek,tür) tür 0 uçurum 1 yamaç 2 yüz 3-4 taş"""
    from dunya import arz_h,yamac; r=np.random.default_rng(tohum); L=[]
    for s in (-1,1):
        A=yamac(d,np.arange(d.n),np.full(d.n,s),0*d.k,0*d.k); i=0
        while i<d.n:
            if A[i]>.45 and r.random()<.75*yogun:
                t=int(r.choice([0,1,2,2])); e=r.uniform(4.5,9)+(2 if t<2 else 0); p=d.P[i]+d.R[i]*s*(d.B[s][i]+e); f=-d.R[i]*s; yon=np.arctan2(f[0],f[2])+r.normal()*.25; ol=r.uniform(.8,1.35)*(1. if t<2 else 1.3); L.append((p[0],arz_h(d,p[0],p[2])-1.6*ol,p[2],yon,ol,t)); i+=int(r.uniform(5,12)*(1.4 if t<2 else .8))
            else:
                if r.random()<.5*yogun: e=r.uniform(1.2,14); p=d.P[i]+d.R[i]*s*(d.B[s][i]+e); ol=r.uniform(.25,1.1)*(.6 if e<3 else 1); L.append((p[0],arz_h(d,p[0],p[2])-.25*ol,p[2],r.uniform(0,6.28),ol,int(r.integers(3,5))))
                i+=int(r.uniform(4,16))
    return np.array(L,np.float32)
