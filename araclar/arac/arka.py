"""Arka yüz ayrıntıları (yarışta en çok görünen yer): plaka, üçüncü fren lambası, silecek, reflektör, geri vites ışığı, difüzör, yedek teker"""
from arac import *
def arkaz(A,x,y):
    f=getattr(A,'dolu',None)
    if f is None: # hazır model: yakındaki köşelerin en gerisi
        V=np.concatenate([q[0] for (g,m),L in A.p.items() if g=='Body' and m in ('paint','black','carbon') for q in L]); k=(np.abs(V[:,0]-x)<.12)&(np.abs(V[:,1]-y)<.05); return V[k,2].min()
    p=np.array([[x,y,-5.2]])
    for _ in range(220): p[:,2]+=np.clip(f(p),-.01,.3)*.9
    return p[0,2]
# harf: 3x5 ızgarada (x0,y0,x1,y1) çubuklar
HARF={'9':[(0,2,0,4),(2,0,2,4),(0,4,2,4),(0,2,2,2),(0,0,2,0)],'F':[(0,0,0,4),(0,4,2,4),(0,2,1.5,2)],'S':[(0,4,2,4),(0,2,0,4),(0,2,2,2),(2,0,2,2),(0,0,2,0)],'8':[(0,0,0,4),(2,0,2,4),(0,4,2,4),(0,2,2,2),(0,0,2,0)],'6':[(0,0,0,4),(0,4,2,4),(0,2,2,2),(2,0,2,2),(0,0,2,0)],'0':[(0,0,0,4),(2,0,2,4),(0,4,2,4),(0,0,2,0)],'3':[(2,0,2,4),(0,4,2,4),(0,2,2,2),(0,0,2,0)],'4':[(0,2,0,4),(2,0,2,4),(0,2,2,2)],'1':[(1,0,1,4)],'5':[(0,4,2,4),(0,2,0,4),(0,2,2,2),(2,0,2,2),(0,0,2,0)],'2':[(0,4,2,4),(2,2,2,4),(0,2,2,2),(0,0,0,2),(0,0,2,0)],'7':[(0,4,2,4),(2,0,2,4)]}
def plaka(A,y,yazi,z=None,x=0.,cer=True,egik=0.):
    """Türk plakası oranında levha; yazı uydurma. Arkadan bakınca sol taraf +x"""
    if z is None: z=min(arkaz(A,x+t,y+u) for t in (-.24,0,.24) for u in (-.05,.05))
    if cer: A.kut('black',(x,y,z-.004),(.285,.078,.010),.008,ayna=False)
    A.kut('plate',(x,y,z-.016),(.262,.057,.004),.003,ayna=False); A.kut('plateb',(x+.243,y,z-.0205),(.019,.055,.001),.0008,ayna=False)
    n=sum(1.5 if c==' ' else (1.6 if c=='1' else 2.9) for c in yazi); s=min(.0148,.44/n); X=x+.215-(.44-n*s)/2
    for c in yazi:
        if c==' ': X-=1.5*s; continue
        for a,b,e,f in HARF[c]: A.kut('black',(X-(a+e)/2*s,y+((b+f)/2-2)*.0165,z-.0212),(abs(e-a)/2*s+.0045,abs(f-b)/2*.0165+.0045,.0010),.0008,ayna=False)
        X-=(1.6 if c=='1' else 2.9)*s
def ucuncu(A,y,z,x=.22): A.kut('black',(0,y,z-.004),(x+.02,.016,.012),.006,ayna=False); A.kut('tail',(0,y,z-.016),(x,.007,.003),.002,ayna=False)
def silecek(A,y,z,boy=.36,egim=.30):
    A.sil('black',(0,y,z-.03),(0,y,z+.02),.022,n=14,ayna=False); A.kut('black',(boy*.48,y+.028,z-.012+egim*.03),(boy*.5,.007,.006),.003,M=don('z',.05),ayna=False)
def reflektor(A,x,y,en=.075): z=arkaz(A,x,y); A.kut('housing',(x,y,z-.002),(en+.008,.019,.006),.004); A.kut('tail',(x,y,z-.009),(en,.011,.002),.002)
def geri(A,x,y,en=.05): z=arkaz(A,x,y); A.kut('lens',(x,y,z-.003),(en,.016,.006),.004); A.kut('plate',(x,y,z-.010),(en-.008,.010,.002),.002)
def difuzor(A,y,z,en=.52,n=5):
    A.kut('housing',(0,y,z+.02),(en,.038,.05),.012,ayna=False)
    for i in range(n): A.kut('trim',((i-(n-1)/2)*2*en/(n+1),y-.01,z-.03),(.007,.036,.035),.003,ayna=False)
    A.kut('chrome',(0,y-.036,z-.028),(en*.92,.008,.020),.005,ayna=False)
