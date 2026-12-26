"""Ultra lüks arazi araçları: ortak kurucu + araç tanımları"""
from arac import *
def suv(T):
    A=Arac(); wb=T['aks']/2; w=T['w']; rw=T['teker']; zf,zr=T['zf'],T['zr']; ya=T['alt']; yb=T['kusak']; yh=T['kaput']; yt=T['tavan']; ax=[wb,-wb]+T.get('ek_aks',[]); ra=rw+T.get('kemer_pay',.075)
    k=T.get('yum',.05); yan=yuvar(T['yan'],T.get('yan_r',.07)); kab=yuvar(T['kabin'],T.get('kabin_r',.10)); pl=np.array(T['plan'],float) # plan: (z, yarı genişlik)
    omz=T.get('omuz',(.62,.98,.03)); ic=T.get('yatik',.16)
    def W(p): 
        z,y=p[:,2],p[:,1]; g=np.interp(z,pl[:,0],pl[:,1]); return g-omz[2]*np.clip((omz[0]-y)/.35,0,1)**2-.05*np.clip((y-omz[1])/.3,0,1.5)**1.6
    kol=T.get('genis',None)
    def alt(p):
        d=smax(poli(p[:,2],p[:,1],yan),p[:,0]-W(p),k)
        if kol: # çamurluk çıkıntısı
            for a in ax: q=np.sqrt((p[:,2]-a)**2+(p[:,1]-rw)**2); d=smin(d,smax(smax(q-ra-kol[1],p[:,0]-w-kol[0],.04),.18-p[:,1],.02),kol[2] if len(kol)>2 else .05)
        return d
    def kabin(p): return smax(poli(p[:,2],p[:,1],kab),p[:,0]-(T['kw']-ic*np.maximum(p[:,1]-yb,0)-T.get('kabin_plan',.03)*np.clip((p[:,2]-T['kabin_on'])/.5,0,2)**2),T.get('kabin_yum',.09))
    def dolu(p): return smin(alt(p),kabin(p),T.get('omuz_yum',.03))
    def kemer(p,pay=0.):
        d=np.full(len(p),9.)
        for a in ax:
            q=np.sqrt((p[:,2]-a)**2+(p[:,1]-rw)**2)-ra-pay
            if T.get('kose_kemer'): q=smax(np.abs(p[:,2]-a)-ra*1.0-pay,smax(p[:,1]-rw-ra*.93-pay,(np.abs(p[:,2]-a)+p[:,1]-rw)*.7071-ra*1.13-pay,.05),.05)
            d=np.minimum(d,np.maximum(q,(w-.42)-p[:,0]))
        return d
    cam=[yuvar(c,T.get('cam_r',.035)) for c in T['camlar']]; on_c=yuvar(T['on_cam'],[0 if q[0]==0 else .05 for q in T['on_cam']]); ar_c=yuvar(T['ar_cam'],[0 if q[0]==0 else .06 for q in T['ar_cam']]); zo,za=T['cam_z']
    def camb(p):
        d=np.full(len(p),9.)
        for c in cam: d=np.minimum(d,np.maximum(poli(p[:,2],p[:,1],c),.3-p[:,0]))
        d=np.minimum(d,np.maximum(poli(p[:,0],p[:,1],np.concatenate([on_c,(on_c*[-1,1])[::-1]])),zo-p[:,2])); return np.minimum(d,np.maximum(poli(p[:,0],p[:,1],np.concatenate([ar_c,(ar_c*[-1,1])[::-1]])),p[:,2]-za))
    def ickabuk(p): return np.maximum(kabin(p)+.075,yb-.10-p[:,1])
    oy=T.get('oyuk',lambda p:np.full(len(p),9.))
    def govde(p):
        d=dolu(p); d=smax(d,-kemer(p),.012); d=np.maximum(d,-ickabuk(p)); d=smax(d,-camb(p),.008); return smax(d,-oy(p),.01)
    lo=(0,ya-.05,zr-.1); hi=(w+.2,yt+.08,zf+.12); A.govde=govde; A.dolu=dolu; A.alt=alt; A.kabin=kabin
    A.sdf('paint',govde,lo,hi,h=T.get('h',.0145),hedef=T.get('ucgen',30000))
    A.sdf('glass',lambda p: np.maximum(np.maximum(kabin(p)+.014,camb(p)-.004),-(kabin(p)+.05)),(0,yb-.1,zr),(w,yt,zf),h=.02,hedef=3500)
    A.sdf('liner',lambda p: np.maximum(np.maximum(kemer(p,-.004),-kemer(p,-.03)),np.maximum(dolu(p)+.03,.12-p[:,1])),(0,0,zr),(w,yh,zf),h=.028,hedef=2500)
    A.sdf('under',lambda p: kutu(p,(0,ya+.02,(zf+zr)/2),(w-.40,.05,(zf-zr)/2-.25),.02),(0,ya-.1,zr),(w,ya+.15,zf),h=.04,hedef=300)
    A.sdf('interior',lambda p: np.maximum(np.maximum(kabin(p)+.085,-(kabin(p)+.12)),yb-.12-p[:,1]) if False else kutu(p,(0,yb-.14,(T['ic'][0]+T['ic'][1])/2),(T['kw']-.12,.05,(T['ic'][0]-T['ic'][1])/2),.02),(0,yb-.3,zr),(w,yb,zf),h=.04,hedef=200,grup='Interior')
    zg=T['ic'][0]; A.kut('interior',(0,yb-.03,zg-.12),(T['kw']-.14,.10,.16),.04,ayna=False,grup='Interior'); A.kut('screen',(0,yb+.10,zg-.26),(.34,.07,.008),ayna=False,grup='Interior')
    for zz in T['koltuk']: A.sdf('seat',lambda p,zz=zz: smin(kutu(p,(.40,yb-.10,zz),(.25,.09,.26),.07),kutu(p,(.40,yb+.17,zz-.26),(.24,.30,.075),.07),.05),(0,yb-.3,zz-.5),(.8,yb+.6,zz+.4),h=.03,hedef=900,grup='Interior'); A.kut('seat',(.40,yb+.53,zz-.29),(.13,.085,.05),.03,grup='Interior')
    A.eye=(.40,yt-.36,T['koltuk'][0]+.02); return A
