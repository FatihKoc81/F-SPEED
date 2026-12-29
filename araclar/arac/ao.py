"""Araç gövdelerine köşe rengi olarak ortam gölgesi (AO) yazar: python3 ao.py a.glb [b.glb ...]  (dosyanın üstüne; COLOR_0.r)
Hava girişleri, cam altları, çamurluk içleri ve panel araları kararır; oyunda boya gölgelendiricisi ve ortak malzemeler okur."""
import sys, json, struct, numpy as np, glt, sahne
SAYDAM=('glass','clear')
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
        b+=b'\0'*(-len(b)%4); j['bufferViews'].append(dict(buffer=0,byteOffset=len(b),byteLength=len(c4)*4,target=34962)); b+=c4.tobytes()
        j['accessors'].append(dict(bufferView=len(j['bufferViews'])-1,componentType=5121,count=len(c4),type='VEC4',normalized=True)); pr['attributes']['COLOR_0']=len(j['accessors'])-1; oz.append((mats[m],float(yum.mean())))
    b+=b'\0'*(-len(b)%4); j['buffers']=[dict(byteLength=len(b))]; js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
    open(yol,'wb').write(b'glTF'+struct.pack('<III',2,28+len(js)+len(b),len(js))+b'JSON'+js+struct.pack('<I',len(b))+b'BIN\0'+bytes(b)); return oz
if __name__=='__main__':
    for f in sys.argv[1:]: print(f.split('/')[-1],[(m,round(v,2)) for m,v in yaz(f)][:6])
