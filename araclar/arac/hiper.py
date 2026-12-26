"""Orta motorlu süper sporlar (kendi tasarımımız): zevran, asteron9r, fr1, norvex"""
import suv as _s
from suv import *
def silecek(*a): pass
def hiper(T):
    A=Arac(); rw=T.get('teker',.36); wb=1.355; w=1.02; zf,zr=T.get('zf',2.30),T.get('zr',-2.32); yt=T.get('tavan',1.13); ra=rw+.055
    yan=yuvar(T.get('yan',[(zr+.02,.44),(zr+.16,.24),(-1.1,.115),(1.2,.115),(zf-.12,.115),(zf,.19),(zf-.03,.36),(1.80,.565),(1.10,.69),(.70,.735),(-.6,.78),(-1.6,.83),(zr+.05,.865),(zr,.72)]),[.08,.10,.05,.05,.04,.05,.09,.25,.2,.2,.2,.2,.03,.06])
    pl=np.array(T.get('plan',[(zr,.90),(zr+.2,.97),(-1.35,.985),(-.60,.90),(.25,.845),(.80,.90),(1.35,.965),(1.95,.885),(zf-.06,.72),(zf,.60)]),float)
    kab=yuvar(T.get('kabin',[(1.22,.58),(.52,.955),(.16,1.095),(-.22,yt),(-.72,1.075),(-1.55,.865),(-1.95,.76)]),[.01,.3,.35,.4,.5,.4,.01])
    kp=np.array([(-1.95,.30),(-1.2,.46),(-.5,.66),(.1,.715),(.7,.69),(1.25,.56)],float)
    def alt(p):
        z,y,x=p[:,2],p[:,1],p[:,0]; W=np.interp(z,pl[:,0],pl[:,1])-.10*np.clip((.42-y)/.30,0,1)**2*np.exp(-((z+.1)/1.0)**2)-.06*np.clip((y-.60)/.25,0,1.4)**1.6
        d=smax(poli(z,y,yan),x-W,.07)
        for a,pay,x0,uz in ((wb,T.get('on_cam_pay',.125),.60,.10),(-wb,T.get('ar_cam_pay',.155),.56,.28)):
            q=z-a; q=np.where((q*np.sign(a))<0,q/1.35,q/(1.0+uz)); r=np.sqrt(q**2+(y-rw)**2)-rw-pay; d=smin(d,smax(smax(smax(r,x-w+.10*np.clip((y-rw-.18)/.3,0,1)**1.5,.06),x0-x,.10),.20-y,.05),.11)
        return d
    def kabin(p): W=np.interp(p[:,2],kp[:,0],kp[:,1]); return smax(poli(p[:,2],p[:,1],kab),p[:,0]-(W-.42*np.maximum(p[:,1]-.72,0)-.35*np.maximum(p[:,1]-.95,0)),.09)
    def dolu(p): return smin(alt(p),kabin(p),.045)
    def kemer(p,pay=0.): return np.minimum(*[np.maximum(np.sqrt((p[:,2]-a)**2+(p[:,1]-rw)**2)-ra-pay,(w-.40)-p[:,0]) for a in (wb,-wb)])
    # yan hava girişi: kapı arkasında öne açılan derin oyuk
    g=yuvar(T.get('giris',[(-.98,.70),(-.42,.62),(-.12,.40),(-.30,.30),(-.92,.34)]),[.05,.06,.05,.06,.08])
    def giris(p,pay=0.): return np.maximum(poli(p[:,2],p[:,1],g)-pay,(.905-.26*np.clip((-.10-p[:,2])/.8,0,1))-p[:,0])
    on=T['on_oyuk']
    def oy(p): 
        d=np.full(len(p),9.)
        for P,der in on: d=np.minimum(d,np.maximum(poli(p[:,0],p[:,1],np.array(P,float)),(np.interp(p[:,0],pl[::-1][:,1],pl[::-1][:,0])-der)-p[:,2]))
        # kaput hava çıkışı
        d=np.minimum(d,np.maximum(kutu(np.stack([p[:,0],p[:,1]-(.60+(1.62-p[:,2])*.20),p[:,2]],1),(.31,0,1.60),(.17,.060,.12),.03),1.5-9*p[:,0]*0-p[:,2]*0-9)); return d
    camY=yuvar(T.get('cam',[(1.02,.795),(.50,.985),(.18,1.055),(-.16,1.075),(-.50,1.03),(-.70,.93),(-.60,.82)]),[.02,.1,.1,.1,.08,.05,.05]); on_c=np.array([(0,.70),(.60,.72),(.50,.90),(.40,1.035),(0,1.055)])
    def camb(p): return np.minimum(np.maximum(poli(p[:,2],p[:,1],camY),.34-p[:,0]),np.maximum(poli(p[:,0],p[:,1],np.concatenate([on_c,(on_c*[-1,1])[::-1]])),.18-p[:,2]))
    def ick(p): return np.maximum(kabin(p)+.06,.60-p[:,1])
    def govde(p):
        d=dolu(p); d=smax(d,-kemer(p),.012); d=smax(d,-giris(p),.018); d=np.maximum(d,-np.maximum(ick(p),-.62-p[:,2])); d=smax(d,-camb(p),.007); return smax(d,-oy(p),.012)
    A.govde=govde;A.dolu=dolu;A.alt=alt;A.kabin=kabin; k_=float(os.environ.get('KABA','1'))
    A.sdf('paint',govde,(0,.06,zr-.06),(w+.10,yt+.05,zf+.08),h=.0128*k_,hedef=T.get('ucgen',36000))
    A.sdf('glass',lambda p: np.maximum(np.maximum(kabin(p)+.012,camb(p)-.004),-(kabin(p)+.045)),(0,.6,-1.0),(.9,yt+.02,1.4),h=.0125,hedef=5000); A.cam_duzelt(kabin)
    A.sdf('mesh',lambda p: np.maximum(np.maximum(giris(p,-.002),dolu(p)+.05),-(giris(p,-.02))),(.55,.25,-1.05),(1,.75,-.05),h=.02,hedef=1200,ayna=False); q=A.p[('Body','mesh')].pop(); A.ek('mesh',*q)
    A.sdf('liner',lambda p: np.maximum(np.maximum(kemer(p,-.004),-kemer(p,-.03)),np.maximum(dolu(p)+.03,.10-p[:,1])),(0,0,zr),(w,1,zf),h=.028,hedef=2200)
    A.kut('under',(0,.115,-.02),(.62,.02,1.9),.01,ayna=False); A.kut('interior',(0,.60,.05),(.62,.04,.75),.02,ayna=False,grup='Interior'); A.kut('interior',(0,.70,.68),(.56,.07,.12),.04,ayna=False,grup='Interior'); A.kut('screen',(0,.80,.56),(.20,.05,.008),ayna=False,grup='Interior')
    A.sdf('seat',lambda p: smin(kutu(p,(.31,.55,-.10),(.21,.06,.24),.06),kutu(p,(.31,.76,-.40),(.20,.26,.06),.06),.05),(0,.4,-.6),(.7,1.1,.3),h=.028,hedef=900,grup='Interior')
    A.eye=(.31,.93,-.16)
    # karbon: ön bıçak, etek, arka difüzör
    zk=pl[::-1]; kes=lambda p,b: p[:,0]-(np.interp(p[:,2],pl[:,0],pl[:,1])+b)
    A.sdf('carbon',lambda p: smax(smax(np.abs(p[:,1]-.090)-.011,kes(p,.05),.01),np.maximum(p[:,2]-zf-.075,1.80-p[:,2]),.03),(0,.05,1.75),(1.08,.13,zf+.12),h=.0125,hedef=1500)
    if T.get('serit'): A.sdf(T['serit'],lambda p: np.maximum(np.maximum(np.abs(p[:,1]-.104)-.005,np.abs(kes(p,.044))-.010),np.maximum(p[:,2]-zf-.07,1.82-p[:,2])),(0,.09,1.78),(1.08,.12,zf+.12),h=.0085,hedef=900)
    A.kut('carbon',(.955,.135,-.02),(.055,.022,.90),.012); A.kut('carbon',(1.0,.175,-.80),(.012,.055,.14),.008); A.kut('carbon',(.93,.30,zf-.52),(.055,.006,.10),.004,M=don('z',.35)); A.kut('carbon',(.955,.42,zf-.60),(.040,.006,.09),.004,M=don('z',.35))
    A.sdf('carbon',lambda p: smax(kutu(p,(0,.30,zr+.12),(.80,.14,.16),.03),-np.maximum(np.maximum(p[:,0]-.62,p[:,1]-.30-.35*(zr+.12-p[:,2])),zr-.3-p[:,2]),.012),(0,.10,zr-.10),(.95,.50,zr+.34),h=.017,hedef=1600); [A.kut('carbon',(x,.215,zr+.06),(.006,.09,.16),.004) for x in (.12,.28,.44,.60)]
    return A
