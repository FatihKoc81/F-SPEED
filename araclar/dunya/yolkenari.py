"""Yol kenarını doldurur (örnek videolardaki gibi bariyerin hemen arkasında meşe, çalı, taş): python3 yolkenari.py koru daglar ...
Pistin .json dosyasına "kenar" dizisini yazar: x,y,z,yön,ölçek,tür (0-5 ağaç türleri, 10/11 küçük taş). Zemin yüksekliği pistin .glb ağından okunur."""
import sys,json,base64,numpy as np,glt
D='/home/claude/f-speed/godot/assets/dunya/'
b64=lambda a: base64.b64encode(np.asarray(a,np.float32).tobytes()).decode()
# (ara m, olasılık, ağaç payı, çalı payı, taş payı, ağaç türleri, bariyerden uzaklık)
AY=dict(akcakoca=(7,.80,.46,.42,.08,(4,5,1,5),(2.4,9.)),koru=(7,.75,.50,.42,.0,(0,1,2,2),(2.6,9.)),daglar=(7,.80,.34,.40,.26,(0,0,2,5),(2.2,9.)),otoban=(8,.75,.45,.45,.10,(0,1,2,4),(2.6,10.)),kiyi=(8,.65,.35,.45,.20,(2,2,5,0),(2.4,8.)))
def zemin(g):
    T=[]
    for nm,mi,P,N,U,I,_,_ in g.parts():
        m=g.mats()[mi]['name'] if mi is not None else ''
        if m in ZM: T.append(P[I.reshape(-1,3)])
    return np.concatenate(T)
ZM=('arazi','kenar')
def engel(g):
    """binalar, tribün, pano, direk, bariyer: üçgen kutuları (x0,z0,x1,z1,y0,y1), 12 m hücrelere dağıtılmış"""
    E=[]
    for nm,mi,P,N,U,I,_,_ in g.parts():
        if g.mats()[mi]['name'] in ('beton','renk','pano','lastik','seyirci','tel','bayrak','celik','cam_bina','levha'): t=P[I.reshape(-1,3)]; E.append(np.c_[t.min(1)[:,[0,2]],t.max(1)[:,[0,2]],t[:,:,1].min(1),t[:,:,1].max(1)])
    E=np.concatenate(E); K={}
    for i,e in enumerate(E):
        for a in range(int(np.floor((e[0]-2)/12)),int(np.floor((e[2]+2)/12))+1):
            for b in range(int(np.floor((e[1]-2)/12)),int(np.floor((e[3]+2)/12))+1): K.setdefault((a,b),[]).append(i)
    return E,K
def yuk(T,kut,x,z):
    """(x,z) üstündeki en yüksek zemin üçgeninin yüksekliği ve eğimi"""
    k=kut.get((int(np.floor(x/12)),int(np.floor(z/12))))
    if k is None: return None
    t=T[k]; a,b,c=t[:,0],t[:,1],t[:,2]; d=(b[:,2]-c[:,2])*(a[:,0]-c[:,0])+(c[:,0]-b[:,0])*(a[:,2]-c[:,2]); d=np.where(abs(d)<1e-9,1e-9,d)
    u=((b[:,2]-c[:,2])*(x-c[:,0])+(c[:,0]-b[:,0])*(z-c[:,2]))/d; v=((c[:,2]-a[:,2])*(x-c[:,0])+(a[:,0]-c[:,0])*(z-c[:,2]))/d; w=1-u-v; o=(u>=-.001)&(v>=-.001)&(w>=-.001)
    if not o.any(): return None
    y=(u*a[:,1]+v*b[:,1]+w*c[:,1])[o]; i=np.argmax(y); q=t[o][i]; n=np.cross(q[1]-q[0],q[2]-q[0]); n/=np.linalg.norm(n)+1e-9; return y[i],abs(n[1])
def yap(ad):
    j=json.load(open(D+ad+'.json')); f=lambda k,n: np.frombuffer(base64.b64decode(j[k]),np.float32).reshape(-1,n)
    P,R=f('P',3),f('R',3); B={1:f('sag',1)[:,0],-1:f('sol',1)[:,0]}; g=glt.G(D+ad+'.glb'); T=zemin(g); EN,EK=engel(g); kut={}; lo=np.floor(T[:,:,[0,2]].min(1)/12).astype(int); hi=np.floor(T[:,:,[0,2]].max(1)/12).astype(int)
    yk=set(); [yk.add((int(np.floor((P[i]+R[i]*s*(B[s][i]+6))[0]/12))+a,int(np.floor((P[i]+R[i]*s*(B[s][i]+6))[2]/12))+b)) for i in range(0,len(P),2) for s in(1,-1) for a in(-1,0,1) for b in(-1,0,1)]
    for i,(l,h) in enumerate(zip(lo,hi)):
        for a in range(l[0],h[0]+1):
            for b in range(l[1],h[1]+1):
                if (a,b) in yk: kut.setdefault((a,b),[]).append(i)
    ara,ol,pa,pc,pt,tur,(e0,e1)=AY[ad]; r=np.random.default_rng(11); O=[]; A=f('agac',6); ds=float(j['adim']); red=dict(yok=0,egim=0,yakin=0,kot=0,engel=0)
    for s in (1,-1):
        z=0.
        while z<len(P)*ds:
            z+=r.uniform(.45,1.55)*ara; i=int(z/ds)%len(P); kume=.5+.5*np.sin(z/83.+s)*np.sin(z/37.+2*s)
            if r.random()>ol*(.45+.75*kume): continue
            u=r.random(); t=tur[r.integers(len(tur))] if u<pa else (3 if u<pa+pc else int(10+r.integers(2))); e=B[s][i]+(r.uniform(e0+1.8,e1+2) if t in(0,1,2,4,5) else r.uniform(e0-.6,e1-2)); p=P[i]+R[i]*s*e
            d=np.hypot(P[:,0]-p[0],P[:,2]-p[2]); k=int(np.argmin(d)); 
            if d[k]<min(B[1][k],B[-1][k])+1.2: red['yakin']+=1; continue
            h=yuk(T,kut,p[0],p[2])
            if h is None: red['yok']+=1; continue
            if h[1]<(.62 if t<10 else .5): red['egim']+=1; continue
            if not -7<h[0]-P[i][1]<9: red['kot']+=1; continue
            k=EK.get((int(np.floor(p[0]/12)),int(np.floor(p[2]/12)))); pay=2.0 if t in(0,1,2,4,5) else .9
            if k is not None:
                q=EN[k]; m=np.maximum(np.maximum(q[:,0]-p[0],p[0]-q[:,2]),0)**2+np.maximum(np.maximum(q[:,1]-p[2],p[2]-q[:,3]),0)**2
                if ((m<pay*pay)&(q[:,5]>h[0]-.2)&(q[:,4]<h[0]+9)).any(): red['engel']+=1; continue
            sc=r.uniform(.62,1.0) if t in(0,1) else (r.uniform(.8,1.25) if t in(2,3) else (r.uniform(.45,.8) if t<10 else r.uniform(.5,1.3))); O.append((p[0],h[0]-.12,p[2],r.uniform(0,6.283),sc,t))
    O=np.array(O,np.float32); j['kenar']=b64(O); json.dump(j,open(D+ad+'.json','w')); print(ad,len(O),np.bincount(O[:,5].astype(int)),red)
if __name__=='__main__':
    for a in sys.argv[1:]: yap(a)
