"""Hazır dört gövde (MERIDIAN, VANGUARD, STORMLINE, AERION): far kapağı saydam olur, içindeki lambalar görünür; ince LED gündüz çizgisi eklenir.
python3 led.py <model.glb> ...   (dosyanın üstüne; normal.py ve ao.py'den önce)"""
import sys, os, json, struct, numpy as np, glt
from ek90 import hat
from sdf import poli
# [(x,y) önden görünüş yolu], yarı genişlik
LED={'meridian':[([(.425,.598),(.52,.603),(.655,.618),(.755,.640),(.832,.700),(.838,.742)],.0050)],
 'vanguard':[([(.478,.594),(.56,.592),(.66,.600),(.735,.612),(.785,.640),(.806,.685),(.795,.728)],.0050)],
 'stormline':[([(.535,.478),(.60,.480),(.66,.492),(.705,.497),(.742,.493),(.768,.478),(.776,.455),(.766,.420),(.745,.380)],.0050)],
 'aerion':[],
 'pasa':[([(.578,.834),(.68,.838),(.745,.848),(.785,.870),(.803,.90),(.808,.945)],.0052),([(.548,.664),(.64,.670),(.72,.682),(.768,.696),(.792,.716)],.0045)],
 'goliath':[([(.608,.945),(.72,.950),(.79,.962),(.832,.985),(.858,1.02),(.863,1.065)],.0055),([(.588,.767),(.70,.773),(.78,.786),(.828,.802),(.852,.828)],.0048)],
 'regents':[([(.500+.047*np.cos(t),.618+.047*np.sin(t)) for t in np.linspace(0,2*np.pi,25)],.0036),([(.616+.060*np.cos(t),.604+.060*np.sin(t)) for t in np.linspace(0,2*np.pi,29)],.0036)]}
YUZ={'pasa':('chrome','clear'),'goliath':('chrome','clear'),'regents':('chrome','housing')}
# far kapağı siyah parçanın içindeyse: önden bakışta bu çokgenin en dış yüzeyi kapaktır
KAPAK={'vanguard':[(.455,.585),(.56,.575),(.70,.590),(.79,.620),(.835,.690),(.815,.750),(.74,.765),(.64,.735),(.54,.665)]}
# köşeli ışık levhası yerine yuvarlak mercek: (x,y,yarıçap)
MERCEK={'pasa':(.655,.905,.040),'goliath':(.700,1.022,.042)}
def kubbe(A,mat,x,y,z,r,h,n=22,m=5):
    a=np.linspace(0,2*np.pi,n+1)[:-1]; t=np.linspace(0,np.pi/2,m+1)[:-1]; P=[[x+r*np.cos(k)*np.cos(b),y+r*np.cos(k)*np.sin(b),z+h*np.sin(k)] for k in t for b in a]+[[x,y,z+h]]; N=[[np.cos(k)*np.cos(b)/r,np.cos(k)*np.sin(b)/r,np.sin(k)/h] for k in t for b in a]+[[0,0,1/h]]; I=[]
    for i in range(m):
        for k in range(n):
            p,q=i*n+k,i*n+(k+1)%n
            I+=[p,q,q+n,p,q+n,p+n] if i<m-1 else [p,q,m*n]
    N=np.array(N); A.ek(mat,P,N/np.linalg.norm(N,axis=1,keepdims=True),I)
class Y:
    def __init__(s): s.p={}
    def ek(s,mat,P,N,I,ayna=True,grup='Body'):
        P=np.asarray(P,float);N=np.asarray(N,float);I=np.asarray(I).reshape(-1)
        if ayna: m=np.array([-1,1,1]); n=len(P); P,N,I=np.concatenate([P,P*m]),np.concatenate([N,N*m]),np.concatenate([I,I.reshape(-1,3)[:,::-1].reshape(-1)+n])
        s.p.setdefault((grup,mat),[]).append((P,N,I))
def dis_yuz(P,T,cok,adim=.006):
    """önden bakışta çokgen içinde en öndeki üçgenler (iki yanda)"""
    q=np.asarray(cok); X,Yy=np.meshgrid(np.arange(q[:,0].min(),q[:,0].max(),adim),np.arange(q[:,1].min(),q[:,1].max(),adim)); u=np.stack([X.ravel(),Yy.ravel()],1); u=u[poli(u[:,0],u[:,1],q)<0]; O=np.zeros(len(T),bool)
    for sg in (1,-1):
        t=P[T]*[sg,1,1]; o=np.flatnonzero((t[:,:,2].mean(1)>1.2)&(t[:,:,0].max(1)>q[:,0].min())&(t[:,:,0].min(1)<q[:,0].max())&(t[:,:,1].max(1)>q[:,1].min())&(t[:,:,1].min(1)<q[:,1].max())); a,b,c=t[o,0],t[o,1],t[o,2]; d=(b[:,1]-c[:,1])*(a[:,0]-c[:,0])+(c[:,0]-b[:,0])*(a[:,1]-c[:,1]); d=np.where(np.abs(d)<1e-10,1e-10,d)
        for x,y in u:
            m=((b[:,1]-c[:,1])*(x-c[:,0])+(c[:,0]-b[:,0])*(y-c[:,1]))/d; n=((c[:,1]-a[:,1])*(x-c[:,0])+(a[:,0]-c[:,0])*(y-c[:,1]))/d; h=np.flatnonzero((m>=0)&(n>=0)&(m+n<=1))
            if len(h): O[o[h[np.argmax(m[h]*a[h,2]+n[h]*b[h,2]+(1-m[h]-n[h])*c[h,2])]]]=True
    return O