def jant_yeri(T): return T['aks']/2.71
def gelan():
    """KALDOR GELAND: köşeli, dik camlı klasik arazi aracı"""
    zf,zr=2.24,-2.30; T=dict(aks=2.89,w=.945,teker=.405,zf=zf,zr=zr,alt=.42,kusak=1.16,kaput=1.14,tavan=1.94,
      yan=[(zr,.56),(zr+.05,.47),(-1.9,.44),(1.75,.44),(zf-.04,.50),(zf,.60),(zf,1.06),(zf-.05,1.115),(1.02,1.175),(zr,1.175)],yan_r=[.05,.04,.03,.03,.05,.04,.05,.05,.02,.03],
      kabin=[(1.02,1.10),(.62,1.90),(.56,1.935),(-2.10,1.945),(zr+.03,1.915),(zr,1.10)],kabin_r=[.01,.06,.05,.06,.06,.01],plan=[(zr,.905),(zr+.06,.93),(1.9,.93),(zf-.05,.915),(zf,.885)],kw=.90,yatik=.115,kabin_on=.8,omuz=(.60,1.12,.015),omuz_yum=.012,yum=.035,kabin_yum=.05,
      camlar=[[(.80,1.235),(.565,1.80),(-.10,1.80),(-.10,1.235)],[(-.22,1.235),(-.22,1.80),(-1.02,1.80),(-1.02,1.235)],[(-1.18,1.235),(-1.18,1.80),(-1.98,1.80),(-1.98,1.235)]],on_cam=[(0,1.225),(.76,1.225),(.695,1.82),(0,1.82)],ar_cam=[(0,1.30),(.68,1.30),(.63,1.78),(0,1.78)],cam_z=(.3,-2.0),
      ic=(.92,-2.1),koltuk=(-.05,-.95),genis=(.045,.075,.03),kose_kemer=True,oyuk=lambda p: kutu(p,(0,.86,zf),(.48,.135,.045),.02),ucgen=30000)
    A=suv(T); g=A.govde
    # ön: kendi ızgaramız (yatay üç çubuk), yuvarlak halka gündüz farı
    A.kut('mesh',(0,.86,zf-.035),(.47,.125,.008),ayna=False)
    for y in (.79,.86,.93): A.kut('chrome',(0,y,zf-.012),(.465,.013,.014),ayna=False)
    A.kut('chrome',(0,1.003,zf-.004),(.49,.010,.012),ayna=False); A.kut('chrome',(0,.717,zf-.004),(.49,.010,.012),ayna=False); A.kut('chrome',(.487,.86,zf-.004),(.010,.150,.012))
    c=(.675,.885); A.sil('housing',(c[0],c[1],zf-.06),(c[0],c[1],zf+.006),.118,n=36); A.sil('chrome',(c[0],c[1],zf-.02),(c[0],c[1],zf+.012),.128,.124,n=36,kapak=False); 
    t=np.linspace(0,2*np.pi,41); ha=np.stack([c[0]+np.cos(t)*.098,c[1]+np.sin(t)*.098,0*t+zf+.013],1); hb=np.stack([c[0]+np.cos(t)*.080,c[1]+np.sin(t)*.080,0*t+zf+.013],1); P=np.concatenate([ha,hb]); I=np.concatenate([[i,41+i+1,i+1,i,41+i,41+i+1] for i in range(40)]); f=np.cross(P[I[1]]-P[I[0]],P[I[2]]-P[I[0]]); A.ek('drl',P,np.tile([0,0,1.],(82,1)),I if f[2]>0 else np.array(I).reshape(-1,3)[:,::-1].reshape(-1))
    A.kut('led',(c[0],c[1],zf+.010),(.040,.026,.006))
    # çamurluk üstü sinyal, ön tampon, koruma
    A.kut('amber',(.80,1.165,1.86),(.040,.018,.075),.012); A.kut('black',(.80,1.150,1.86),(.052,.012,.092),.01)
    A.sdf('trim',lambda p: smax(kutu(p,(0,.575,zf+.03),(.90,.095,.085),.05),-kutu(p,(0,.545,zf+.12),(.40,.045,.06),.02),.01),(0,.4,zf-.15),(1,.75,zf+.2),h=.016,hedef=2600)
    A.kut('mesh',(0,.545,zf+.085),(.39,.04,.01),ayna=False); A.sil('housing',(.70,.575,zf+.09),(.70,.575,zf+.118),.05,n=20); A.sil('led',(.70,.575,zf+.112),(.70,.575,zf+.121),.028,n=16); A.kut('chrome',(0,.462,zf+.085),(.42,.018,.03),ayna=False)
    # yan: kalın koruma çıtası, dış menteşeler, kollar, basamak, ayna
    for z0,z1 in ((.98,-.96),(-1.94,-2.24)): A.kut('trim',(.948,.80,(z0+z1)/2),(.014,.055,abs(z0-z1)/2),.008); A.kut('chrome',(.963,.80,(z0+z1)/2),(.004,.010,abs(z0-z1)/2-.01),.003)
    for z in (.905,-.175): 
        for y in (.70,1.06): A.kut('paint',(.948,y,z),(.020,.032,.030),.01)
    for z in (-.03,-1.04): A.kut('chrome',(.966,1.045,z+.02),(.014,.014,.085),.010); A.sil('black',(.93,1.045,z-.045),(.985,1.045,z-.045),.020,n=14)
    A.sil('chrome',(.93,.42,.95),(.93,.42,-.90),.040,n=16); A.kut('trim',(.93,.455,.02),(.055,.010,.86),.006); [A.sil('under',(.93,.42,z),(.60,.46,z),.022,n=8) for z in (.7,-.65)]
    A.sdf('paint',lambda p: kutu(p,(1.075,1.265,.70),(.085,.105,.055),.045),(.9,1.1,.55),(1.25,1.45,.85),h=.014,hedef=900,ayna=False); q=A.p[('Body','paint')].pop(); A.ek('paint',*q); A.kut('black',(1.075,1.265,.640),(.072,.09,.006),.004); A.kut('black',(.965,1.215,.71),(.06,.018,.03),.01)
    # arka: yedek teker kabı, dik stoplar, basamak
    A.sil('paint',(0,1.02,zr-.17),(0,1.02,zr+.02),.355,.375,n=48,ayna=False); A.sil('chrome',(0,1.02,zr-.172),(0,1.02,zr-.150),.362,.366,n=48,ayna=False,kapak=False); A.sil('black',(0,1.02,zr-.176),(0,1.02,zr-.168),.20,n=36,ayna=False)
    A.kut('lens',(.80,.80,zr-.012),(.060,.115,.016),.008); A.kut('tail',(.80,.845,zr-.028),(.046,.046,.005),.004); A.kut('amber',(.80,.735,zr-.028),(.046,.020,.004),.003)
    A.sdf('trim',lambda p: kutu(p,(0,.545,zr-.03),(.90,.085,.085),.045),(0,.4,zr-.2),(1,.7,zr+.1),h=.02,hedef=1200)
    for z,yon in ((.20,1),): pass
    for y in (.50,): A.sil('chrome',(.965,.40,-1.0),(.86,.40,-1.0),.034,n=16); A.sil('chrome',(.965,.40,-1.09),(.86,.40,-1.09),.034,n=16)
    A.ex=[(.97,.40,-1.0),(.97,.40,-1.09),(-.97,.40,-1.0),(-.97,.40,-1.09)]
    # tavan rayı ve oluk, çizgiler
    A.kut('black',(.795,1.925,-.80),(.012,.012,1.30),.006)
    d=A.dolu; X=(-1,0,0)
    for z in (.95,-.16,-1.10): A.cizgi('black',d,[(0,.52,z),(0,1.17,z),(0,1.86,z)] if z<.5 else [(0,.52,z),(0,1.17,z)],X)
    A.cizgi('black',d,[(0,.525,.95),(0,.525,-1.0)],X); A.cizgi('black',d,[(.86,1.4,1.03),(.86,1.4,zf-.10)],(0,-1,0)); A.cizgi('black',d,[(0,1.4,1.03),(.86,1.4,1.03)],(0,-1,0)); A.cizgi('black',d,[(0,1.06,0),(.86,1.06,0)],(0,0,-1))
    # kaput üstü iki hava çıkıntısı
    A.kut('paint',(.40,1.168,1.45),(.17,.018,.30),.016,M=don('x',.045)); A.kut('mesh',(.40,1.178,1.17),(.14,.010,.012))
    return A,T
