"""python3 eklenti.py : MERIDIAN, VANGUARD, STORMLINE, AERION için uydurma plaka ve gövde içi karartma (assets/cars/ek/ek_<id>.glb)"""
import os,numpy as np,glt,arka
from arac import Arac
from ithal import yuz
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/assets/cars/'); os.makedirs(D+'ek',exist_ok=True)
#          plaka y, yazı, içerideki kara kutu (merkez, yarı boy)
E=dict(meridian=(.655,'34 FS 068',((0,.52,-.95),(.62,.18,.34))),vanguard=(.545,'34 FS 006',None),stormline=(.40,'34 FS 650',None),aerion=(.50,'34 FS 001',None))
for a,(y,t,k) in E.items():
    g=glt.G(D+a+'.glb'); mn=[m['name'] for m in g.mats()]; A=Arac(); B=Arac()
    for nm,mi,P,N,U,I,_,_ in g.parts():
        if nm=='Body': A.ek(mn[mi],P,N,I,False,'Body')
    z=yuz(A,[-.24,0,.24,-.24,0,.24],[y-.05]*3+[y+.05]*3,-1); print(a,z.round(3)); arka.plaka(B,y,t,z=float(z.min())+.004)
    if k: B.kut('mesh',*k,.02,ayna=False)
    B.alt=B.dolu=None; B.eye=(0,1,0); B.ex=[]; print(a,B.yaz(D+f'ek/ek_{a}.glb'))