def kanat(A,zr,y,z,x=.90,c=.17,ucy=.10,ayak='kugu',mat='carbon',uc='paint',bk=.38,grup='Wing2'):
    """arka kanat: kambur profil, uç plakası, kuğu boynu ayak"""
    f=lambda p: smax(np.abs(p[:,1]-y-.05*(1-((p[:,2]-z)/c)**2)*0-.030*np.cos(np.clip((p[:,2]-z)/c,-1,1)*1.5)+.10*(p[:,2]-z)*-.6)-.014*np.clip(1.15-np.abs((p[:,2]-z)/c),.12,1),np.maximum(np.abs(p[:,2]-z)-c,p[:,0]-x),.006)
    A.sdf(mat,f,(0,y-.12,z-c-.03),(x+.03,y+.12,z+c+.03),h=.011,hedef=1800,grup=grup); A.kut(uc,(x+.008,y-.01,z),(.008,ucy,c+.03),.006,grup=grup)
    if ayak=='kugu':
        for (a,b) in (((y+.035,z+.02),(y+.075,z+.17)),((y+.075,z+.17),(.86,z+.30))): P=(bk,(a[0]+b[0])/2,(a[1]+b[1])/2); L=np.hypot(b[0]-a[0],b[1]-a[1]); A.kut('black',P,(.011,.045,L/2+.018),.006,M=don('x',np.arctan2(-(b[0]-a[0]),b[1]-a[1])),grup=grup)
    elif ayak=='duz': A.kut('black',(bk,(y+.86)/2,z+.05),(.010,(y-.86)/2+.03,.06),.006,grup=grup)
