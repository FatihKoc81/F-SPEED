"""Ağ biriktirici ve basit parçalar"""
import numpy as np
class Ag:
    """(hücre, malzeme) -> üçgen birikimi"""
    def __init__(s,hucre=100.): s.d={}; s.h=hucre; s.carp=[]
    def ek(s,mat,P,N,U,I,C=None,yer=None,grup=None):
        P=np.asarray(P,float).reshape(-1,3); N=np.asarray(N,float).reshape(-1,3); U=np.asarray(U,float).reshape(-1,2); I=np.asarray(I).reshape(-1)
        c=P.mean(0) if yer is None else np.asarray(yer); k=(grup if grup is not None else (int(np.floor(c[0]/s.h)),int(np.floor(c[2]/s.h))),mat); L=s.d.setdefault(k,[[],[],[],[],[],0]); 
        L[0].append(P);L[1].append(N);L[2].append(U);L[3].append(I+L[5]);L[4].append(np.ones((len(P),4)) if C is None else np.broadcast_to(np.asarray(C,float),(len(P),4)));L[5]+=len(P)
    def al(s):
        for k,L in s.d.items(): yield k,np.concatenate(L[0]),np.concatenate(L[1]),np.concatenate(L[2]),np.concatenate(L[3]),np.concatenate(L[4])
def dort(a,b,c,d,ua=(0,1),ub=(1,1),uc=(1,0),ud=(0,0)):
    """a-b alt, c-d üst; ön yüz saat yönü tersi"""
    P=np.array([a,b,c,d],float); n=np.cross(P[1]-P[0],P[3]-P[0]); n/=np.linalg.norm(n)+1e-12; return P,np.tile(n,(4,1)),np.array([ua,ub,uc,ud],float),np.array([0,1,2,0,2,3])
def kutu(M,b,uv=None,yuz='xXyYzZ',ol=1.):
    """M 4x4, b yarım boyutlar; uv: (u0,v0,u1,v1) atlas ya da None (metre)"""
    P=[];N=[];U=[];I=[];x,y,z=b; F=dict(X=((x,-y,z),(x,-y,-z),(x,y,-z),(x,y,z)),x=((-x,-y,-z),(-x,-y,z),(-x,y,z),(-x,y,-z)),Z=((-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)),z=((x,-y,-z),(-x,-y,-z),(-x,y,-z),(x,y,-z)),Y=((-x,y,z),(x,y,z),(x,y,-z),(-x,y,-z)),y=((-x,-y,-z),(x,-y,-z),(x,-y,z),(-x,-y,z)))
    for f in yuz:
        q=np.array(F[f],float); w=np.linalg.norm(q[1]-q[0]); h=np.linalg.norm(q[3]-q[0]); q=q@M[:3,:3].T+M[:3,3]
        if uv is None: t=((0,h*ol),(w*ol,h*ol),(w*ol,0),(0,0))
        else: t=((uv[0],uv[3]),(uv[2],uv[3]),(uv[2],uv[1]),(uv[0],uv[1]))
        p,n,u,i=dort(*q,*t); I.append(i+len(P)*4); P.append(p);N.append(n);U.append(u)
    return np.concatenate(P),np.concatenate(N),np.concatenate(U),np.concatenate(I)
def silindir(a,b,ra,rb,n=8,u=1.,v=1.,uv=None):
    a=np.array(a,float);b=np.array(b,float); z=b-a; L=np.linalg.norm(z); z/=L; x=np.cross(z,(0,0,1) if abs(z[2])<.9 else (1,0,0)); x/=np.linalg.norm(x); y=np.cross(z,x); t=np.linspace(0,2*np.pi,n+1); D=np.cos(t)[:,None]*x+np.sin(t)[:,None]*y
    P=np.concatenate([a+D*ra,b+D*rb]); N=np.concatenate([D,D]); q=np.linspace(0,u,n+1); U=np.concatenate([np.stack([q,np.zeros(n+1)],1),np.stack([q,np.full(n+1,L*v)],1)])
    if uv is not None: U=np.stack([uv[0]+(uv[2]-uv[0])*U[:,0]/max(u,1e-6),uv[1]+(uv[3]-uv[1])*U[:,1]/max(L*v,1e-6)],1)
    I=[]; 
    for i in range(n): I+=[i,i+1,n+1+i+1,i,n+1+i+1,n+1+i]
    return P,N,U,np.array(I)
def yer(p,x,y=(0,1,0)):
    """p konum, x yerel +X (sağ), y yukarı; Z = x×y"""
    x=np.array(x,float);x/=np.linalg.norm(x);y=np.array(y,float);z=np.cross(x,y);z/=np.linalg.norm(z);y=np.cross(z,x); M=np.eye(4);M[:3,0]=x;M[:3,1]=y;M[:3,2]=z;M[:3,3]=p;return M
def serit(A,B,uA,uB,vv,ters=False):
    """A,B (n,3) iki kenar çizgisi arasında şerit"""
    n=len(A); P=np.concatenate([A,B]); I=[]; i=np.arange(n-1); q=np.stack([i,n+i,n+i+1,i,n+i+1,i+1],1).reshape(-1); T=P[q].reshape(-1,3,3); f=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); N=np.zeros_like(P)
    for k in range(3): np.add.at(N,q.reshape(-1,3)[:,k],f)
    N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12
    if ters: q=q.reshape(-1,3)[:,::-1].reshape(-1); N=-N
    U=np.concatenate([np.stack([np.full(n,uA),vv],1),np.stack([np.full(n,uB),vv],1)]); return P,N,U,q
