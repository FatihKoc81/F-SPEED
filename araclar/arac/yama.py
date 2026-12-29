"""Gövdenin yüzeyine oturan parçalar: Ortu (ızgara, ışık şeridi; yüzeyin gerçek z'sini izler), cam (eksik camları çerçeveye uydurur)"""
import numpy as np
def _maks(Z,r):
    o=Z.copy()
    for k in (0,1):
        q=o.copy()
        for d in range(1,r+1):
            for s in (d,-d): q=np.maximum(q,np.roll(o,s,k) if False else _kay(o,s,k))
        o=q
    return o
def _kay(Z,s,k):
    n=Z.shape[k]; return np.take(Z,np.clip(np.arange(n)+s,0,n-1),axis=k)
def _yum(Z,r):
    for k in (0,1):
        w=np.exp(-.5*(np.arange(-2*r,2*r+1)/max(r,.5))**2); w/=w.sum(); Z=sum(wi*_kay(Z,i-2*r,k) for i,wi in enumerate(w))
    return Z
class Ortu:
    def __init__(s,A,yuz,x1,alt,ust,yon=1,nx=36,ny=22,pay=.004,maks=3,yum=2,mats=None):
        """x: 0..x1 (simetrik); alt(x), ust(x): kenar eğrileri"""
        s.A,s.yon,s.x1=A,yon,x1; s.alt=alt if callable(alt) else (lambda x: np.full_like(np.asarray(x,float),alt)); s.ust=ust if callable(ust) else (lambda x: np.full_like(np.asarray(x,float),ust))
        s.gx=np.linspace(0,x1,nx); y0=min(s.alt(s.gx))-.01; y1=max(s.ust(s.gx))+.01; s.gy=np.linspace(y0,y1,ny); X,Y=np.meshgrid(s.gx,s.gy); Z=yuz(A,X.ravel(),Y.ravel(),yon,mats).reshape(X.shape)*yon
        m=np.median(Z[Z>1]); Z=np.where(Z<m-.35,m-.35,Z); Z=_maks(Z,maks); s.Z=_yum(Z,yum)+pay
    def z(s,x,y):
        x=np.abs(np.asarray(x,float)); y=np.asarray(y,float); i=np.clip((x-s.gx[0])/(s.gx[1]-s.gx[0]),0,len(s.gx)-1.001); j=np.clip((y-s.gy[0])/(s.gy[1]-s.gy[0]),0,len(s.gy)-1.001); a,b=i.astype(int),j.astype(int); u,v=i-a,j-b
        return (s.Z[b,a]*(1-u)*(1-v)+s.Z[b,a+1]*u*(1-v)+s.Z[b+1,a]*(1-u)*v+s.Z[b+1,a+1]*u*v)*s.yon
    def n(s,x,y):
        h=.012; gx=(s.z(x+h,y)-s.z(x-h,y))/2/h; gy=(s.z(x,y+h)-s.z(x,y-h))/2/h; N=np.stack([-gx,-gy,np.ones_like(gx)],-1)*s.yon; return N/np.linalg.norm(N,axis=-1,keepdims=True)
    def levha(s,mat,d=0.,x0=0.,x1=None,pa=0.,pu=0.,kal=.03,nx=40,ny=10,ayna=True):
        """pa/pu: alt ve üst kenardan içeri pay"""
        x1=s.x1 if x1 is None else x1; x=np.linspace(x0,x1,nx); t=np.linspace(0,1,ny); lo,hi=s.alt(x)+pa,s.ust(x)-pu; X=np.tile(x,(ny,1)); Y=lo+(hi-lo)*t[:,None]; P=np.stack([X,Y,s.z(X,Y)+s.yon*d],-1).reshape(-1,3); N=s.n(X,Y).reshape(-1,3)
        i=(np.arange(ny-1)[:,None]*nx+np.arange(nx-1)).ravel(); I=np.concatenate([np.c_[i,i+1,i+nx],np.c_[i+1,i+nx+1,i+nx]]); I=I if s.yon>0 else I[:,::-1]
        k=np.concatenate([np.arange(nx),np.arange(1,ny)*nx+nx-1,(ny-1)*nx+np.arange(nx-2,-1,-1),np.arange(ny-2,0,-1)*nx]); b=len(P); n=len(k); c=P.mean(0); M=P[k]-c; M[:,2]=0; M/=np.linalg.norm(M,axis=1,keepdims=True)+1e-9; Q=P[k]-[0,0,s.yon*kal]; j=np.arange(n); jn=(j+1)%n; E=np.concatenate([np.c_[b+j,b+n+j,b+jn],np.c_[b+jn,b+n+j,b+n+jn]]); E=E if s.yon>0 else E[:,::-1]
        s.A.ek(mat,np.concatenate([P,P[k],Q]),np.concatenate([N,M,M]),np.concatenate([I,E]).reshape(-1),ayna)
    def serit(s,mat,pts,en=.008,d=.004,kal=.006,ayna=True):
        """yüzeyi izleyen yuvarlak kenarlı çıta; pts [(x,y),...]"""
        p=np.array(pts,float); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; n=max(2,int(L[-1]/.02)+1); t=np.linspace(0,L[-1],n); x=np.interp(t,L,p[:,0]); y=np.interp(t,L,p[:,1]); Q=np.stack([x,y,s.z(x,y)+s.yon*d],-1); N=s.n(x,y); T=np.gradient(Q,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); B=np.cross(N,T); B/=np.linalg.norm(B,axis=1,keepdims=True)
        pr=[(-1,-1),(-1,.3),(-.6,1),(.6,1),(1,.3),(1,-1)]; m=len(pr); P=np.concatenate([Q+B*(a*en)+N*(b*kal) for a,b in pr]).reshape(m,n,3); NN=np.concatenate([(B*a*(.9 if abs(b)<.9 else .3)+N*max(b,0.05)) for a,b in pr]).reshape(m,n,3); NN/=np.linalg.norm(NN,axis=-1,keepdims=True); F=[]
        for a in range(m-1):
            i=a*n+np.arange(n-1); F+=[np.c_[i,i+1,i+n],np.c_[i+1,i+n+1,i+n]]
        F=np.concatenate(F); PP,NP=P.reshape(-1,3),NN.reshape(-1,3); f=np.cross(PP[F[:,1]]-PP[F[:,0]],PP[F[:,2]]-PP[F[:,0]]); ters=(f*NP[F].mean(1)).sum(1)<0; F[ters]=F[ters][:,::-1]; s.A.ek(mat,PP,NP,F.reshape(-1),ayna)