def dudak(A,z,x,y=None,mat='carbon'):
    """alçak bagaj dudağı (Wing1)"""
    q=np.array([[0,2.,z+.10],[0,2.,z]]); 
    for _ in range(80): q[:,1]-=np.clip(A.dolu(q),-.01,.3)
    y=q[:,1].max(); A.sdf(mat,lambda p: smax(kutu(np.stack([p[:,0],p[:,1]+.03*(p[:,0]/x)**2-.35*np.clip(z+.09-p[:,2],-.1,.2),p[:,2]],1),(0,y+.022,z+.06),(x,.030,.085),.012),-9+0*p[:,0],.004),(0,y-.08,z-.06),(x+.03,y+.14,z+.18),h=.0115,hedef=900,grup='Wing1')
def cephe(A,T):
    """ön ve yan ortak ince iş: panel çizgileri, ayna, silecek"""
    dl=A.dolu; A.cizgi('black',dl,[(0,.745,.92),(0,.45,.98),(0,.22,.72),(0,.20,-.22),(0,.50,-.34),(0,.80,-.52)],(-1,0,0)); A.cizgi('black',dl,[(.56,1.2,1.20),(.52,1.2,1.80),(.36,1.2,2.08),(0,1.2,2.10)],(0,-1,0)); A.kut('chrome',(.885,.655,-.16),(.012,.010,.06),.006)
    A.sil('black',(.66,.80,.70),(.90,.905,.66),.013,n=8); A.sdf(T.get('ayna','paint'),lambda p: kutu(p,(.955,.925,.655),(.085,.045,.055),.04),(.82,.84,.56),(1.07,1.0,.75),h=.014,hedef=400,ayna=False); q=A.p[('Body',T.get('ayna','paint'))].pop(); A.ek(T.get('ayna','paint'),*q); A.kut('chrome',(.955,.925,.602),(.070,.034,.004),.004)
    A.sil('black',(-.05,.735,1.13),(.42,.79,.98),.007,n=6,ayna=False)
    [A.kut('black',(0,.995-.056*i,-.92-.13*i),(.26-.02*i,.008,.055),.006,M=don('x',-.30),ayna=False) for i in range(5)]
def on_far(A,L,y0,y1,x0,x1):
    """açılı far camı: housing yaması + ışık çizgileri"""
    d=A.dolu; A.izgara('housing',d,x0,x1,y0,y1,14,6,(0,0,-1),.004)
    for a,b in L: A.cizgi('drl',d,[(a[0],a[1],3),(b[0],b[1],3)],(0,0,-1),en=.014,pay=.010)