def ayna(A,c,b=(.10,.085,.10),r=.05,kol=None,ust='paint'):
    A.sdf(ust,lambda p: smax(kutu(p,c,b,r),-(kutu(p,(c[0],c[1],c[2]-b[2]),(b[0]-.016,b[1]-.014,.012),.01)),.006),(c[0]-b[0]-.04,c[1]-b[1]-.04,c[2]-b[2]-.04),(c[0]+b[0]+.04,c[1]+b[1]+.04,c[2]+b[2]+.04),h=.014,hedef=700,ayna=False); q=A.p[('Body',ust)].pop(); A.ek(ust,*q); A.kut('black',(c[0],c[1],c[2]-b[2]+.004),(b[0]-.018,b[1]-.016,.004),.003)
    if kol is not None: A.kut('black',kol[0],kol[1],.008)
def kapilar(A,zs,y0,y1,yk,kol=True,x=1.,kr='chrome',gomme=False):
    """kapı aralıkları (zs: z listesi) ve kollar"""
    d=A.dolu; X=(-1,0,0)
    for z in zs: A.cizgi('black',d,[(0,y0,z),(0,y1,z)],X)
    A.cizgi('black',d,[(0,y0,zs[0]),(0,y0,zs[-1])],X)
    if kol:
        for z in zs[1:]:
            zz=z+.17; p=np.array([[1.4,yk,zz]]); 
            for _ in range(80): p[:,0]-=np.clip(d(p),-.01,.2)*.9
            xx=p[0,0]
            if gomme: A.kut('black',(xx+.0005,yk,zz),(.003,.016,.105),.002); A.kut(kr,(xx+.003,yk,zz),(.003,.010,.098),.002)
            else: A.kut('black',(xx-.004,yk,zz),(.006,.024,.085),.004); A.kut(kr,(xx+.024,yk+.004,zz),(.009,.013,.105),.008); [A.kut(kr,(xx+.012,yk+.004,zz+t*.09),(.016,.012,.012),.006) for t in (-1,1)]
def xz(A,y,z,yon=-1.):
    """gövdenin (y,z) noktasındaki yan yüzey x'i"""
    p=np.array([[1.5,y,z]]); 
    for _ in range(90): p[:,0]-=np.clip(A.dolu(p),-.01,.2)*.9
    return p[0,0]
def onz(A,x,y,yon=1.):
    p=np.array([[x,y,yon*3.6]]); 
    for _ in range(90): p[:,2]-=yon*np.clip(A.dolu(p),-.01,.3)*.9
    return p[0,2]
def halka(A,mat,c,r0,r1,z,n=40,yon=1):
    t=np.linspace(0,2*np.pi,n+1); P=np.concatenate([np.stack([c[0]+np.cos(t)*r,c[1]+np.sin(t)*r,0*t+z],1) for r in (r1,r0)]); I=np.array([[i,n+1+i+1,i+1,i,n+1+i,n+1+i+1] for i in range(n)]).reshape(-1); f=np.cross(P[I[1]]-P[I[0]],P[I[2]]-P[I[0]]); A.ek(mat,P,np.tile([0,0,float(yon)],(len(P),1)),I if f[2]*yon>0 else I.reshape(-1,3)[:,::-1].reshape(-1))
