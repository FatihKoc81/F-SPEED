"""python3 gor3.py cikti.jpg yaw a.glb b.glb ... : malzeme adına göre renkli yakın ön izleme"""
import sys,numpy as np
sys.path.insert(0,'/home/user/w/mod')
import sahne,glt
from PIL import Image
from gor3r import R
ims=[]
for path in sys.argv[3:]:
    S=sahne.Scene(); S.sky=((.55,.6,.7),(.85,.87,.9),(.3,.3,.32)); S.sun((.35,-.8,.5),(2.4,2.3,2.2),.15); g=glt.G(path); mn=[m['name'] for m in g.mats()]; M={}; lo=np.full(3,9.);hi=-lo
    for nm,mi,P,N,U,I,_,_ in g.parts():
        k=mn[mi]; c=R.get(k,(.12,.12,.12,0,.6)); M.setdefault(k,None)
        if M[k] is None: M[k]=S.mat(dict(col=[*c[:3],1],rough=c[4],metal=c[3],alb=None))
        S.add(P,N,U,I,M[k]); lo=np.minimum(lo,P.min(0)); hi=np.maximum(hi,P.max(0))
    sahne.ground(S,lo[1],size=30,col=(.18,.18,.2),rough=.6); y=np.radians(float(sys.argv[2])); c=np.array([0,.80,lo[2]+.6]); e=c+4.3*np.array([np.sin(y)*.97,.22,np.cos(y)*.97]); ims.append(S.render(e,c,fov=38,size=(640,430),spp=12))
n=len(ims); k=2 if n>1 else 1; W=Image.new('RGB',(640*k,430*((n+k-1)//k))); [W.paste(im.convert('RGB'),((i%k)*640,(i//k)*430)) for i,im in enumerate(ims)]; W.save(sys.argv[1],quality=90)