IKILI=[([(-.1,.165),(.38,.165),(.31,.325),(-.1,.325)],.13),([(.50,.17),(.80,.17),(.86,.40),(.60,.34)],.16)]
def zevran():
    T=dict(on_oyuk=IKILI,serit='accent',ayna='carbon'); A=hiper(T); zf,zr=2.30,-2.32; d=A.dolu; cephe(A,T)
    A.kut('mesh',(0,.245,zf-.12),(.36,.075,.008),ayna=False); [A.kut('carbon',(0,.205+.045*i,zf-.075),(.33,.005,.03),.003,ayna=False) for i in range(3)]; A.izgara('mesh',d,.52,.84,.19,.38,6,5,(0,0,-1),-.09); on_far(A,[((.58,.545),(.88,.62)),((.58,.545),(.66,.485)),((.70,.545),(.76,.50)),((.80,.565),(.85,.52))],.47,.63,.56,.90); A.cizgi('drl',d,[(.50,.36,3),(.545,.20,3)],(0,0,-1),en=.022,pay=.012); A.cizgi('carbon',A.dolu,[(0,1.2,1.12),(0,1.2,2.20)],(0,-1,0),en=.20,pay=.004,ayna=False)
    kepce(A); kanat(A,zr,1.18,-2.20,x=.93); A.kut('accent',(.942,1.17,-2.20),(.004,.016,.19),.003,grup='Wing2'); stop(A,zr,'cizgi'); dudak(A,zr,.80); return A,dict(T,aks=2.71,w=1.02,teker=.36,zf=zf,zr=zr)
def kepce(A,y=1.12,z=.05):
    A.sdf('carbon',lambda p: smax(smax(poli(p[:,2],p[:,1],np.array([(z,y-.04),(z,y+.075),(z-.10,y+.085),(-1.05,.99),(-1.05,.93)])),p[:,0]-np.interp(p[:,2],[-1.05,z],[.05,.15]),.03),-kutu(p,(0,y+.030,z),(.125,.036,.12),.02),.008),(0,.9,-1.1),(.2,y+.12,z+.03),h=.012,hedef=1300); A.kut('mesh',(0,y+.03,z-.10),(.12,.032,.004),ayna=False)
def stop(A,zr,tur):
    d=A.alt; A.izgara('black',d,0,.86,.56,.74,18,6,(0,0,1),.004); A.izgara('mesh',d,0,.80,.45,.55,14,4,(0,0,1),.005)
    if tur=='cizgi': A.izgara('tail',d,0,.88,.735,.752,22,2,(0,0,1),.012); A.izgara('tail',d,.60,.88,.640,.655,8,2,(0,0,1),.012)
    elif tur=='halka':
        for x in (.50,.72): z=onz(A,x,.655,-1); halka(A,'tail',(x,.655),.040,.062,z-.014,yon=-1)
    elif tur=='y': [A.cizgi('tail',d,[(a[0],a[1],-3),(b[0],b[1],-3)],(0,0,1),en=.022,pay=.012) for a,b in (((.40,.655),(.62,.655)),((.62,.655),(.86,.745)),((.62,.655),(.84,.58)))]
    else: A.izgara('tail',d,.44,.88,.62,.70,10,3,(0,0,1),.012); [A.izgara('black',d,x-.006,x+.006,.61,.71,2,3,(0,0,1),.016) for x in (.55,.66,.77)]
    for x in (.10,): A.sil('chrome',(x,.505,zr+.10),(x,.505,zr-.045),.062,n=24); A.sil('mesh',(x,.505,zr-.044),(x,.505,zr-.047),.050,n=22)
    A.kut('lens',(0,.36,zr-.05),(.05,.02,.01),.006,ayna=False); A.ex=[(.10,.505,zr-.05),(-.10,.505,zr-.05)]
def asteron9r():
    T=dict(on_oyuk=[([(-.1,.165),(.28,.165),(.22,.29),(-.1,.29)],.13),([(.40,.17),(.82,.17),(.86,.36),(.50,.40)],.15)],ayna='carbon',on_cam_pay=.14); A=hiper(T); zf,zr=2.30,-2.32; d=A.dolu; cephe(A,T)
    A.kut('mesh',(0,.23,zf-.12),(.26,.06,.008),ayna=False); A.izgara('mesh',d,.42,.84,.19,.38,6,5,(0,0,-1),-.09); on_far(A,[((.56,.50),(.90,.655)),((.62,.50),(.88,.605))],.47,.665,.56,.91); A.cizgi('drl',d,[(.42,.40,3),(.46,.19,3)],(0,0,-1),en=.020,pay=.012); A.cizgi('carbon',A.dolu,[(.20,1.2,1.15),(.13,1.2,2.16)],(0,-1,0),en=.12,pay=.004)
    kepce(A); kanat(A,zr,1.21,-2.18,x=.96,ucy=.13,uc='carbon'); stop(A,zr,'halka'); dudak(A,zr,.80); return A,dict(T,aks=2.71,w=1.02,teker=.36,zf=zf,zr=zr)
