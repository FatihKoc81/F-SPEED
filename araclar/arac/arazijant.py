"""arazi jantı: derin çanak, altı kalın kol, çevrede cıvatalı kilit halkası (kendi tasarımımız). python3 arazijant.py klasör"""
import sys,numpy as np
from arac import Arac,don
A=Arac(); R=.35
def hal(prof,n=48):
    a=np.linspace(0,2*np.pi,n+1); p=np.array(prof)*R; P=[];N=[];I=[]
    for (x0,r0),(x1,r1) in zip(p[:-1],p[1:]):
        b=sum(len(q) for q in P); nx,nr=-(r1-r0),(x1-x0); l=np.hypot(nx,nr)+1e-9; nx/=l; nr/=l
        P.append(np.concatenate([np.c_[np.full(n+1,x),r*np.cos(a),r*np.sin(a)] for x,r in((x0,r0),(x1,r1))])); N.append(np.tile(np.c_[np.full(n+1,-nx),-nr*np.cos(a),-nr*np.sin(a)],(2,1))*-1)
        i=np.arange(n); I.append(np.c_[i,i+n+1,i+1,i+1,i+n+1,i+n+2].reshape(-1)+b)
    P=np.concatenate(P);N=np.concatenate(N);I=np.concatenate(I).reshape(-1,3); f=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); t=(f*N[I[:,0]]).sum(1)<0; I[t]=I[t][:,::-1]; A.ek('rim',P,N,I.reshape(-1),False,'Rim')
hal([(.05,.60),(.10,.665),(.33,.70),(.365,.715),(.365,.80),(.34,.815),(.28,.815)])           # dış halka
hal([(.05,.60),(-.05,.58)]); hal([(.24,0),(.24,.13),(.20,.165),(.10,.19)],24)                    # göbek
for k in range(6):
    a=k*np.pi/3; M=don('x',a)
    for s in (-1,1): A.kut('rim',tuple(M@np.array([.115*R,.40*R,s*.075*R])),(.050*R,.235*R,.040*R),.010,M=M@don('x',s*.10),ayna=False,grup='Rim')
    A.kut('rim',tuple(M@np.array([.075*R,.36*R,0])),(.030*R,.20*R,.06*R),.006,M=M,ayna=False,grup='Rim')
for k in range(18):
    a=k*np.pi/9; c,s=np.cos(a)*.757*R,np.sin(a)*.757*R; A.sil('rim',(.36*R,c,s),(.392*R,c,s),.020*R,n=8,ayna=False,grup='Rim')
for k in range(6):
    a=(k+.5)*np.pi/3; c,s=np.cos(a)*.13*R,np.sin(a)*.13*R; A.sil('rim',(.10*R,c,s),(.27*R,c,s),.016*R,n=8,ayna=False,grup='Rim')
for (g,m),L in A.p.items():
    for i,(P,N,I) in enumerate(L): L[i]=(P/R,N,I)
A.ex=[]; print('üçgen',A.yaz(sys.argv[1]+'/arazi.glb'))
