"""Jant modellerine tepe rengi işler: dışa bakan yüz ve dudak açık (tornalanmış metal), yanlar ve girintiler koyu.
Oyunda tek StandardMaterial3D yeter, ayrı gölgelendirici gerekmez. python3 jant_renk.py jant_*.glb (dosyanın üstüne)"""
import sys, json, struct, numpy as np, glt
def yum(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def yaz(yol):
    g=glt.G(yol); j=g.j; b=bytearray(g.bufs[0]); hep=[g.acc(p['attributes']['POSITION']) for m in j['meshes'] for p in m['primitives']]; R=max(np.hypot(P[:,1],P[:,2]).max() for P in hep); X=max(P[:,0].max() for P in hep); o=[]
    for m in j['meshes']:
        for p in m['primitives']:
            P=g.acc(p['attributes']['POSITION']).astype(float); N=g.acc(p['attributes']['NORMAL']).astype(float); r=np.hypot(P[:,1],P[:,2])/R; derin=yum(-.45,.0,(P[:,0]-X)/R)
            for es in (.80,.68,.56,.44,.32):      # kavisli kollarda eşik gevşer
                dis=yum(es,es+.15,N[:,0]); k=np.maximum(dis*yum(.20,.28,r)*derin,dis*yum(.90,.93,r))
                if (k>.5).mean()>=.08: break
            v=.045+.955*k; C=(np.clip(np.stack([v,v,v,np.ones_like(v)],1),0,1)*255+.5).astype(np.uint8)
            b+=b'\0'*(-len(b)%4); j['bufferViews'].append(dict(buffer=0,byteOffset=len(b),byteLength=C.nbytes,target=34962)); b+=C.tobytes(); j['accessors'].append(dict(bufferView=len(j['bufferViews'])-1,componentType=5121,normalized=True,count=len(C),type='VEC4')); p['attributes']['COLOR_0']=len(j['accessors'])-1; o.append(round(float((k>.5).mean()),2))
    b+=b'\0'*(-len(b)%4); j['buffers']=[dict(byteLength=len(b))]; js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
    open(yol,'wb').write(b'glTF'+struct.pack('<III',2,28+len(js)+len(b),len(js))+b'JSON'+js+struct.pack('<I',len(b))+b'BIN\0'+bytes(b)); return o
if __name__=='__main__':
    for f in sys.argv[1:]: print(f.split('/')[-1],yaz(f))
