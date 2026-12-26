"""python3 jgor.py out.jpg a.glb b.glb ... : jant önizleme"""
import sys,numpy as np,sahne,glt
from PIL import Image,ImageDraw
ims=[]
for f in sys.argv[2:]:
    g=glt.G(f); S=sahne.Scene(); S.sky=((.55,.6,.7),(.85,.87,.9),(.3,.3,.32)); S.sun((-.6,-.7,.35),(2.4,2.3,2.2),.15)
    m=S.mat(dict(col=[.75,.76,.78,1],rough=.25,metal=1.,alb=None)); k=S.mat(dict(col=[.03,.03,.03,1],rough=.9,metal=0.,alb=None))
    for nm,mi,P,N,U,I,_,_ in g.parts(): S.add(P,N,U,I,m)
    a=np.linspace(0,2*np.pi,49)[:-1]; o=np.c_[np.zeros(48),np.sin(a),np.cos(a)]; P=np.concatenate([o*.9-[.3,0,0],o*0-[.3,0,0]]); I=np.array([[i,(i+1)%48,48+i] for i in range(48)]).reshape(-1); S.add(P,np.tile([1.,0,0],(96,1)),np.zeros((96,2)),I,k)
    im=S.render(np.array([3.,.6,1.3]),np.zeros(3),fov=40,size=(400,400),spp=12).convert('RGB'); ImageDraw.Draw(im).text((6,6),f.split('/')[-1],(255,0,0)); ims.append(im)
W=Image.new('RGB',(2000,400*((len(ims)+4)//5))); [W.paste(im,((i%5)*400,(i//5)*400)) for i,im in enumerate(ims)]; W.save(sys.argv[1],quality=88)