def hunkar():
    """ASTERON HÜNKÂR: dev dik ızgaralı ultra lüks SUV"""
    zf,zr=2.62,-2.70; T=dict(aks=3.30,w=.985,teker=.43,zf=zf,zr=zr,alt=.34,kusak=1.17,kaput=1.20,tavan=1.86,
      yan=[(zr+.02,.62),(zr+.10,.42),(-1.95,.36),(1.95,.36),(zf-.10,.40),(zf,.52),(zf-.01,1.08),(zf-.10,1.165),(1.30,1.235),(.9,1.22),(zr+.12,1.19),(zr+.01,1.12)],yan_r=[.10,.08,.05,.05,.08,.06,.07,.10,.2,.1,.08,.06],
      kabin=[(1.38,1.12),(.66,1.74),(.35,1.835),(-.7,1.86),(-1.75,1.80),(-2.30,1.60),(-2.58,1.12)],kabin_r=[.01,.18,.3,.4,.4,.16,.01],plan=[(zr,.80),(zr+.12,.92),(-1.9,.985),(1.2,.985),(2.2,.955),(zf-.14,.89),(zf,.80)],kw=.93,yatik=.24,kabin_on=.75,omuz=(.62,1.02,.022),omuz_yum=.03,yum=.06,kabin_yum=.11,
      camlar=[[(1.10,1.235),(.60,1.66),(.30,1.735),(-.02,1.755),(-.02,1.235)],[(-.14,1.235),(-.14,1.76),(-.75,1.77),(-1.02,1.757),(-1.02,1.235)],[(-1.13,1.235),(-1.13,1.752),(-1.62,1.70),(-1.98,1.56),(-2.05,1.44),(-1.95,1.235)]],on_cam=[(0,1.20),(.80,1.20),(.655,1.75),(0,1.77)],ar_cam=[(0,1.26),(.68,1.26),(.58,1.62),(0,1.64)],cam_z=(.35,-2.05),
      ic=(1.15,-2.3),koltuk=(.0,-1.05),oyuk=lambda p: kutu(p,(0,.80,zf),(.44,.275,.05),.03),ucgen=32000)
    A=suv(T); z=zf
    A.kut('chrome',(0,1.105,z-.005),(.475,.030,.055),.02,ayna=False); A.kut('chrome',(0,.515,z-.008),(.455,.020,.05),.015,ayna=False); A.kut('chrome',(.452,.80,z-.006),(.022,.29,.05),.015); A.kut('mesh',(0,.80,z-.045),(.44,.28,.008),ayna=False)
    for i in range(12): A.kut('chrome',(.036+i*.0365,.80,z-.012),(.0085,.272,.020),.004)
    # dikdörtgen far, ince gündüz ışığı
    d=A.alt; A.izgara('housing',d,.515,.80,.90,1.03,10,6,(0,0,-1),.004); 
    for y in (.905,1.022): A.izgara('drl',d,.53,.79,y-.007,y+.007,10,2,(0,0,-1),.012)
    A.izgara('drl',d,.782,.796,.905,1.022,2,5,(0,0,-1),.012)
    for x in (.60,.70): zz=onz(A,x,.965); A.sil('chrome',(x,.965,zz-.02),(x,.965,zz+.010),.040,n=20); A.sil('led',(x,.965,zz+.002),(x,.965,zz+.013),.030,n=16)
    A.izgara('mesh',d,.0,.42,.42,.50,8,3,(0,0,-1),.004); A.izgara('mesh',d,.56,.80,.50,.66,6,5,(0,0,-1),.004); A.izgara('chrome',d,.0,.80,.398,.416,14,2,(0,0,-1),.008); A.izgara('chrome',d,.55,.80,.665,.675,6,2,(0,0,-1),.008)
    kapilar(A,[1.18,-.08,-1.14],.42,1.21,1.10,x=.99); A.cizgi('black',A.dolu,[(0,.42,-1.14),(0,1.21,-1.14)],(-1,0,0))
    # yan krom kuşak, eşik ışığı, kaput orta çizgisi
    A.cizgi('chrome',A.dolu,[(0,1.215,1.14),(0,1.215,-2.02)],(-1,0,0),en=.014,pay=.004); A.cizgi('chrome',A.dolu,[(0,.46,1.05),(0,.46,-1.1)],(-1,0,0),en=.020,pay=.005); A.cizgi('chrome',A.dolu,[(0,1.6,1.36),(0,1.6,zf-.12)],(0,-1,0),en=.020,pay=.006,ayna=False)
    for s_ in (.72,): A.cizgi('black',A.dolu,[(s_,1.6,1.28),(s_-.04,1.6,zf-.16)],(0,-1,0)); 
    ayna(A,(1.085,1.265,.93),(.095,.080,.075),.05,((.985,1.20,.95),(.06,.014,.03)))
    # dik ince stop, bagaj çizgisi, çift egzoz
    b=A.alt; zz=onz(A,.80,.98,-1); A.izgara('lens',b,.76,.86,.80,1.10,5,9,(0,0,1),.004); A.izgara('tail',b,.772,.792,.82,1.08,2,8,(0,0,1),.010); A.izgara('tail',b,.825,.845,.82,1.08,2,8,(0,0,1),.010)
    A.cizgi('black',A.dolu,[(.70,1.13,0),(.72,.72,0),(.0,.70,0)],(0,0,1)); A.izgara('chrome',b,0,.36,.915,.935,10,2,(0,0,1),.010); A.izgara('trim',b,0,.78,.44,.56,14,4,(0,0,1),.006); 
    for x in (.50,.62): e=onz(A,x,.47,-1); A.kut('chrome',(x,.47,e-.012),(.050,.032,.03),.012); A.kut('mesh',(x,.47,e-.044),(.040,.022,.002),.001)
    A.ex=[(.56,.47,zr-.02),(-.56,.47,zr-.02)]; return A,T
