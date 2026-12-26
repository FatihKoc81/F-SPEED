"""Uzaklık alanından araç gövdesi: numpy SDF + yüzey ağı (surface nets) + sadeleştirme. x sağ (yarım, aynalanır), y yukarı, z ön"""
import numpy as np
V=lambda *a: np.array(a,float)
def dis(p): return np.sqrt((p**2).sum(-1))
def kutu(p,c,b,r=0.):
    q=np.abs(p-np.asarray(c))-np.asarray(b)+r; return dis(np.maximum(q,0))+np.minimum(q.max(-1),0)-r
def smin(a,b,k):
    if k<=0: return np.minimum(a,b)
    h=np.maximum(k-np.abs(a-b),0)/k; return np.minimum(a,b)-h*h*k*.25
def smax(a,b,k): return -smin(-a,-b,k)
def poli(u,v,P):
    """2B çokgene işaretli uzaklık; P (n,2)"""
    P=np.asarray(P,float); d=np.full(u.shape,1e9); s=np.ones(u.shape); n=len(P)
    for i in range(n):
        a,b=P[i],P[i-1]; ex,ey=b-a; wx,wy=u-a[0],v-a[1]; t=np.clip((wx*ex+wy*ey)/(ex*ex+ey*ey+1e-12),0,1); bx,by=wx-ex*t,wy-ey*t; d=np.minimum(d,bx*bx+by*by)
        c1=v>=a[1]; c2=v<b[1]; c3=ex*wy>ey*wx; m=(c1&c2&c3)|(~c1&~c2&~c3); s=np.where(m,-s,s)
    return s*np.sqrt(d)
def yuvar(P,r,n=5):
    """çokgen köşelerini yuvarlatır; r sayı ya da köşe başına liste"""
    P=np.asarray(P,float); m=len(P); r=np.broadcast_to(r,m); o=[]
    for i in range(m):
        a,b,c=P[i-1],P[i],P[(i+1)%m]; u=a-b;v=c-b; lu,lv=np.hypot(*u),np.hypot(*v); k=min(r[i],lu*.48,lv*.48)
        if k<1e-4: o.append(b); continue
        for t in np.linspace(0,1,n+1): p=b+u/lu*k; q=b+v/lv*k; o.append((1-t)**2*p+2*t*(1-t)*b+t*t*q)
    return np.array(o)
def sil_x(p,c,r,x0,x1,yu=.0):
    """x ekseninde silindir, x0..x1"""
    d=np.sqrt((p[...,1]-c[0])**2+(p[...,2]-c[1])**2)-r; e=np.maximum(x0-p[...,0],p[...,0]-x1); q=np.maximum(np.stack([d+yu,e+yu],-1),0); return np.minimum(np.maximum(d,e)+yu,0)+dis(q)-yu
def egri(x,X,Y): return np.interp(x,X,Y)
def ag(f,lo,hi,h=.0125,kaba=4,ayna=True):
    """f(p)->uzaklık; lo..hi kutusu. (P,N,I) döner"""
    lo=np.array(lo,float);hi=np.array(hi,float); H=h*kaba; nk=np.ceil((hi-lo)/H).astype(int)+1; ax=[lo[i]+np.arange(nk[i])*H for i in range(3)]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1); D=f(G.reshape(-1,3)).reshape(nk); n=(nk-1)*kaba+1
    F=np.repeat(np.repeat(np.repeat(D[:-1,:-1,:-1],kaba,0),kaba,1),kaba,2); F=np.pad(F,((0,1),)*3,mode='edge').astype(np.float32); C=np.abs(D); mn=np.minimum.reduce([C[a:nk[0]-1+a,b:nk[1]-1+b,c:nk[2]-1+c] for a in (0,1) for b in (0,1) for c in (0,1)]); A=mn<H*1.8; ii=np.argwhere(A); of=np.stack(np.meshgrid(*[np.arange(kaba+1)]*3,indexing='ij'),-1).reshape(-1,3)
    for a in range(0,len(ii),4000):
        q=(ii[a:a+4000,None]*kaba+of[None]).reshape(-1,3); v=f(lo+q*h); F[q[:,0],q[:,1],q[:,2]]=v
    s=F<0; m=np.array(s.shape)-1; kos=[(a,b,c) for a in (0,1) for b in (0,1) for c in (0,1)]; S=sum(s[a:m[0]+a,b:m[1]+b,c:m[2]+c].astype(np.int8) for a,b,c in kos); hc=np.argwhere((S>0)&(S<8)); 
    if not len(hc): return None
    no=-np.ones(m,np.int64); no[hc[:,0],hc[:,1],hc[:,2]]=np.arange(len(hc)); T=np.zeros((len(hc),3)); W=np.zeros(len(hc))
    kenar=[(a,b) for i,a in enumerate(kos) for b in kos[i+1:] if sum(abs(x-y) for x,y in zip(a,b))==1]
    for a,b in kenar:
        va=F[tuple((hc+a).T)];vb=F[tuple((hc+b).T)]; k=(va<0)!=(vb<0); t=va/(va-vb+1e-12); T[k]+=(np.array(a)+(np.array(b)-a)*t[:,None])[k]; W[k]+=1
    P=lo+(hc+T/W[:,None])*h
    def grad(P,e=h*.35): return np.stack([f(P+np.eye(3)[i]*e)-f(P-np.eye(3)[i]*e) for i in range(3)],-1)
    for _ in range(2): g=grad(P); g/=np.linalg.norm(g,axis=1,keepdims=True)+1e-9; P=P-g*np.clip(f(P),-h,h)[:,None]*.9
    I=[]
    for e in range(3):
        u,v=(e+1)%3,(e+2)%3; sl=[slice(None)]*3; A=s[tuple(slice(0,m[k]) if k==e else slice(1,m[k]) for k in range(3))]; B=s[tuple(slice(1,m[k]+1) if k==e else slice(1,m[k]) for k in range(3))]; q=np.argwhere(A!=B); of_=np.array([1 if k!=e else 0 for k in range(3)]); q=q+of_; yon=s[tuple(q.T)]; du=np.eye(3,dtype=int)[u];dv=np.eye(3,dtype=int)[v]; c=[no[tuple((q-x).T)] for x in (du*0,du,du+dv,dv)]; Q=np.stack(c,1); ok=(Q>=0).all(1); Q=Q[ok]; y=yon[ok]; Q=np.where(y[:,None],Q,Q[:,::-1]); I.append(Q[:,[0,1,2,0,2,3]].reshape(-1))
    I=np.concatenate(I); g=grad(P); N=g/(np.linalg.norm(g,axis=1,keepdims=True)+1e-9); t=I.reshape(-1,3); fn=np.cross(P[t[:,1]]-P[t[:,0]],P[t[:,2]]-P[t[:,0]]); 
    if (fn*N[t].sum(1)).sum()<0: I=t[:,::-1].reshape(-1)
    return P,N,I
def aynala(P,N,I): m=[-1,1,1]; return np.concatenate([P,P*m]),np.concatenate([N,N*m]),np.concatenate([I,I.reshape(-1,3)[:,::-1].reshape(-1)+len(P)])
