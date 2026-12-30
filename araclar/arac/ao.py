"""Araç gövdelerine köşe rengi olarak ortam gölgesi (AO) yazar: python3 ao.py a.glb [b.glb ...]  (dosyanın üstüne; COLOR_0.r)
Hava girişleri, cam altları, çamurluk içleri ve panel araları kararır; oyunda boya gölgelendiricisi ve ortak malzemeler okur."""
import sys, json, struct, numpy as np, glt, sahne
SAYDAM=('glass','clear')
# far ışığının merkezi (|x|, y, z); yazılmayanlar led/drl parçalarından bulunur
FAR=dict(trailforge=(.53,.96,1.93),kaya=(.63,.74,2.02),ironclad=(.80,1.09,2.84),goliath=(.68,.98,2.76),pasa=(.68,.90,2.37),bozkir=(.74,.88,2.14),kale=(.76,.84,2.06),asteron9r=(.69,.62,1.84),heritage72=(.72,.57,2.09),atmaca=(.70,.85,2.04))
def isiklar(ps,mats,ad):
    """HL (far) ve TL (stop) düğümleri: oyunda parıltı buraya konur"""
    o={}
    for ucu,ms,on in(('HL',('led','drl'),1),('TL',('tail',),-1)):
        c=[];a=[]
        for n,m,P,N,U,I,_,_ in ps:
            if n!='Body' or mats[m] not in ms: continue
            t=P[I.reshape(-1,3)]; q=t.mean(1); s=(q[:,2]*on>1.2)&(q[:,1]<1.4); q[:,0]=np.abs(q[:,0]); s&=q[:,0]>(.30 if on>0 else .22); c.append(q[s]); a.append((np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1)/2)[s])
        c=np.concatenate(c);a=np.concatenate(a); v=(c*a[:,None]).sum(0)/a.sum()
        if ucu=='HL' and ad in FAR: v=np.array(FAR[ad])
        for i,sx in enumerate((1,-1)): o[f'{ucu}_{i}']=[float(v[0]*sx),float(v[1]),float(v[2])]
    return o
def kenar(P,I):
    """gövde çizgisi: dışbükey kıvrımın eğriliği (1/m) köşe başına; yarıçapı 6 cm'den küçük kıvrımlar 0..1"""
    T=np.asarray(I).reshape(-1,3); q,g=np.unique(np.round(P/2e-4).astype(np.int64),axis=0,return_inverse=True); g=g.reshape(-1); G=g[T]; M=np.zeros((len(q),3)); M[g]=P; f=np.cross(M[G[:,1]]-M[G[:,0]],M[G[:,2]]-M[G[:,0]]); al=np.linalg.norm(f,axis=1); f=f/(al[:,None]+1e-15)
    e=np.concatenate([np.sort(G[:,[k,(k+1)%3]],1) for k in range(3)]); t=np.tile(np.arange(len(G)),3); uc=np.concatenate([G[:,(k+2)%3] for k in range(3)]); o=np.lexsort((e[:,1],e[:,0])); e,t,uc=e[o],t[o],uc[o]; k=np.flatnonzero((e[1:]==e[:-1]).all(1)&(al[t[1:]]>1e-9)&(al[t[:-1]]>1e-9)); a,b=t[k],t[k+1]; e=e[k]
    L=np.linalg.norm(M[e[:,0]]-M[e[:,1]],axis=1)+1e-6; th=np.arccos(np.clip((f[a]*f[b]).sum(1),-1,1)); dis=((M[uc[k+1]]-M[e[:,0]])*f[a]).sum(1)<0; h=(al[a]+al[b])/L/2; kp=np.where(dis&(th<1.9),th/np.maximum(h,.002),0)*np.clip((np.degrees(th)-3)/9,0,1)
    v=np.zeros(len(q)); w=np.zeros(len(q)); [np.add.at(v,e[:,i],np.minimum(kp,90)*L) for i in (0,1)]; [np.add.at(w,e[:,i],(kp>0)*L+1e-6) for i in (0,1)]; v=v/np.maximum(w,1e-12); en=np.zeros(len(q)); [np.maximum.at(en,e[:,i],np.minimum(kp,90)) for i in (0,1)]; v=.5*v+.5*en
    s=np.zeros(len(q));n=np.zeros(len(q)); [(np.add.at(s,e[:,i],v[e[:,1-i]]),np.add.at(n,e[:,i],1)) for i in (0,1)]; v=.6*v+.4*s/np.maximum(n,1); return np.clip((v-14)/36,0,1)[g]