def egzoz(A,x,y,zr,w=.05,h=.03): A.kut('chrome',(x,y,zr),(w,h,.03),.012); A.kut('mesh',(x,y,zr-.031),(w-.011,h-.010,.002),.001); A.ex=[(x,y,zr-.03),(-x,y,zr-.03)]
def pasa():
    """TERVAN PAŞA: uzun, dikey ışık imzalı lüks SUV"""
    zf,zr=2.66,-2.72; T=dict(aks=3.07,w=1.03,teker=.43,zf=zf,zr=zr,alt=.33,kusak=1.16,kaput=1.20,tavan=1.94,
      yan=[(zr,.60),(zr+.08,.42),(-2.0,.36),(2.0,.36),(zf-.16,.39),(zf-.02,.50),(zf,.72),(zf-.03,1.10),(zf-.13,1.17),(1.22,1.225),(.9,1.21),(zr+.06,1.20),(zr,1.12)],yan_r=[.06,.07,.05,.05,.08,.07,.10,.06,.08,.2,.1,.05,.05],
      kabin=[(1.34,1.12),(.62,1.80),(.36,1.905),(-.6,1.94),(-2.2,1.915),(-2.52,1.86),(-2.70,1.12)],kabin_r=[.01,.14,.25,.4,.18,.09,.01],plan=[(zr,.92),(zr+.08,.985),(-1.9,1.03),(1.3,1.03),(2.2,1.01),(zf-.12,.955),(zf,.89)],kw=.965,yatik=.20,kabin_on=.75,omuz=(.64,1.05,.02),omuz_yum=.02,yum=.05,kabin_yum=.075,
      camlar=[[(1.06,1.235),(.56,1.725),(.30,1.80),(-.10,1.825),(-.10,1.235)],[(-.22,1.235),(-.22,1.83),(-1.14,1.83),(-1.14,1.235)],[(-1.27,1.235),(-1.27,1.83),(-2.22,1.805),(-2.32,1.76),(-2.42,1.235)]],on_cam=[(0,1.20),(.83,1.20),(.70,1.80),(0,1.82)],ar_cam=[(0,1.27),(.74,1.27),(.66,1.74),(0,1.76)],cam_z=(.35,-2.3),
      ic=(1.1,-2.5),koltuk=(.0,-1.0,-1.9),oyuk=lambda p: kutu(p,(0,.845,zf),(.62,.235,.06),.04),ucgen=32000)
    A=suv(T); d=A.alt
    A.kut('mesh',(0,.845,zf-.055),(.61,.23,.008),ayna=False)
    for i in range(6): A.kut('chrome',(0,.66+i*.074,zf-.022),(.585,.0095,.014),.005,ayna=False)
    for y in (1.066,.622): A.kut('chrome',(0,y,zf-.012),(.615,.013,.030),.008,ayna=False)
    A.kut('chrome',(.612,.845,zf-.012),(.013,.232,.030),.008); A.kut('drl',(0,1.092,zf-.006),(.60,.006,.006),.003,ayna=False)
    # dikey far ve gündüz çizgisi (kendi imzamız: üç basamaklı)
    A.izgara('housing',d,.665,.86,.985,1.075,8,5,(0,0,-1),.004)
    for i in range(3): x=.695+i*.055; zz=onz(A,x,1.03); A.kut('led',(x,1.03,zz+.006),(.020,.028,.006),.004)
    for i,(y0,y1) in enumerate(((.80,.96),(.64,.785),(.50,.625))): A.izgara('drl',d,.845-.0*i,.868,y0,y1,3,8,(0,0,-1),.008)
    A.izgara('mesh',d,0,.60,.45,.57,10,4,(0,0,-1),.004); A.izgara('chrome',d,0,.72,.415,.435,12,2,(0,0,-1),.008)
    kapilar(A,[1.14,-.16,-1.22],.44,1.20,1.09); A.cizgi('chrome',A.dolu,[(0,1.215,1.08),(0,1.215,-2.45)],(-1,0,0),en=.016,pay=.004); A.cizgi('chrome',A.dolu,[(0,.50,1.02),(0,.50,-1.02)],(-1,0,0),en=.024,pay=.005)
    A.sil('chrome',(1.0,.33,1.0),(1.0,.33,-1.02),.030,n=12); A.kut('trim',(.99,.36,.0),(.05,.010,.98),.006)
    A.cizgi('black',A.dolu,[(0,1.6,1.30),(.86,1.6,1.30),(.86,1.6,zf-.2)],(0,-1,0)); ayna(A,(1.135,1.275,.86),(.10,.090,.08),.05,((1.03,1.20,.90),(.06,.014,.03)))
    for t in (.34,): A.cizgi('paint',A.dolu,[(t,1.6,1.25),(t-.03,1.6,zf-.2)],(0,-1,0),en=.05,pay=.010)
    A.kut('chrome',(.80,1.958,-.95),(.014,.012,1.25),.008); [A.kut('black',(.80,1.945,z),(.012,.014,.05),.006) for z in (.2,-.95,-2.1)]
    b=A.alt; A.izgara('lens',b,.895,.975,.62,1.14,5,12,(0,0,1),.004)
    for y in np.linspace(.66,1.76,12): 
        x=.935 if y<1.13 else .965-.20*(y-1.16)-.062; zz=onz(A,x,y,-1); A.kut('tail',(x,y,zz-.012),(.020,.036,.006),.004)
    A.cizgi('black',A.dolu,[(.84,1.18,0),(.84,.62,0),(0,.62,0)],(0,0,1)); A.izgara('chrome',b,0,.62,1.02,1.045,12,2,(0,0,1),.010); A.izgara('trim',b,0,.88,.42,.55,14,4,(0,0,1),.006)
    A.kut('paint',(0,1.925,-2.60),(.70,.018,.10),.016,ayna=False); egzoz(A,.62,.45,onz(A,.62,.46,-1)-.01); return A,T
