"""python3 gor4.py cikti.jpg yaw,yaw a.glb b.glb ... : bütün araç, basit tekerlekle, malzeme adına göre renkli ön izleme (Wing1/Wing2 çizilmez)"""
import sys,os,re,numpy as np
import sahne,glt
from PIL import Image,ImageDraw
import gor3r
R=gor3r.R
def cek(path,yaw,boya,gen=640):
    S=sahne.Scene(); S.sky=((.55,.6,.7),(.85,.87,.9),(.3,.3,.32)); S.sun((.35,-.8,.5),(2.4,2.3,2.2),.15); g=glt.G(path); mn=[m['name'] for m in g.mats()]; M={}; lo=np.full(3,9.);hi=-lo; V=[]
    for nm,mi,P,N,U,I,_,_ in g.parts():
        if nm.startswith('Wing') or mn[mi]=='clear': continue
        k=mn[mi]; c=R.get(k,(.12,.12,.12,0,.6)); c=(*boya,0.,.25) if k=='paint' else c
        if k not in M: M[k]=S.mat(dict(col=[*c[:3],1],rough=c[4],metal=c[3],alb=None))
        S.add(P,N,U,I,M[k]); lo=np.minimum(lo,P.min(0)); hi=np.maximum(hi,P.max(0)); 
        if k in('paint','black','trim','liner'): V.append(P)
    sahne.ground(S,-.05,size=30,col=(.18,.18,.2),rough=.6)
    y=np.radians(yaw); c=np.array([0,(hi[1])*.42,(lo[2]+hi[2])/2]); s=max(hi[2]-lo[2],3.8); e=c+s*1.18*np.array([np.sin(y)*.97,.24,np.cos(y)*.97]); return S.render(e,c,fov=36,size=(gen,int(gen*.56)),spp=10).convert('RGB')
if __name__=='__main__':
    from concurrent.futures import ThreadPoolExecutor
    ys=[float(a) for a in sys.argv[2].split(',')]; F=sys.argv[3:]; BO=[(.45,.03,.03),(.04,.10,.45),(.55,.56,.58),(.05,.05,.055),(.03,.30,.30),(.25,.28,.12)]
    J=[(f,y,BO[i%6]) for i,f in enumerate(F) for y in ys]
    with ThreadPoolExecutor(4) as ex: ims=list(ex.map(lambda a: cek(*a),J))
    k=len(ys)*(2 if len(F)>2 else 1); w,h=ims[0].size; W=Image.new('RGB',(w*k,h*((len(ims)+k-1)//k)))
    for i,im in enumerate(ims): ImageDraw.Draw(im).text((6,4),os.path.basename(J[i][0]),fill=(200,30,0)); W.paste(im,((i%k)*w,(i//k)*h))
    W.save(sys.argv[1],quality=88)
