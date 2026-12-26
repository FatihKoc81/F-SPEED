"""NORVEX YILDIRIM E: elektrikli süper spor. Gövde: 'Hypercar', drcollect/collect-cars, CC-BY 4.0; tekerlekleri çıkarıldı, sadeleştirildi, malzemeleri oyuna uyarlandı."""
import sys
import numpy as np, glt, hiper
from arac import Arac
K='/home/user/sk/drc/models/full/hypercar.glb'
MAT=dict(Paint_SatinGraphite='paint',Trim_Black='black',Carbon_Dark='carbon',Glass_DarkTint='glassd',Hypercar_IntakeBlack='mesh',Light_White='drl',Light_Red='tail')
def yildirim():
    A=Arac(); g=glt.G(K); mn=[m['name'] for m in g.j['materials']]; b={}
    for nm,mi,P,N,U,I,_,_ in g.parts():
        if 'Wheel' in nm: continue
        gr='Wing1' if ('Wing' in nm or 'Pylon' in nm) else 'Body'; b.setdefault((gr,MAT[mn[mi]]),[]).append((np.asarray(P,float),np.asarray(N,float),np.asarray(I).reshape(-1)))
    top=sum(len(i)//3 for L in b.values() for _,_,i in L); oran=min(1,50000/top)
    for (gr,m),L in b.items():
        for P,N,I in L:
            n=len(I)//3
            if n>400:
                hed=max(300,int(n*oran)); I2=glt.simplify(P,I,hed,maxe=.004); I=I2 if len(I2) else I
            I,P,N=glt.compact(np.asarray(I),P,N); A.ek(m,P,N,I,False,gr)
    A.alt=A.dolu=None; A.ex=[]; A.eye=(.33,.98,-.10); hiper.kanat(A,0,1.27,-2.20,x=.90,c=.16,ucy=.08,ayak='yok',mat='carbon',uc='carbon'); A.kut('black',(.45,1.12,-2.12),(.010,.15,.06),.006,grup='Wing2')
    return A,dict(aks=3.23,w=1.02,teker=.40,zf=2.36,zr=-2.36,kay=.175)