def yaz(yol):
    ad=os.path.basename(yol)[:-4]; g=glt.G(yol); j=g.j; b=bytearray(g.bufs[0]); mats=[m['name'] for m in j['materials']]; A=Y()
    def acc(a,typ,hedef,mm=False):
        nonlocal b
        b+=b'\0'*(-len(b)%4); j['bufferViews'].append(dict(buffer=0,byteOffset=len(b),byteLength=a.nbytes,target=hedef)); b+=a.tobytes(); d=dict(bufferView=len(j['bufferViews'])-1,componentType={'float32':5126,'uint16':5123,'uint32':5125}[a.dtype.name],count=len(a),type=typ)
        if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
        j['accessors'].append(d); return len(j['accessors'])-1
    def mat(k):
        if k not in mats: mats.append(k); j['materials'].append(dict(name=k,doubleSided=True,pbrMetallicRoughness=dict(baseColorFactor=[.8,.8,.8,1.])))
        return mats.index(k)
    ind=lambda T: acc(T.reshape(-1).astype(np.uint32),'SCALAR',34963); gov=None; say={}
    for no in j['nodes']:
        if 'mesh' not in no: continue
        me=j['meshes'][no['mesh']]; duz=not any(k in no for k in ('matrix','rotation','scale','translation')); ek=[]
        if no.get('name')=='Body': gov=me
        for p in me['primitives']:
            k=mats[p.get('material',0)]; P=g.acc(p['attributes']['POSITION']).astype(float); N=g.acc(p['attributes']['NORMAL']).astype(float); T=g.acc(p['indices']).reshape(-1,3).astype(np.int64); f=None
            if not duz: continue
            if k=='led' and ad in MERCEK:
                x,y,r=MERCEK[ad]; c=P[T].mean(1); f=(np.abs(np.abs(c[:,0])-x)<.09)&(np.abs(c[:,1]-y)<.07)&(c[:,2]>1.8)
                if f.any(): p['indices']=ind(T[~f]); say['atılan']=int(f.sum()); kz=P[T[f]][...,2].max(); kubbe(A,'led',x,y,kz-.004,r*.62,r*.30); kubbe(A,'housing',x,y,kz-.010,r*1.02,.006)
                continue
            if ad in YUZ: A.p.setdefault(('Body',k),[]).append((P,N,T)); continue
            if k=='glass': c=P[T].mean(1); f=(c[:,2]>1.2)&(c[:,1]<.9)&(np.abs(c[:,0])>.25)
            elif k=='black' and ad in KAPAK: f=dis_yuz(P,T,KAPAK[ad])
            if f is not None and f.any():
                ek.append(dict(p,indices=ind(T[f]),material=mat('clear'))); p['indices']=ind(T[~f]); A.p.setdefault(('Body','clear'),[]).append((P,N,T[f])); say['clear']=say.get('clear',0)+int(f.sum())
        me['primitives']=[p for p in me['primitives'] if j['accessors'][p['indices']]['count']]+ek   # boş parça içe aktarmayı bozar
    for pts,en in LED[ad]: hat(A,'drl',pts,'z',en,.0022,.018,True,YUZ.get(ad,('clear',)),sic=.09)
    for (q,k),l in list(A.p.items()):
      if k!='drl' and not (k in ('led','housing') and ad in MERCEK): continue
      for P,N,I in (l if k!='housing' else l[-1:]):
        P,N,I=np.asarray(P),np.asarray(N),np.asarray(I).reshape(-1); gov['primitives'].append(dict(attributes=dict(POSITION=acc(P.astype(np.float32),'VEC3',34962,True),NORMAL=acc(N.astype(np.float32),'VEC3',34962),TEXCOORD_0=acc(np.zeros((len(P),2),np.float32),'VEC2',34962)),indices=ind(I),material=mat(k))); say[k]=say.get(k,0)+len(I)//3
    b+=b'\0'*(-len(b)%4); j['buffers']=[dict(byteLength=len(b))]; js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
    open(yol,'wb').write(b'glTF'+struct.pack('<III',2,28+len(js)+len(b),len(js))+b'JSON'+js+struct.pack('<I',len(b))+b'BIN\0'+bytes(b)); return say
if __name__=='__main__':
    for f in sys.argv[1:]: print(f,yaz(f))
