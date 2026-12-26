"""Pist merkez çizgisi: kontrol noktaları (x,z,y) -> 2 m aralıklı örnekler, eğrilik, ideal çizgi, hız"""
import numpy as np
from gur import dalga2
def egri(cp,adim=2.0,alfa=.5):
    cp=np.array(cp,float); n=len(cp); D=[]
    for i in range(n):
        p0,p1,p2,p3=cp[i-1],cp[i],cp[(i+1)%n],cp[(i+2)%n]; d=lambda a,b: max(np.hypot(*(b-a)[:2]),1e-3)**alfa
        t0=0;t1=t0+d(p0,p1);t2=t1+d(p1,p2);t3=t2+d(p2,p3); t=np.linspace(t1,t2,200,endpoint=False)[:,None]
        A1=(t1-t)/(t1-t0)*p0+(t-t0)/(t1-t0)*p1;A2=(t2-t)/(t2-t1)*p1+(t-t1)/(t2-t1)*p2;A3=(t3-t)/(t3-t2)*p2+(t-t2)/(t3-t2)*p3
        B1=(t2-t)/(t2-t0)*A1+(t-t0)/(t2-t0)*A2;B2=(t3-t)/(t3-t1)*A2+(t-t1)/(t3-t1)*A3; D.append((t2-t)/(t2-t1)*B1+(t-t1)/(t2-t1)*B2)
    D=np.concatenate(D); 
    for tur in range(3):
        s=np.concatenate([[0],np.cumsum(np.hypot(*np.diff(np.vstack([D,D[:1]]),axis=0)[:,:2].T))]); L=s[-1]; m=int(round(L/adim)); m-=m%40; q=np.arange(m)*L/m; E=np.vstack([D,D[:1]]); D2=np.stack([np.interp(q,s,E[:,k]) for k in range(3)],1)
        if tur<2: D2=np.stack([dalga2(D2[:,0],4),dalga2(D2[:,1],4),dalga2(D2[:,2],14)],1); D=D2
    # başlangıç örneğini ilk kontrol noktasına kaydır
    k=np.argmin(np.hypot(D2[:,0]-cp[0,0],D2[:,1]-cp[0,1])); D2=np.roll(D2,-k,0); P=np.stack([D2[:,0],D2[:,2],D2[:,1]],1); return P,L
def cerceve(P):
    T=np.roll(P,-1,0)-np.roll(P,1,0); T/=np.linalg.norm(T,axis=1,keepdims=True); R=np.cross(T,[0,1,0]); R/=np.linalg.norm(R,axis=1,keepdims=True); return T,R
def egrilik(P,k=5):
    """+ sağa dönüş (1/m)"""
    a=np.roll(P,k,0)[:,[0,2]];b=P[:,[0,2]];c=np.roll(P,-k,0)[:,[0,2]]; ab=b-a;bc=c-b;ac=c-a; cr=ab[:,0]*bc[:,1]-ab[:,1]*bc[:,0]; return 2*cr/(np.linalg.norm(ab,axis=1)*np.linalg.norm(bc,axis=1)*np.linalg.norm(ac,axis=1)+1e-9)
def ideal(P,R,hw,tur=500):
    """en az eğrilikli çizgi: yanal kayma (m)"""
    n=len(P); y=np.zeros(n); lim=hw-1.6; k=6
    for i in range(tur):
        Q=P+R*y[:,None]; m=(np.roll(Q,k,0)+np.roll(Q,-k,0))/2-Q; y=np.clip(y+(m*R).sum(1)*.55,-lim,lim)
        if i%25==0: y=np.clip(dalga2(y,3),-lim,lim)
    return dalga2(y,3)
def hiz(P,R,y,g=15.,vm=82.,fren=13.,gaz=5.):
    Q=P+R*y[:,None]; k=np.abs(egrilik(Q,5)); v=np.minimum(np.sqrt(g/np.maximum(k,1e-5)),vm); n=len(v)
    for _ in range(2):
        for i in range(2*n,0,-1): i%=n; v[i]=min(v[i],np.sqrt(v[(i+1)%n]**2+2*fren*2))
    f=v.copy()
    for _ in range(2):
        for i in range(2*n): i%=n; f[(i+1)%n]=min(f[(i+1)%n],np.sqrt(f[i]**2+2*gaz*2))
    return v,f
