"""Kaya kitaplığı: Poly Haven taramaları (CC0) sadeleştirilir -> kaya.glb + dokular"""
import sys,glob; sys.path.insert(0,'/home/user/w/mod')
import glt,numpy as np
from doku import *
B='/home/user/cc0/polyhaven-models-nature'
L=[('ucurum','namaqualand_cliff_02',2600,None),('yamac','mountainside',2200,None),('yuz','rock_face_01',1300,None),('tas_a','rock_moss_set_01',650,'rock02'),('tas_b','rock_moss_set_01',650,'rock04')]
def main():
    W=glt.W(); mats=[]; 
    for ad,src,hedef,filt in L:
        p=glob.glob(f'{B}*/{src}/1k/*.gltf')[0]; g=glt.G(p); m=g.mats()
        if src not in mats:
            mats.append(src); a=m[0]; kay(a['alb'].convert('RGB'),f'kaya_{src}.jpg'); kay(a['nor'].convert('RGB'),f'kaya_{src}_n.jpg','nor')
        q=[x for x in g.parts() if not filt or filt in x[0]][0]; _,_,P,N,U,I=q[:6]; I=glt.simplify(P,I,hedef); k,inv=np.unique(I,return_inverse=True); P=P[k];N=N[k];U=U[k]; P=P-[(P[:,0].min()+P[:,0].max())/2,P[:,1].min(),(P[:,2].min()+P[:,2].max())/2]; print(ad,len(I)//3,(P.max(0)-P.min(0)).round(1), 'ort normal',N.mean(0).round(2))
        W.j['meshes'].append(dict(name=ad,primitives=[W.prim(P,N,U,inv,mats.index(src))])); W.j['nodes'].append(dict(name=ad,mesh=len(W.j['meshes'])-1)); W.j['scenes'][0]['nodes'].append(len(W.j['nodes'])-1)
    W.j['materials']=[dict(name=x) for x in mats]; W.save(D+'kaya.glb')
main()