def atmaca():
    """VEXARA ATMACA: sportif büyük arazi SUV'si"""
    zf,zr=2.42,-2.46; T=dict(aks=2.96,w=.985,teker=.40,zf=zf,zr=zr,alt=.32,kusak=1.08,kaput=1.10,tavan=1.78,
      yan=[(zr+.02,.60),(zr+.12,.42),(-1.8,.35),(1.85,.35),(zf-.20,.38),(zf-.03,.50),(zf,.70),(zf-.03,.98),(zf-.16,1.06),(1.24,1.145),(.9,1.13),(zr+.10,1.13),(zr,1.04)],yan_r=[.08,.08,.05,.05,.09,.08,.10,.07,.12,.2,.1,.06,.06],
      kabin=[(1.42,1.04),(.60,1.62),(.30,1.735),(-.5,1.78),(-1.7,1.735),(-2.12,1.67),(-2.42,1.04)],kabin_r=[.01,.18,.3,.4,.2,.10,.01],plan=[(zr,.86),(zr+.10,.94),(-1.8,.985),(1.2,.985),(2.0,.955),(zf-.14,.875),(zf,.76)],kw=.925,yatik=.27,kabin_on=.75,omuz=(.60,.97,.03),omuz_yum=.03,yum=.055,kabin_yum=.09,genis=(.020,.055,.05),
      camlar=[[(1.08,1.155),(.54,1.545),(.26,1.63),(-.08,1.662),(-.08,1.155)],[(-.20,1.155),(-.20,1.67),(-1.00,1.655),(-1.06,1.155)],[(-1.17,1.165),(-1.11,1.65),(-1.72,1.615),(-1.95,1.50),(-2.02,1.36)]],on_cam=[(0,1.12),(.81,1.12),(.65,1.65),(0,1.68)],ar_cam=[(0,1.20),(.72,1.20),(.62,1.60),(0,1.62)],cam_z=(.35,-2.0),
      ic=(1.12,-2.2),koltuk=(.02,-.95),oyuk=lambda p: kutu(p,(0,.90,zf),(.62,.075,.05),.02),ucgen=32000)
    A=suv(T); d=A.alt; A.kut('mesh',(0,.90,zf-.045),(.61,.072,.008),ayna=False)
    # beş altıgen ağızlı ızgara (kendi tasarımımız)
    for x in (.0,.24,.48): 
        for s_ in ((0,) if x==0 else (1,)): A.kut('chrome',(x,.90,zf-.020),(.103,.062,.012),.02,ayna=x>0); A.kut('mesh',(x,.90,zf-.006),(.088,.048,.004),.003,ayna=x>0)
    A.izgara('housing',d,.62,.90,.865,.955,12,5,(0,0,-1),.004); A.izgara('drl',d,.63,.90,.945,.955,12,2,(0,0,-1),.011)
    for x in (.69,.77,.85): zz=onz(A,x,.905); A.kut('led',(x,.905,zz+.005),(.022,.018,.006),.004)
    A.izgara('mesh',d,0,.55,.52,.66,10,5,(0,0,-1),.004); A.izgara('chrome',d,.0,.62,.415,.445,10,3,(0,0,-1),.010); A.izgara('mesh',d,.68,.84,.56,.68,6,5,(0,0,-1),.004); 
    for x in (.76,): zz=onz(A,x,.62); A.kut('led',(x,.62,zz+.005),(.05,.012,.006),.004)
    kapilar(A,[1.16,-.12,-1.12],.42,1.12,1.02); A.cizgi('chrome',A.dolu,[(0,1.135,1.10),(0,1.135,-2.02)],(-1,0,0),en=.012,pay=.004)
    for z0,z1 in ((1.05,-1.05),): A.cizgi('trim',A.dolu,[(0,.43,z0),(0,.43,z1)],(-1,0,0),en=.11,pay=.010)
    A.cizgi('black',A.dolu,[(0,1.6,1.36),(.80,1.6,1.36),(.80,1.6,zf-.25)],(0,-1,0)); A.cizgi('paint',A.dolu,[(.30,1.6,1.34),(.36,1.6,zf-.25)],(0,-1,0),en=.06,pay=.010); A.kut('black',(0,1.105,1.72),(.24,.012,.20),.01,M=don('x',.075),ayna=False)
    ayna(A,(1.085,1.185,.86),(.095,.075,.075),.05,((.985,1.12,.90),(.06,.014,.03))); A.kut('chrome',(.70,1.768,-.80),(.012,.012,.98),.008)
    b=A.alt; A.izgara('lens',b,.0,.90,.985,1.055,18,4,(0,0,1),.005); A.izgara('tail',b,.40,.89,1.028,1.046,14,2,(0,0,1),.011); A.izgara('tail',b,.80,.89,.992,1.040,4,3,(0,0,1),.010)
    A.cizgi('black',A.dolu,[(.72,1.10,0),(.74,.70,0),(0,.68,0)],(0,0,1)); A.izgara('trim',b,0,.86,.42,.60,14,5,(0,0,1),.006); A.kut('paint',(0,1.735,-2.18),(.60,.018,.13),.016,ayna=False)
    A.sil('chrome',(.62,.47,zr-.0),(.62,.47,zr+.12),.052,n=22,kapak=False); A.sil('mesh',(.62,.47,zr+.03),(.62,.47,zr+.1),.050,n=22); A.sil('chrome',(.62,.47,zr+.12),(.62,.47,zr),.046,n=22,kapak=False); A.ex=[(.62,.47,zr-.02),(-.62,.47,zr-.02)]; return A,T
