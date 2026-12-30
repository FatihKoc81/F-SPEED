"""Hazır glb'nin boya parçalarında köşe normallerini yüzeyden yeniden hesaplar: python3 normal.py a.glb [açı]   (dosyanın üstüne; sonra ao.py çalıştır)"""
import sys, json, struct, numpy as np, glt
from ithal import puruzsuz
def yaz(yol,aci=38):
    g=glt.G(yol); j=g.j; b=bytearray(g.bufs[0]); mats=[m['name'] for m in g.mats()]
    def acc(a,typ,hedef,mm=False):
        nonlocal b
        b+=b'\0'*(-len(b)%4); j['bufferViews'].append(dict(buffer=0,byteOffset=len(b),byteLength=a.nbytes,target=hedef)); b+=a.tobytes(); d=dict(bufferView=len(j['bufferViews'])-1,componentType={'float32':5126,'uint16':5123,'uint32':5125}[a.dtype.name],count=len(a),type=typ)
        if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
        j['accessors'].append(d); return len(j['accessors'])-1
    for me in j['meshes']:
        for p in me['primitives']:
            if mats[p.get('material',0)]!='paint': continue
            P=g.acc(p['attributes']['POSITION']).astype(float); I=g.acc(p['indices']).reshape(-1).astype(np.int64); P,N,I=puruzsuz(P,I,aci); U=np.stack([P[:,2],P[:,1]],1)
            p['attributes']=dict(POSITION=acc(P.astype(np.float32),'VEC3',34962,True),NORMAL=acc(N.astype(np.float32),'VEC3',34962),TEXCOORD_0=acc(U.astype(np.float32),'VEC2',34962)); i=I.astype(np.uint16 if len(P)<65535 else np.uint32); p['indices']=acc(i,'SCALAR',34963)
    b+=b'\0'*(-len(b)%4); j['buffers']=[dict(byteLength=len(b))]
    # kullanılmayan görünümler atılır
    kul=set()
    for me in j['meshes']:
        for p in me['primitives']: kul|=set(p['attributes'].values())|{p['indices']}
    kul=sorted(kul); yb=bytearray(); bv=[]; ac=[]; es={}
    for k in kul:
        a=dict(j['accessors'][k]); v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); nc=glt.NC[a['type']]; dt=np.dtype(glt.CT[a['componentType']]); st=v.get('byteStride') or dt.itemsize*nc
        r=np.frombuffer(bytes(b),np.uint8,count=st*(a['count']-1)+dt.itemsize*nc,offset=o); r=r[(np.arange(a['count'])[:,None]*st+np.arange(dt.itemsize*nc)[None])].tobytes(); yb+=b'\0'*(-len(yb)%4); bv.append(dict(buffer=0,byteOffset=len(yb),byteLength=len(r),target=v.get('target',34962))); yb+=r; a['bufferView']=len(bv)-1; a.pop('byteOffset',None); ac.append(a); es[k]=len(ac)-1
    for me in j['meshes']:
        for p in me['primitives']: p['attributes']={x:es[y] for x,y in p['attributes'].items()}; p['indices']=es[p['indices']]
    j['accessors']=ac; j['bufferViews']=bv; yb+=b'\0'*(-len(yb)%4); j['buffers']=[dict(byteLength=len(yb))]; js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
    open(yol,'wb').write(b'glTF'+struct.pack('<III',2,28+len(js)+len(yb),len(js))+b'JSON'+js+struct.pack('<I',len(yb))+b'BIN\0'+bytes(yb))
if __name__=='__main__':
    for f in sys.argv[1:]: yaz(f); print(f)