def cam(A,cok,eksen,secim,ic=.012,n=26,ayna=True,mat='glass',tasma=.02,kat=6,suz=None):
    """eksik cam: cok = çerçevenin köşe noktaları (yan: (z,y), ön/arka: (x,y)); eksen 'x' ya da 'z' yönü; secim = çerçeve malzemeleri"""
    q=np.array(cok,float); V=np.concatenate([P for (g,m),l in A.p.items() if g=='Body' and m in secim for P,_,_ in l]); k=2 if eksen=='x' else 0; e=0 if eksen=='x' else 2; V=V[V[:,0]>.2] if eksen=='x' else V
    V=V[suz(V)] if suz else V
    m=np.roll(q,-1,0); pts=np.concatenate([a+(b-a)*np.linspace(0,1,12)[:,None] for a,b in zip(q,m)]); yak=[]
    for p in pts:
        o=np.hypot(V[:,k]-p[0],V[:,1]-p[1])<.035
        if o.any(): yak.append(V[o][np.argmax(V[o][:,e])])
    yak=np.array(yak); f=lambda a,b: np.stack([np.ones_like(a),b,b*b]+([a,a*a,a*b] if eksen=='x' else [a*a,a*a*b,a**4]),-1)[...,:kat]; w=np.ones(len(yak))
    for _ in range(10): K=np.linalg.lstsq(f(yak[:,k],yak[:,1])*w[:,None],yak[:,e]*w,rcond=None)[0]; r=yak[:,e]-f(yak[:,k],yak[:,1])@K; w=1/(1+(r/.008)**2)
    c=q.mean(0); q=q+(q-c)/np.linalg.norm(q-c,axis=1,keepdims=True)*tasma
    # çokgeni tarama çizgileriyle doldur
    Y=np.linspace(q[:,1].min(),q[:,1].max(),n); P=[]
    for y in Y:
        xs=[]
        for a,b in zip(q,np.roll(q,-1,0)):
            if min(a[1],b[1])<=y<=max(a[1],b[1]) and abs(a[1]-b[1])>1e-9: xs.append(a[0]+(b[0]-a[0])*(y-a[1])/(b[1]-a[1]))
        if not xs: xs=[q[np.argmin(abs(q[:,1]-y)),0]]*2
        u=np.linspace(min(xs),max(xs),n); P.append(np.stack([u,np.full(n,y)],-1))
    P=np.array(P); a,b=P[...,0],P[...,1]; h=1e-3; Z=f(a,b)@K-ic; ga=(f(a+h,b)-f(a-h,b))@K/2/h; gb=(f(a,b+h)-f(a,b-h))@K/2/h
    if eksen=='x': R=np.stack([Z,b,a],-1); N=np.stack([np.ones_like(a),-gb,-ga],-1)
    else: R=np.stack([a,b,Z],-1); N=np.stack([-ga,-gb,np.ones_like(a)],-1)
    N/=np.linalg.norm(N,axis=-1,keepdims=True); i=(np.arange(n-1)[:,None]*n+np.arange(n-1)).ravel(); F=np.concatenate([np.c_[i,i+1,i+n],np.c_[i+1,i+n+1,i+n]]); R=R.reshape(-1,3);N=N.reshape(-1,3); fn=np.cross(R[F[:,1]]-R[F[:,0]],R[F[:,2]]-R[F[:,0]]); t=(fn*N[F].mean(1)).sum(1)<0; F[t]=F[t][:,::-1]; F=F[np.linalg.norm(fn,axis=1)>1e-9]
    A.ek(mat,R,N,F.reshape(-1),ayna); print('cam',eksen,'kalan',np.abs(r).max().round(3),'z/x',R[:,e].min().round(2),R[:,e].max().round(2))