def bozkir():
    """DRAKON BOZKIR: geniş, köşeli elektrikli dev"""
    zf,zr=2.50,-2.52; T=dict(aks=3.22,w=1.06,teker=.46,zf=zf,zr=zr,alt=.44,kusak=1.28,kaput=1.28,tavan=1.99,
      yan=[(zr,.70),(zr+.10,.56),(-2.02,.52),(2.0,.52),(zf-.14,.58),(zf,.74),(zf,1.14),(zf-.05,1.235),(1.10,1.31),(zr,1.31)],yan_r=[.05,.05,.03,.03,.05,.05,.04,.05,.03,.04],
      kabin=[(1.20,1.22),(.66,1.90),(.50,1.97),(-1.75,1.99),(-2.20,1.95),(zr+.05,1.22)],kabin_r=[.01,.08,.12,.2,.08,.01],plan=[(zr,.97),(zr+.08,1.0),(2.0,1.0),(zf-.10,.97),(zf,.92)],kw=.955,yatik=.20,kabin_on=.8,omuz=(.70,1.20,.015),omuz_yum=.015,yum=.04,kabin_yum=.055,genis=(.0,.10,.03),kose_kemer=True,
      camlar=[[(.92,1.36),(.56,1.80),(.40,1.865),(-.06,1.88),(-.06,1.36)],[(-.20,1.36),(-.20,1.885),(-1.06,1.885),(-1.06,1.36)],[(-1.22,1.36),(-1.22,1.88),(-1.95,1.86),(-2.12,1.36)]],on_cam=[(0,1.34),(.82,1.34),(.72,1.87),(0,1.88)],ar_cam=[(0,1.40),(.76,1.40),(.68,1.84),(0,1.85)],cam_z=(.4,-2.1),
      ic=(1.0,-2.3),koltuk=(-.02,-1.0),oyuk=lambda p: kutu(p,(0,1.06,zf),(.93,.085,.05),.02),ucgen=32000)
    A=suv(T); A.kut('housing',(0,1.06,zf-.045),(.92,.083,.008),ayna=False); A.kut('drl',(0,1.125,zf-.030),(.90,.007,.010),.004,ayna=False); A.kut('drl',(0,.995,zf-.030),(.90,.005,.010),.004,ayna=False)
    for i in range(6): x=.075+i*.150; A.kut('drl' if i<4 else 'led',(x,1.06,zf-.026),(.062,.040,.010),.008); A.kut('black',(x,1.06,zf-.014),(.050,.004,.003),.002)
    A.sdf('trim',lambda p: smax(kutu(p,(0,.70,zf+.02),(.99,.13,.10),.05),-kutu(p,(0,.70,zf+.12),(.52,.055,.05),.02),.01),(0,.5,zf-.15),(1.1,.9,zf+.2),h=.018,hedef=2600); A.kut('mesh',(0,.70,zf+.072),(.50,.05,.004),ayna=False)
    A.sdf('chrome',lambda p: kutu(p,(.40,.62,zf+.14),(.035,.06,.05),.025),(.3,.5,zf),(.5,.75,zf+.25),h=.015,hedef=300,ayna=False); q=A.p[('Body','chrome')].pop(); A.ek('chrome',*q); A.kut('chrome',(0,.575,zf+.06),(.60,.030,.05),.02,ayna=False)
    # geniş mat çamurluklar
    for a in (T['aks']/2,-T['aks']/2): A.sdf('trim',lambda p,a=a: smax(smax(smax(np.abs(p[:,2]-a)-.66,smax(p[:,1]-1.06,(np.abs(p[:,2]-a)+p[:,1]-.46)*.7071-.80,.05),.04),smax(p[:,0]-1.055,.93-p[:,0],.02),.03),-smax(np.abs(p[:,2]-a)-.535,smax(p[:,1]-.96,(np.abs(p[:,2]-a)+p[:,1]-.46)*.7071-.655,.05),.05),.015)+np.maximum(0,.46-p[:,1])*9,(.9,.4,a-.75),(1.12,1.15,a+.75),h=.018,hedef=1500,ayna=False); q=A.p[('Body','trim')].pop(); A.ek('trim',*q)
    kapilar(A,[.95,-.13,-1.14],.58,1.30,1.20); A.sil('black',(1.0,.50,.92),(1.0,.50,-.92),.055,n=14); A.kut('trim',(.99,.545,0),(.07,.012,.86),.008)
    A.cizgi('black',A.dolu,[(0,1.7,1.16),(.90,1.7,1.16),(.90,1.7,zf-.12)],(0,-1,0)); A.cizgi('paint',A.dolu,[(.42,1.7,1.14),(.42,1.7,zf-.2)],(0,-1,0),en=.10,pay=.014)
    ayna(A,(1.14,1.41,.74),(.095,.105,.065),.04,((1.02,1.35,.78),(.06,.016,.03))); A.kut('amber',(.0,1.985,.44),(.03,.012,.03),.008,ayna=False); [A.kut('amber',(x,1.975,.42),(.03,.012,.03),.008) for x in (.18,.62)]
    A.kut('black',(.80,2.02,-.75),(.020,.018,1.15),.012); [A.kut('black',(.80,1.985,z),(.018,.022,.05),.008) for z in (.25,-.75,-1.75)]; [A.kut('black',(0,2.015,z),(.80,.010,.022),.006,ayna=False) for z in (.1,-.6,-1.3)]
    A.sil('tyrex',(0,1.02,zr-.24),(0,1.02,zr-.02),.44,n=44,ayna=False); A.p[('Body','trim')]+=A.p.pop(('Body','tyrex')); A.sil('paint',(0,1.02,zr-.255),(0,1.02,zr-.06),.30,.33,n=40,ayna=False); A.sil('black',(0,1.02,zr-.262),(0,1.02,zr-.2),.13,n=30,ayna=False)
    A.kut('housing',(.82,1.10,zr-.010),(.125,.10,.012),.01); [A.kut('tail',(.82+t*.058,1.10,zr-.025),(.046,.080,.006),.006) for t in (-1,1)]
    A.sdf('trim',lambda p: kutu(p,(0,.68,zr-.03),(.97,.11,.10),.05),(0,.5,zr-.2),(1.1,.85,zr+.1),h=.022,hedef=1200); A.sdf('chrome',lambda p: kutu(p,(.45,.60,zr-.15),(.035,.055,.045),.025),(.35,.5,zr-.25),(.55,.7,zr),h=.015,hedef=300,ayna=False); q=A.p[('Body','chrome')].pop(); A.ek('chrome',*q)
    A.ex=[]; return A,T
