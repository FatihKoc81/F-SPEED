"""Araç kurucu: SDF gövde + ince parçalar -> oyun glb'si (Body, Interior, EX_*, Eye). Kendi tasarımımız; marka/rozet yok."""
import sys; sys.path.insert(0,'/home/user/w/mod')
import numpy as np, glt
from sdf import *
class Arac:
    def __init__(s): s.p={}; s.ex=[]; s.eye=(.42,1.45,.1)
    def ek(s,mat,P,N,I,ayna=True,grup='Body'):
        P=np.asarray(P,float);N=np.asarray(N,float);I=np.asarray(I).reshape(-1)
        if ayna: P,N,I=aynala(P,N,I)
        s.p.setdefault((grup,mat),[]).append((P,N,I))
    def sdf(s,mat,f,lo,hi,h=.0125,hedef=None,ayna=True,grup='Body'):
        """f: |x| ile bakışık alan; ayna=True ise yalnız x>=0 örülür ve orta dikişte birleşir"""
        g=(lambda p: f(np.concatenate([np.abs(p[:,:1]),p[:,1:]],1))) if ayna else f
        lo=list(lo); 
        if ayna: lo[0]=-2*h
        r=ag(g,lo,hi,h)
        if r is None: print('boş',mat); return
        P,N,I=r
        if ayna: # x<0 üçgenlerini at, dikişi 0'a çek
            t=I.reshape(-1,3); k=(P[t][...,0]>-h*.5).all(1); t=t[k]; P=P.copy(); m=P[:,0]<h*.75; ke=m&(P[:,0]>-h*.5); P[ke,0]=0; N=N.copy(); N[ke,0]=0; N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9; I=t.reshape(-1)
        if hedef: I=glt.simplify(P,I,hedef//(2 if ayna else 1),maxe=.004)
        I,P,N=glt.compact(I,P,N); s.ek(mat,P,N,I,ayna,grup); return len(I)//3
    def cam_duzelt(s,f):
        """cam: yalnız dış yüzey kalır, normaller kabin yüzeyinden (düz, titremesiz yansıma)"""
        ab=lambda p: f(np.concatenate([np.abs(p[:,:1]),p[:,1:]],1)); e=.02; L=s.p.pop(('Body','glass'),[]); o=[]
        for P,N,I in L:
            G=np.stack([ab(P+np.eye(3)[i]*e)-ab(P-np.eye(3)[i]*e) for i in range(3)],-1); G/=np.linalg.norm(G,axis=1,keepdims=True)+1e-9; t=np.asarray(I).reshape(-1,3); fn=np.cross(P[t[:,1]]-P[t[:,0]],P[t[:,2]]-P[t[:,0]]); fn/=np.linalg.norm(fn,axis=1,keepdims=True)+1e-12; g=G[t].mean(1); k=(fn*g).sum(1)>.35; o.append((P,G,t[k].reshape(-1)))
        s.p[('Body','glass')]=o
    def kut(s,mat,c,b,r=.006,M=None,ayna=True,grup='Body'):
        """pahlı kutu; M 3x3 dönüş"""
        b=np.asarray(b,float); r=min(r,b.min()*.9); P=[];N=[];I=[]
        for a in range(3):
            u,v=(a+1)%3,(a+2)%3
            for sg in (-1,1):
                q=np.zeros((4,3)); q[:,a]=sg*b[a]; q[:,u]=np.array([-1,1,1,-1])*(b[u]-r); q[:,v]=np.array([-1,-1,1,1])*(b[v]-r); n=np.zeros((4,3)); n[:,a]=sg; k=len(P)*4; P.append(q);N.append(n); I+= [k,k+1,k+2,k,k+2,k+3] if sg>0 else [k,k+2,k+1,k,k+3,k+2]
        P=np.concatenate(P);N=np.concatenate(N); I=list(I)
        X=[];XN=[];XI=[]
        for a in range(3):
            u,v=(a+1)%3,(a+2)%3
            for su in (-1,1):
                for sv in (-1,1):
                    q=np.zeros((4,3)); n=np.zeros((4,3)); q[:,a]=np.array([-1,1,1,-1])*(b[a]-r); q[:2,u]=su*b[u]; q[:2,v]=sv*(b[v]-r); q[2:,u]=su*(b[u]-r); q[2:,v]=sv*b[v]; n[:2,u]=su; n[2:,v]=sv; f=np.cross(q[1]-q[0],q[2]-q[0]); k=len(P)+len(X)*4; X.append(q);XN.append(n); XI+=[k,k+1,k+2,k,k+2,k+3] if f@(n[0]+n[2])>0 else [k,k+2,k+1,k,k+3,k+2]
        P=np.concatenate([P]+X);N=np.concatenate([N]+XN);I=np.array(I+XI)
        if M is not None: P=P@np.asarray(M).T;N=N@np.asarray(M).T
        s.ek(mat,P+np.asarray(c,float),N,I,ayna,grup)
    def sil(s,mat,a,b,ra,rb=None,n=20,ayna=True,kapak=True,grup='Body'):
        a=np.array(a,float);b=np.array(b,float); rb=ra if rb is None else rb; z=(b-a)/np.linalg.norm(b-a); x=np.cross(z,(0,1,0) if abs(z[1])<.9 else (1,0,0)); x/=np.linalg.norm(x); y=np.cross(z,x); t=np.linspace(0,2*np.pi,n+1); D=np.cos(t)[:,None]*x+np.sin(t)[:,None]*y; P=np.concatenate([a+D*ra,b+D*rb]);N=np.concatenate([D,D]); I=[]
        for i in range(n): I+=[i,i+1,n+2+i,i,n+2+i,n+1+i]
        f=np.cross(P[I[1]]-P[I[0]],P[I[2]]-P[I[0]]); I=np.array(I).reshape(-1,3); I=I if f@N[0]>0 else I[:,::-1]; I=I.reshape(-1).tolist()
        if kapak:
            for c,r,d in ((a,ra,-z),(b,rb,z)):
                k=len(P); P=np.concatenate([P,[c],c+D*r]);N=np.concatenate([N,np.tile(d,(n+2,1))]); e=np.cross(D[0],D[1])@d
                for i in range(n): I+=[k,k+1+i,k+2+i] if e>0 else [k,k+2+i,k+1+i]
        s.ek(mat,P,N,np.array(I),ayna,grup)
    def cizgi(s,mat,f,L,yon,en=.0045,pay=.0012,adim=.025,ayna=True):
        """gövde yüzeyine izdüşürülen ince çizgi (panel aralığı); L nokta listesi, yon izdüşüm yönü"""
        yon=np.array(yon,float); L=np.asarray(L,float); q=[L[0]]
        for a,b in zip(L[:-1],L[1:]): n=max(1,int(np.ceil(np.linalg.norm(b-a)/adim))); q+= [a+(b-a)*k/n for k in range(1,n+1)]
        q=np.array(q); p=q-yon*1.2; ab=lambda p: f(np.concatenate([np.abs(p[:,:1]),p[:,1:]],1)); 
        for _ in range(60): p=p+yon*np.clip(ab(p),-.01,.2)[:,None]*.9
        iyi=np.abs(ab(p))<.004; e=.004; N=np.stack([ab(p+np.eye(3)[i]*e)-ab(p-np.eye(3)[i]*e) for i in range(3)],-1); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9; T=np.gradient(p,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9; B=np.cross(T,N); B/=np.linalg.norm(B,axis=1,keepdims=True)+1e-9; n=len(p); P=np.concatenate([p-B*en/2+N*pay,p+B*en/2+N*pay]); I=[]
        for i in range(n-1):
            if iyi[i] and iyi[i+1] and np.linalg.norm(p[i+1]-p[i])<adim*4: I+=[i,i+1,n+i+1,i,n+i+1,n+i]
        if not I: return
        I=np.array(I); t=I.reshape(-1,3); fn=np.cross(P[t[0,1]]-P[t[0,0]],P[t[0,2]]-P[t[0,0]]); I=I if fn@N[t[0,0]]>0 else t[:,::-1].reshape(-1); s.ek(mat,P,np.concatenate([N,N]),I,ayna)
    def izgara(s,mat,f,x0,x1,y0,y1,nx,ny,yon,pay,ayna=True):
        """yüzeye oturan yama (lamba camı, siyah şerit): yon z ise x,y ızgarası; yon x ise z,y ızgarası"""
        U,Vv=np.meshgrid(np.linspace(x0,x1,nx),np.linspace(y0,y1,ny),indexing='ij'); yon=np.array(yon,float); q=np.stack([U,Vv,0*U],-1) if abs(yon[2])>.5 else np.stack([0*U,Vv,U],-1); q=q.reshape(-1,3); q=q-yon*3.2; ab=lambda p: f(np.concatenate([np.abs(p[:,:1]),p[:,1:]],1))
        for _ in range(90): q=q+yon*np.clip(ab(q),-.01,.3)[:,None]*.9
        e=.004; N=np.stack([ab(q+np.eye(3)[i]*e)-ab(q-np.eye(3)[i]*e) for i in range(3)],-1); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9; P=q+N*pay; a=np.arange(nx*ny).reshape(nx,ny); I=np.stack([a[:-1,:-1],a[1:,:-1],a[1:,1:],a[:-1,:-1],a[1:,1:],a[:-1,1:]],-1).reshape(-1,3); fn=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); I=I if (fn*N[I[:,0]]).sum()>0 else I[:,::-1]; s.ek(mat,P,N,I.reshape(-1),ayna)
    def tasi(s,d):
        d=np.asarray(d,float)
        for k in s.p: s.p[k]=[(P+d,N,I) for P,N,I in s.p[k]]
        s.ex=[tuple(np.asarray(e,float)+d) for e in s.ex]; s.eye=tuple(np.asarray(s.eye,float)+d)
    def yaz(s,yol):
        W=glt.W(); mats=sorted({m for _,m in s.p}); W.j['materials']=[dict(name=m) for m in mats]; top=0
        for g in dict.fromkeys(k[0] for k in s.p):
            pr=[]
            for (gg,m),L in s.p.items():
                if gg!=g: continue
                b=0;I=[]
                for P,N,i in L: I.append(i+b); b+=len(P)
                P=np.concatenate([x[0] for x in L]);N=np.concatenate([x[1] for x in L]);I=np.concatenate(I); I,P,N=glt.compact(I,P,N); U=np.stack([P[:,2],P[:,1]],1); pr.append(W.prim(P,N,U,I,mats.index(m))); top+=len(I)//3
            W.j['meshes'].append(dict(name=g,primitives=pr)); W.j['nodes'].append(dict(name=g,mesh=len(W.j['meshes'])-1)); W.j['scenes'][0]['nodes'].append(len(W.j['nodes'])-1)
        for ad,q in [(f'EX_{i}',e) for i,e in enumerate(s.ex)]+[('Eye',s.eye),('SteeringPivot',(s.eye[0],s.eye[1]-.28,s.eye[2]+.55))]: W.j['nodes'].append(dict(name=ad,translation=[float(v) for v in q])); W.j['scenes'][0]['nodes'].append(len(W.j['nodes'])-1)
        W.save(yol); return top
def don(ax,a):
    c,s_=np.cos(a),np.sin(a); return np.array({'x':[[1,0,0],[0,c,-s_],[0,s_,c]],'y':[[c,0,s_],[0,1,0],[-s_,0,c]],'z':[[c,-s_,0],[s_,c,0],[0,0,1]]}[ax])
