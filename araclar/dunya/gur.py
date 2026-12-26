import numpy as np
def fbm(x,y,okt=5,t=0,kay=.5):
    r=np.random.default_rng(t); S=np.zeros_like(x,float); a=1.; N=256; g=r.random((N,N)); n=0
    for o in range(okt):
        X=x*2**o+17.3*o; Y=y*2**o-9.1*o; i=np.floor(X).astype(int); j=np.floor(Y).astype(int); u=X-i; v=Y-j; u=u*u*u*(u*(u*6-15)+10); v=v*v*v*(v*(v*6-15)+10); q=lambda p,s: g[(j+s)%N,(i+p)%N]
        S+=a*((q(0,0)*(1-u)+q(1,0)*u)*(1-v)+(q(0,1)*(1-u)+q(1,1)*u)*v); n+=a; a*=kay
    return S/n
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def dalga(x,n,k):
    """döngüsel yumuşatma: k örnek yarıçaplı"""
    w=np.exp(-.5*(np.arange(-3*k,3*k+1)/k)**2); w/=w.sum(); p=np.concatenate([x[-3*k:],x,x[:3*k]]); return np.convolve(p,w,'valid')
def dalga2(x,k): return dalga(x,len(x),k)
def genislet(m,k):
    """döngüsel en büyük süzgeci"""
    o=m.copy()
    for d in range(1,k+1): o=np.maximum(o,np.maximum(np.roll(m,d),np.roll(m,-d)))
    return o