def yedek(A,y,z,R,kol=5):
    """çelik jantlı yedek teker (z: tekerin arka yüzü)"""
    A.sil('trim',(0,y,z+.03),(0,y,z+.23),R,n=48,ayna=False); A.sil('trim',(0,y,z),(0,y,z+.03),R-.045,R,n=48,ayna=False)
    for i in range(30): a=i*2*np.pi/30; A.kut('black',(np.cos(a)*(R-.01),y+np.sin(a)*(R-.01),z+.13),(.022,.012,.085),.004,M=don('z',a),ayna=False)
    r=R*.66; A.sil('housing',(0,y,z-.001),(0,y,z+.05),r,n=40,ayna=False); A.sil('chrome',(0,y,z-.012),(0,y,z+.02),r+.004,r+.014,n=44,ayna=False,kapak=False); A.sil('chrome',(0,y,z+.02),(0,y,z-.012),r-.018,r-.010,n=44,ayna=False,kapak=False)
    for i in range(kol):
        a=np.pi/2+i*2*np.pi/kol
        for t in (-.10,.10): b=a+t; A.kut('chrome',(np.cos(b)*r*.56,y+np.sin(b)*r*.56,z-.010),(r*.43,.017,.012),.006,M=don('z',b),ayna=False)
    A.sil('chrome',(0,y,z-.026),(0,y,z+.01),r*.24,n=26,ayna=False); A.sil('black',(0,y,z-.030),(0,y,z-.02),r*.17,n=22,ayna=False)
def uygula(ad,A,T):
    zr=T.get('zr',-2.32)
    if ad=='hunkar':
        plaka(A,.815,'34 FS 860'); silecek(A,1.25,arkaz(A,0,1.25)); reflektor(A,.62,.60,.11); geri(A,.60,.665,.09); difuzor(A,.45,zr+.05,n=4)
        A.cizgi('chrome',A.dolu,[(.70,1.135,0),(0,1.135,0)],(0,0,1),en=.016,pay=.006); ucuncu(A,1.655,arkaz(A,0,1.655),.26)
    elif ad=='pasa':
        plaka(A,.815,'34 FS 861'); silecek(A,1.25,arkaz(A,0,1.25)); reflektor(A,.62,.60,.13); geri(A,.60,.665,.09); difuzor(A,.445,zr+.05,n=4); ucuncu(A,1.905,-2.695,.30)
    elif ad=='atmaca':
        plaka(A,.835,'34 FS 862'); silecek(A,1.17,arkaz(A,0,1.17)); reflektor(A,.68,.635,.10); geri(A,.0,1.015,.12); difuzor(A,.445,zr+.05,n=4); ucuncu(A,1.715,-2.305,.24)
    elif ad=='kale':
        plaka(A,.53,'34 FS 864',z=arkaz(A,0,.53)-.010); reflektor(A,.70,.70,.12); geri(A,.44,.70,.07); ucuncu(A,1.86,arkaz(A,0,1.86),.30); A.cizgi('black',A.dolu,[(.93,1.20,0),(.93,.64,0),(0,.64,0)],(0,0,1))
    elif ad=='kaya':
        plaka(A,.545,'34 FS 800',z=zr-.118); reflektor(A,.56,.545,.10) if False else [A.kut('tail',(x,.545,zr-.117),(.09,.012,.004),.003) for x in (.62,)]
        for r_ in (.30,.24): A.sil('chrome',(0,1.02,zr-.178),(0,1.02,zr-.160),r_,r_+.005,n=48,ayna=False,kapak=False)
        silecek(A,1.255,arkaz(A,0,1.255)); ucuncu(A,1.86,arkaz(A,0,1.86),.24)
    elif ad=='bozkir':
        plaka(A,.715,'34 FS 863',z=zr-.133,x=-.62); A.kut('tail',(.72,.70,zr-.132),(.12,.014,.004),.003,ayna=False); geri(A,.82,.93,.09); ucuncu(A,1.925,arkaz(A,0,1.925),.30); silecek(A,1.36,arkaz(A,0,1.38),.34)
        A.cizgi('black',A.dolu,[(.62,1.30,0),(.62,.80,0),(0,.80,0)],(0,0,1))
    elif ad=='trailforge':
        plaka(A,.94,'34 FS 844'); geri(A,.80,.80,.08); silecek(A,1.27,arkaz(A,0,1.27)); ucuncu(A,1.83,arkaz(A,0,1.83),.26)
    elif ad in ('goliath','ironclad'):
        d=A.dolu; A.dolu=None; z=arkaz(A,0,.86); print('arka z',z); plaka(A,1.005,'34 FS 866' if ad=='goliath' else '34 FS 855',z=z); A.dolu=d
    elif ad=='grandtour': plaka(A,.60,'34 FS 811'); reflektor(A,.62,.44,.11); difuzor(A,.335,zr+.05,n=4); A.cizgi('chrome',A.dolu,[(.60,.755,0),(0,.755,0)],(0,0,1),en=.014,pay=.006)
    elif ad=='regents': plaka(A,.55,'34 FS 822'); reflektor(A,.66,.42,.10); geri(A,.55,.655,.10)
    elif ad=='riva58': plaka(A,.62,'34 FS 58'); A.cizgi('chrome',A.dolu,[(.55,.76,0),(0,.76,0)],(0,0,1),en=.012,pay=.006)
    elif ad=='heritage72': plaka(A,.665,'34 FS 72')
    elif ad=='yildirim':
        plaka(A,.60,'34 FS 88'); reflektor(A,.66,.50,.10); ucuncu(A,.86,arkaz(A,0,.86),.14)