def kale():
    """NORVEX KALE E: kutu gövdeli elektrikli lüks arazi aracı, nokta ışıklı far"""
    zf,zr=2.56,-2.50; T=dict(aks=3.05,w=1.02,teker=.43,zf=zf,zr=zr,alt=.36,kusak=1.18,kaput=1.20,tavan=1.93,
      yan=[(zr,.62),(zr+.06,.46),(-1.95,.40),(1.95,.40),(zf-.14,.43),(zf-.01,.56),(zf,1.05),(zf-.09,1.165),(1.16,1.225),(.9,1.215),(zr,1.215)],yan_r=[.05,.06,.05,.05,.08,.07,.07,.08,.1,.05,.03],
      kabin=[(1.26,1.14),(.60,1.80),(.34,1.90),(-.6,1.93),(-2.12,1.90),(-2.30,1.86),(zr+.03,1.14)],kabin_r=[.01,.12,.2,.4,.12,.06,.01],plan=[(zr,.93),(zr+.08,.98),(-1.9,1.02),(1.4,1.02),(2.1,.995),(zf-.13,.93),(zf,.85)],kw=.95,yatik=.17,kabin_on=.75,omuz=(.62,1.08,.02),omuz_yum=.02,yum=.05,kabin_yum=.065,genis=(.012,.06,.04),
      camlar=[[(1.0,1.255),(.54,1.72),(.30,1.795),(-.08,1.82),(-.08,1.255)],[(-.20,1.255),(-.20,1.825),(-1.10,1.82),(-1.10,1.255)],[(-1.28,1.255),(-1.28,1.815),(-2.08,1.79),(-2.18,1.255)]],on_cam=[(0,1.225),(.82,1.225),(.70,1.79),(0,1.81)],ar_cam=[(0,1.30),(.70,1.30),(.62,1.76),(0,1.78)],cam_z=(.35,-2.1),
      ic=(1.05,-2.3),koltuk=(.0,-1.0),ucgen=32000)
    A=suv(T); d=A.alt; r=np.random.default_rng(4)
    # iç içe geçmiş nokta ışıklar + çerçeve
    A.izgara('housing',d,.50,.88,.86,1.07,14,8,(0,0,-1),.004)
    for i in range(6):
        for j in range(4):
            x=.545+i*.060+(j%2)*.03; y=.895+j*.048
            if x>.865: continue
            zz=onz(A,x,y); A.kut('drl',(x,y,zz+.006),(.017,.013,.005),.004)
    for x in (.60,.76): zz=onz(A,x,.79); A.sil('housing',(x,.79,zz-.02),(x,.79,zz+.006),.050,n=20); A.sil('led',(x,.79,zz),(x,.79,zz+.010),.034,n=16)
    A.izgara('black',d,0,.46,.90,1.05,12,6,(0,0,-1),.004); 
    for y in (.925,.965,1.005): A.izgara('chrome',d,0,.45,y,y+.007,12,2,(0,0,-1),.009)
    A.izgara('mesh',d,0,.60,.50,.70,12,5,(0,0,-1),.004); A.izgara('chrome',d,0,.66,.435,.462,10,2,(0,0,-1),.010); [A.izgara('chrome',d,.66,.675,.50,.74,2,6,(0,0,-1),.009)]
    kapilar(A,[1.10,-.14,-1.18],.46,1.21,1.10,gomme=True); A.cizgi('chrome',A.dolu,[(0,1.235,1.04),(0,1.235,-2.2)],(-1,0,0),en=.010,pay=.004); A.cizgi('trim',A.dolu,[(0,.48,1.02),(0,.48,-1.02)],(-1,0,0),en=.10,pay=.010)
    A.cizgi('black',A.dolu,[(0,1.7,1.22),(.88,1.7,1.22),(.88,1.7,zf-.18)],(0,-1,0)); ayna(A,(1.115,1.31,.82),(.09,.080,.07),.045,((1.02,1.24,.86),(.06,.014,.03))); A.kut('chrome',(.80,1.945,-.85),(.012,.012,1.12),.008)
    A.kut('black',(0,1.93,.35),(.11,.035,.09),.03,ayna=False)
    # arkada kare yedek kutusu, nokta stoplar
    A.sdf('paint',lambda p: kutu(p,(0,1.01,zr-.10),(.36,.33,.12),.06),(0,.6,zr-.3),(.5,1.45,zr+.05),h=.016,hedef=1600); A.cizgi('chrome',lambda p: kutu(p,(0,1.01,zr-.10),(.36,.33,.12),.06),[(.27,.76,0),(.27,1.26,0),(0,1.26,0)],(0,0,1),en=.012,pay=.004); A.cizgi('chrome',lambda p: kutu(p,(0,1.01,zr-.10),(.36,.33,.12),.06),[(.27,.76,0),(0,.76,0)],(0,0,1),en=.012,pay=.004)
    b=A.alt; A.izgara('lens',b,.68,.90,.84,1.12,6,9,(0,0,1),.004)
    for i in range(3):
        for j in range(5): x=.715+i*.065; y=.875+j*.052; zz=onz(A,x,y,-1); A.kut('tail',(x,y,zz-.010),(.022,.015,.005),.004)
    A.izgara('trim',b,0,.88,.46,.60,14,4,(0,0,1),.006); A.ex=[]; return A,T
def goster(ad,cik,acilar=((35,10),(215,14))):
    import sahne; from PIL import Image; A,T=globals()[ad](); yol=f'/tmp/{ad}.glb'; n=A.yaz(yol); print(ad,'üçgen',n,{k:sum(len(x[2])//3 for x in v) for k,v in A.p.items()}); ims=[]
    for ya,pi in acilar:
        S=sahne.Scene(); g=glt.G(yol); R=dict(paint=([.10,.11,.12,1],.25,.6),glass=([.02,.025,.03,1],.05,.2),black=([.012,.012,.014,1],.15,.2),trim=([.02,.02,.022,1],.6,0),chrome=([.85,.86,.88,1],.1,1),mesh=([.008,.008,.009,1],.7,0),housing=([.05,.05,.06,1],.1,.9),led=([4,4,4,1],1,0),drl=([4,4.4,5,1],1,0),lens=([.22,.008,.01,1],.08,.3),tail=([3,.1,.08,1],1,0),amber=([1.4,.6,.05,1],1,0)); mn=[m['name'] for m in g.mats()]; M={}
        for nm,mi,P,N,U,I,_,_ in g.parts():
            k=mn[mi]; c,r,me=R.get(k,([.02,.02,.022,1],.8,0)); 
            if k not in M: M[k]=S.mat(dict(col=c,rough=r,metal=me))
            S.add(P,N,U,I,M[k])
        for a in [T['aks']/2,-T['aks']/2]+T.get('ek_aks',[]):
            for sx in (-1,1):
                B=Arac(); x=T['w']-.02; rr=T['teker']; B.sil('t',(sx*(x-.26),rr,a),(sx*x,rr,a),rr,n=40,ayna=False); B.sil('j',(sx*(x-.02),rr,a),(sx*(x+.004),rr,a),rr*.66,n=40,ayna=False)
                for (gg,k),L in B.p.items():
                    for P,N,I in L: S.add(P,N,np.zeros((len(P),2)),I,S.mat(dict(col=[.02,.02,.02,1] if k=='t' else [.45,.46,.48,1],rough=.8 if k=='t' else .25,metal=0 if k=='t' else 1)))
        lo,hi=np.array([-1.1,0,-2.6]),np.array([1.1,2,2.6]); sahne.ground(S,0.,size=40,col=(.20,.20,.21),rough=.5); S.sky=((.35,.45,.65),(.75,.78,.82),(.3,.3,.32)); S.sun((-.45,-.8,-.4),(2.6,2.5,2.3),.12); y,p=np.radians(ya),np.radians(pi); c=np.array([0,.85,0]); e=c+8.2*np.array([np.sin(y)*np.cos(p),np.sin(p),np.cos(y)*np.cos(p)]); ims.append(S.render(e,c,fov=30,size=(900,520),spp=28))
    W=Image.new('RGB',(900*len(ims),520)); [W.paste(i,(900*k,0)) for k,i in enumerate(ims)]; W.save(cik)
if __name__=='__main__': goster(sys.argv[1],sys.argv[2])