def yaz(yol,spp=96,amax=.70):
    g=glt.G(yol); mats=[m['name'] for m in g.mats()]; S=sahne.Scene(); mid=S.mat(dict(col=[.5,.5,.5,1],rough=.9,metal=0.,two=True)); ps=g.parts()
    for n,m,P,N,U,I,_,_ in ps:
        if mats[m] in SAYDAM or n.startswith('Wing'): continue
        S.add(P,N,U,I,mid)
    j=g.j; b=bytearray(g.bufs[0]); k=0; oz=[]
    prims=[]
    def go(i):
        nd=j['nodes'][i]
        if 'mesh' in nd: prims.extend(p for p in j['meshes'][nd['mesh']]['primitives'] if p.get('mode',4)==4)
        for c in nd.get('children',[]): go(c)
    for r in j['scenes'][j.get('scene',0)]['nodes']: go(r)
    assert len(prims)==len(ps)
    tum=np.concatenate([p[2] for p in ps]); nor=np.concatenate([p[3] for p in ps])
    o=S.bake(tum+nor*.004,nor,spp=spp,mode='ao',amax=amax)[:,0]; k=0
    for (n,m,P,N,U,I,_,_),pr in zip(ps,prims):
        a=o[k:k+len(P)]; k+=len(P)
        # komşu köşelerle bir tur yumuşatma (kum gürültüsü ve tek köşelik lekeler gider)
        q,inv=np.unique(np.round(P,4),axis=0,return_inverse=True); inv=inv.reshape(-1); T=I.reshape(-1,3); t=inv[T]; s=np.zeros(len(q));w=np.zeros(len(q)); av=np.zeros(len(q)); c=np.bincount(inv,minlength=len(q)); av=np.bincount(inv,a,minlength=len(q))/np.maximum(c,1)
        for x in range(3): np.add.at(s,t[:,x],av[t[:,(x+1)%3]]+av[t[:,(x+2)%3]]); np.add.at(w,t[:,x],2)
        yum=.5*a+.5*np.where(w>0,s/np.maximum(w,1),av)[inv]
        if n.startswith('Wing'): yum=np.ones(len(P))
        c4=np.full((len(P),4),255,np.uint8); c4[:,:3]=(np.clip(yum,0,1)*255+.5).astype(np.uint8)[:,None]
        if mats[m]=='paint' and not n.startswith('Wing'): c4[:,1]=(kenar(P,I)*255+.5).astype(np.uint8)
        b+=b'\0'*(-len(b)%4); j['bufferViews'].append(dict(buffer=0,byteOffset=len(b),byteLength=len(c4)*4,target=34962)); b+=c4.tobytes()
        j['accessors'].append(dict(bufferView=len(j['bufferViews'])-1,componentType=5121,count=len(c4),type='VEC4',normalized=True)); pr['attributes']['COLOR_0']=len(j['accessors'])-1; oz.append((mats[m],float(yum.mean())))
    for ad,q in isiklar(ps,mats,yol.split('/')[-1][:-4]).items():
        j['nodes']=[n for n in j['nodes']]; j['nodes'].append(dict(name=ad,translation=q)); j['scenes'][j.get('scene',0)]['nodes'].append(len(j['nodes'])-1)
    b+=b'\0'*(-len(b)%4); j['buffers']=[dict(byteLength=len(b))]; js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
    open(yol,'wb').write(b'glTF'+struct.pack('<III',2,28+len(js)+len(b),len(js))+b'JSON'+js+struct.pack('<I',len(b))+b'BIN\0'+bytes(b)); return oz
if __name__=='__main__':
    for f in sys.argv[1:]: print(f.split('/')[-1],[(m,round(v,2)) for m,v in yaz(f)][:6])
