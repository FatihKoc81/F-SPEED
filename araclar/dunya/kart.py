"""Dal kartı pişirici: kaynak ağaçtan küre içindeki yaprak/dalları dik izdüşümle (renk, normal, alfa) çizer"""
import sys,os,glob,struct,subprocess,tempfile,numpy as np
sys.path.insert(0,'/home/user/w/mod')
from PIL import Image
import glt,hdr
B='/home/user/cc0/polyhaven-models-nature'
def ras(tris,tex,W,H,SS=3):
    """tris: list (P(n,3,3) piksel+z, N, UV, AO, texid, renk)"""
    f,p=tempfile.mkstemp()
    with os.fdopen(f,'wb') as o:
        o.write(struct.pack('<4i',W,H,SS,len(tex)))
        for t in tex: a=np.asarray(t.convert('RGBA'),np.uint8); o.write(struct.pack('<2i',a.shape[1],a.shape[0])); o.write(a.tobytes())
        n=sum(len(t[0]) for t in tris); o.write(struct.pack('<i',n))
        for P,N,U,A,ti,c in tris:
            a=np.zeros((len(P),31),np.float32)
            for i in range(3): a[:,9*i:9*i+3]=P[:,i]; a[:,9*i+3:9*i+6]=N[:,i]; a[:,9*i+6:9*i+8]=U[:,i]; a[:,9*i+8]=A[:,i]
            a[:,27]=np.full(len(P),ti,np.int32).view(np.float32); a[:,28:31]=c; o.write(a.tobytes())
    subprocess.run(['/home/user/w/mod/ras',p,p+'o'],check=True); r=np.fromfile(p+'o',np.float32).reshape(H,W,8); os.remove(p); os.remove(p+'o'); return r
_K={}
def kaynak(ad,filt=None):
    if (ad,filt) in _K: return _K[ad,filt]
    g=glt.G(glob.glob(f'{B}*/{ad}/1k/*.gltf')[0]); m=g.mats(); tex=[]; out=[]; tid={}
    for n,mi,P,N,U,I,_,_ in g.parts():
        if filt and filt not in n: continue
        if mi not in tid: tid[mi]=len(tex) if m[mi]['alb'] is not None else -1; tex+= [m[mi]['alb']] if m[mi]['alb'] is not None else []
        T=I.reshape(-1,3); out.append((P[T].astype(np.float32),N[T].astype(np.float32),U[T].astype(np.float32),tid[mi],m[mi]['name']))
    _K[ad,filt]=(out,tex); return out,tex
def baz(bak,ust=(0,1,0)):
    z=np.array(bak,float); z/=np.linalg.norm(z); x=np.cross(ust,z); x/=np.linalg.norm(x); return np.stack([x,np.cross(z,x),z])
def kart(ad,c,r,bak,ust=(0,1,0),px=512,SS=3,filt=None,yalniz=None,kok=None):
    """c merkez, r yarıçap (m), bak kameraya doğru yön, ust kartın yukarısı"""
    src,tex=kaynak(ad,filt); M=baz(bak,ust); tr=[]
    for P,N,U,t,mn in src:
        if yalniz and yalniz not in mn: continue
        ce=P.mean(1)-c; q=(ce**2).sum(1)<r*r*(1.0); 
        if not q.any(): continue
        p=(P[q]-c)@M.T; p[...,0]=(p[...,0]/r*.5+.5)*px; p[...,1]=(.5-p[...,1]/r*.5)*px
        n=N[q]@M.T; tr.append((p.astype(np.float32),n.astype(np.float32),U[q],np.ones(p.shape[:2],np.float32),t,(1,1,1)))
    return ras(tr,tex,px,px,SS)
def png(r,ad,zemin=None):
    a=np.concatenate([hdr.srgb(r[...,:3]),r[...,7:8]],-1); Image.fromarray((a*255).astype(np.uint8)).save(ad)
