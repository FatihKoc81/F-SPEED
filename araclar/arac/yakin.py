"""python3 yakin.py out.jpg model.glb x,y,z,uzaklik,yaw,pitch ... : yakın çekim (rozet/yazı aramak için)"""
import sys,numpy as np,sahne,glt
from gor3r import R
from PIL import Image
g=glt.G(sys.argv[2]); S=sahne.Scene(); S.sky=((.55,.6,.7),(.85,.87,.9),(.3,.3,.32)); S.sun((.35,-.8,.5),(2.4,2.3,2.2),.15); mn=[m['name'] for m in g.mats()]; M={}
for nm,mi,P,N,U,I,_,_ in g.parts():
    if nm.startswith('Wing') or mn[mi]=='clear': continue
    c=R.get(mn[mi],(.12,.12,.12,0,.6)); 
    if mn[mi] not in M: M[mn[mi]]=S.mat(dict(col=[*c[:3],1],rough=c[4],metal=c[3],alb=None))
    S.add(P,N,U,I,M[mn[mi]])
ims=[]
for a in sys.argv[3:]:
    x,y,z,u,yw,pt=map(float,a.split(',')); y0,p0=np.radians(yw),np.radians(pt); c=np.array([x,y,z]); ims.append(S.render(c+u*np.array([np.sin(y0)*np.cos(p0),np.sin(p0),np.cos(y0)*np.cos(p0)]),c,fov=40,size=(640,400),spp=12).convert('RGB'))
W=Image.new('RGB',(1280,400*((len(ims)+1)//2))); [W.paste(im,((i%2)*640,(i//2)*400)) for i,im in enumerate(ims)]; W.save(sys.argv[1],quality=88)
