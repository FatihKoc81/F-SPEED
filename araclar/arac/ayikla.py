"""python3 ayikla.py : MERIDIAN, VANGUARD, STORMLINE ve AERION'da kalmış rozet/yazı ve tekerlek kalıntılarını siler (tekrar çalıştırmak zararsız)"""
import os,numpy as np,json,struct
# glb içindeki istenmeyen adaların (rozet, yazı, tekerlek kalıntısı) üçgenlerini siler; başka hiçbir şeye dokunmaz
def adalar(P,F):
    K=np.unique((P*2000).round().astype(int),axis=0,return_inverse=True)[1].reshape(-1); par=np.arange(K.max()+1); E=K[F]
    while True:
        mn=par[E].min(1); new=par.copy(); np.minimum.at(new,E.reshape(-1),np.repeat(mn,3)); new=new[new]
        if (new==par).all(): return par[E[:,0]]
        par=new
def ayikla(yol,cik,kural,listele=False):
    d=bytearray(open(yol,'rb').read()); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n]); o0=28+n
    M=[m['name'] for m in j['materials']]; top=0; W={}
    def yur(i,T):
        x=j['nodes'][i]; L=np.eye(4)
        if 'matrix' in x: L=np.array(x['matrix'],float).reshape(4,4).T
        else:
            q=x.get('rotation',[0,0,0,1]); a,b,c,w=q; R=np.array([[1-2*(b*b+c*c),2*(a*b-c*w),2*(a*c+b*w)],[2*(a*b+c*w),1-2*(a*a+c*c),2*(b*c-a*w)],[2*(a*c-b*w),2*(b*c+a*w),1-2*(a*a+b*b)]]); L[:3,:3]=R*np.array(x.get('scale',[1,1,1])); L[:3,3]=x.get('translation',[0,0,0])
        W[i]=T@L; [yur(k,W[i]) for k in x.get('children',[])]
    [yur(i,np.eye(4)) for i in j['scenes'][0]['nodes']]
    for ni,x in enumerate(j['nodes']):
        if 'mesh' not in x or ni not in W: continue
        for p in j['meshes'][x['mesh']]['primitives']:
            def ac(i,t,c):
                a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=o0+v.get('byteOffset',0)+a.get('byteOffset',0); return np.frombuffer(bytes(d[o:o+a['count']*c*np.dtype(t).itemsize]),t).reshape(-1,c),o,a
            P,_,_=ac(p['attributes']['POSITION'],np.float32,3); P=P@W[ni][:3,:3].T+W[ni][:3,3]
            ia=j['accessors'][p['indices']]; t={5125:np.uint32,5123:np.uint16}[ia['componentType']]; I,o,_=ac(p['indices'],t,1); F=I.reshape(-1,3).copy(); c=adalar(P,F.astype(int)); mal=M[p['material']]; ok=np.ones(len(F),bool)
            for k in np.unique(c):
                s=c==k; q=P[F[s]].reshape(-1,3); lo,hi=q.min(0),q.max(0)
                if kural(x.get('name',''),mal,(lo+hi)/2,hi-lo,int(s.sum())):
                    ok&=~s; top+=int(s.sum())
                    if listele: print(' sil',x.get('name'),mal,int(s.sum()),((lo+hi)/2).round(2),(hi-lo).round(2))
            if not ok.all():
                F[~ok]=0  # yozlaşmış üçgen: çizilmez
                G=np.concatenate([F[ok],F[~ok]]); d[o:o+G.nbytes]=G.tobytes(); m=max(int(ok.sum()),1)*3; ia['count']=m
    js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4); B=bytes(d[o0-8:]); out=b'glTF'+struct.pack('<II',2,20+len(js)+len(B))+struct.pack('<I',len(js))+b'JSON'+js+B; open(cik,'wb').write(out); print(cik,'silinen üçgen',top)
def kalinti(m,c,b,k): return m!='paint' and abs(c[0])>.5 and abs(c[1]-.05)<.42 and max(b)<.9 and k>=30 and min(abs(c[2]-1.36),abs(c[2]+1.36))<.32
def rozet(ad,m,c,b,k):
    if ad=='aerion': return m=='black' and k>300 and abs(c[0])<.02 and abs(c[2]+2.33)<.03 and abs(c[1]-.77)<.02
    if ad=='meridian': return m=='chrome' and abs(c[0])>.92 and .40<c[1]<.44 and -.58<c[2]<-.40
    return False
if __name__=='__main__':
    D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/assets/cars/')
    for a in ('meridian','vanguard','stormline','aerion'): ayikla(D+a+'.glb',D+a+'.glb',lambda n,m,c,b,k,a=a:rozet(a,m,c,b,k) or kalinti(m,c,b,k))