def fr1():
    zf,zr=2.36,-2.46; T=dict(zf=zf,zr=zr,on_oyuk=[([(-.1,.165),(.30,.165),(.44,.34),(-.1,.27)],.13),([(.52,.17),(.80,.17),(.84,.42),(.66,.36)],.18)],serit='glow',ayna='carbon',tavan=1.10,ar_cam_pay=.17); A=hiper(T); d=A.dolu; cephe(A,T)
    A.kut('mesh',(0,.245,zf-.125),(.42,.08,.008),ayna=False); A.izgara('mesh',d,.54,.82,.19,.38,6,5,(0,0,-1),-.09); on_far(A,[((.60,.50),(.75,.545)),((.75,.545),(.91,.65)),((.75,.545),(.89,.535))],.465,.665,.57,.92); A.cizgi('drl',d,[(.47,.33,3),(.51,.19,3)],(0,0,-1),en=.022,pay=.012)
    A.sdf('carbon',lambda p: np.maximum(np.abs(A.dolu(p)-.003)-.009,np.maximum(p[:,0]-np.interp(p[:,2],[1.1,2.0],[.44,.20]),np.abs(p[:,2]-1.58)-.46)),(0,.4,1.08),(.5,.85,2.08),h=.0115,hedef=2600); A.sdf('black',lambda p: np.maximum(np.abs(A.kabin(p)-.002)-.007,np.maximum(1.045-p[:,1]-.10*np.clip(-.6-p[:,2],0,1),np.abs(p[:,2]+.45)-.72)),(0,.92,-1.2),(.7,1.15,.3),h=.0115,hedef=1600)
    A.sdf('carbon',lambda p: smax(poli(p[:,2],p[:,1],np.array([(-.62,1.04),(-1.35,1.13),(-2.28,1.15),(-2.34,.86),(-1.6,.84)])),p[:,0]-.012,.006),(0,.8,-2.4),(.05,1.2,-.5),h=.012,hedef=500)
    kanat(A,zr,1.18,-2.36,x=.97,ucy=.12,uc='carbon',ayak='duz',bk=.55); stop(A,zr,'y'); dudak(A,zr,.80); return A,dict(T,aks=2.71,w=1.02,teker=.36,zf=zf,zr=zr)
def norvex():
    zf,zr=2.34,-2.52; T=dict(zf=zf,zr=zr,on_oyuk=[([(-.1,.17),(.50,.17),(.46,.30),(-.1,.26)],.13),([(.58,.18),(.80,.18),(.86,.44),(.70,.34)],.18)],giris=[(-.98,.72),(-.55,.66),(-.05,.34),(-.30,.27),(-.92,.40)],ayna='paint',tavan=1.115,ar_cam_pay=.145); A=hiper(T); d=A.dolu; cephe(A,T)
    A.kut('mesh',(0,.23,zf-.125),(.48,.06,.008),ayna=False); A.izgara('mesh',d,.60,.83,.20,.40,6,5,(0,0,-1),-.09); on_far(A,[((.54,.485),(.93,.625))],.455,.64,.54,.92); [A.izgara('led',d,x-.022,x+.022,.505+.36*(x-.62),.535+.36*(x-.62),3,3,(0,0,-1),.010) for x in (.66,.74,.82)]; A.cizgi('drl',d,[(.55,.44,3),(.60,.19,3)],(0,0,-1),en=.018,pay=.012)
    kanat(A,zr,1.20,-2.42,x=.92,c=.15,ucy=.07,ayak='duz',mat='carbon',uc='tail',bk=.50); stop(A,zr,'blok'); dudak(A,zr,.80); return A,dict(T,aks=2.71,w=1.02,teker=.36,zf=zf,zr=zr)
if __name__=='__main__':
    ad=sys.argv[1]; setattr(_s,ad,globals()[ad]); _s.goster(ad,sys.argv[2],boya=tuple(float(v) for v in sys.argv[3].split(',')))
