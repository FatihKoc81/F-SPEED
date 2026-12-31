"""8.9 gövde ekleri: PAŞA, BOZKIR, KALE (ithal.ek_isler'den çağrılır; koordinatlar y=0 yer, z=0 aksların ortası)"""
import numpy as np, arka, ek90
from arac import don
from yama import Ortu,cam
def _i(): import ithal; return ithal
def topla(A,mats=None): return np.concatenate([P for (g,m),l in A.p.items() if g=='Body' and (mats is None or m in mats) for P,_,_ in l])
def at(A,kutular,mats=None,enb=9.):
    """kutunun içinde kalan adaları (rozet, yazı) söker"""
    from ayikla import adalar
    for (g,m),l in A.p.items():
        if mats and m not in mats: continue
        for n,(P,N,I) in enumerate(l):
            F=np.asarray(I).reshape(-1,3); a=adalar(P,F); u,a=np.unique(a,return_inverse=True); lo=np.full((len(u),3),9.);hi=-lo; q=P[F]
            for k in range(3): np.minimum.at(lo,a,q[:,k]); np.maximum.at(hi,a,q[:,k])
            s=np.zeros(len(u),bool)
            for x0,x1,y0,y1,z0,z1 in kutular: s|=(lo[:,0]>x0)&(hi[:,0]<x1)&(lo[:,1]>y0)&(hi[:,1]<y1)&(lo[:,2]>z0)&(hi[:,2]<z1)&((hi-lo).max(1)<enb)
            if s.any(): l[n]=(P,N,F[~s[a]].reshape(-1))
def pasa(A,c,T):
    I=_i(); at(A,[(-.16,.16,.70,.99,2.2,2.6),(.80,.9,.79,.87,.7,1.1),(-.9,-.80,.79,.87,.7,1.1)])
    # camlar
    for q in ([(-.02,1.255),(-.02,1.655),(.45,1.655),(.72,1.525),(1.02,1.245)],[(-1.03,1.25),(-.91,1.655),(-.17,1.655),(-.17,1.25)],[(-2.42,1.262),(-2.24,1.64),(-1.32,1.64),(-1.46,1.262)]): cam(A,q,'x',('chrome','trim','black','paint'),ic=.010)
    cam(A,[(-.70,1.275),(-.54,1.630),(.54,1.630),(.70,1.275)],'z',('trim','black','paint'),ic=.006,ayna=False,kat=6,suz=lambda V: np.abs(V[:,2]-(1.10-(V[:,1]-1.27)*1.333-.30*np.abs(V[:,0])**2))<.16)
    # ızgara: çerçeve modelin, dolgu ve çıtalar bizim; dikey gündüz ışıkları
    K=Ortu(A,I.yuz,.60,.74,1.09,pay=.004,maks=3,yum=2)
    for y in np.linspace(.736,1.055,10): K.serit('satin',[(0,y),(.50,y)],.0052,.004,.005)
    K.serit('chrome',[(0,.915),(.545,.915)],.013,.008,.010)
    for x in (.30,): pass
    K=Ortu(A,I.yuz,.86,.44,1.10,pay=.006,maks=2,yum=1,nx=60,ny=40)
    K.serit('led',[(.62,1.005),(.70,1.005)],.024,.004,.008)
    A.kut('chrome',(.842,.735,1.10),(.008,.030,.16),.004)
    # arka: dikey ışık çubuğu, boydan boya krom, plaka
    V=topla(A,('plate',)); q=V[V[:,2]<0]; A.p.pop(('Body','plate'),None); arka.plaka(A,(q[:,1].min()+q[:,1].max())/2,I.PLAKA['pasa'],z=q[:,2].min()+.004)
    R=Ortu(A,I.yuz,.66,1.05,1.24,-1,pay=.003,maks=2,yum=2); R.serit('chrome',[(0,1.165),(.62,1.165)],.011,.002,.008); R.serit('tail',[(0,1.195),(.64,1.195)],.0075,.003,.007)
def bozkir(A,c,T):
    I=_i(); at(A,[(-.16,.16,.98,1.12,1.8,2.6),(.85,1.1,.78,.95,.2,1.2),(-1.1,-.85,.78,.95,.2,1.2),(-.9,.9,.75,1.35,-2.7,-1.7),(-.1,.1,1.9,2.4,-2.5,-1.2)],('chrome','satin','trim','black'))
    at(A,[(-.95,.95,.70,1.22,-2.7,-1.9),(.6,1.2,.70,1.0,.2,1.3),(-1.2,-.6,.70,1.0,.2,1.3),(-.2,.2,.9,1.2,1.8,2.6)],('paint','chrome','satin','black','trim'),.16)
    at(A,[(-.60,.60,.83,1.05,1.9,2.6)],('chrome',)); at(A,[(-.62,.62,1.27,1.60,-2.2,-1.75)],('tail',)); at(A,[(-.24,.24,.45,.66,2.36,2.5)],('black',))   # arka cam telleri, öndeki plaka yazısı
    K=Ortu(A,I.yuz,.585,lambda x: .862+.02*np.clip((x-.40)/.18,0,1)**2,lambda x: 1.012-.006*x+.004*np.clip((x-.45)/.13,0,1),pay=.007,maks=5,yum=2)
    K.levha('black',0.); K.levha('mesh',.003,0,.555,.022,.022,kal=.002)
    for y in (.905,.937,.969): K.serit('satin',[(0,y),(.55,y)],.0055,.004,.006)
    K.serit('drl',[(0,.993),(.575,.995)],.0065,.004,.006)
    for x in (.13,.36): K.levha('led',.006,x,x+.10,.040,.090,kal=.003,nx=4,ny=3)
    V=topla(A,('led','tail'));
    # alt koruma, çeki halkası, tavan sepeti ve LED bar
    z=I.yuz(A,[.40],[.47])[0]; A.sil('accent',(.40,.47,z-.03),(.40,.47,z+.030),.026,n=16); A.sil('black',(.40,.47,z+.02),(.40,.47,z+.032),.014,n=14)
    I.sepet(A,-1.35,.45,.60,n=7)
    R=Ortu(A,I.yuz,.50,1.17,1.33,-1,pay=.004,maks=3,yum=2); R.serit('black',[(0,1.262),(.46,1.262)],.034,.002,.010); R.serit('tail',[(0,1.262),(.47,1.262)],.010,.011,.006)
    P=I.yuz(A,[0.,.1],[.92,.92],-1); arka.plaka(A,.985,I.PLAKA['bozkir'],z=float(np.nanmin(P))-.006 if np.abs(P).max()<5 else None)
def kale(A,c,T):
    I=_i(); at(A,[(-.60,.60,.58,.93,1.9,2.6)],('chrome','satin','trim','mesh','black','led','housing'))
    K=Ortu(A,I.yuz,.61,lambda x: .632+.30*np.clip(x-.05,0,1)**1.9,lambda x: .900-.03*x,pay=.011,maks=5,yum=3,nx=48,ny=30)
    # panel yüzeyi sökülen ızgaranın çukurunu izliyordu: üst ve alt kenar arasında düz gerilir
    uc=[np.polyfit(K.gx**2,K.Z[np.clip(np.round((f(K.gx)-K.gy[0])/(K.gy[1]-K.gy[0])).astype(int),0,len(K.gy)-1),np.arange(len(K.gx))],2) for f in (K.alt,K.ust)]; t=np.clip((K.gy[:,None]-K.alt(K.gx))/(K.ust(K.gx)-K.alt(K.gx)),0,1); K.Z=np.polyval(uc[0],K.gx**2)*(1-t)+np.polyval(uc[1],K.gx**2)*t+.004
    K.levha('black',0.,nx=48,ny=14)
    K.serit('drl',[(0,.878),(.30,.872),(.600,.860)],.0085,.004,.007); K.serit('chrome',[(0,.648),(.20,.660),(.40,.712),(.59,.790)],.006,.003,.006)
    for j,y in enumerate((.700,.733,.766,.799,.832)):   # kenara doğru sıklaşan ışık noktaları
        for i in range(9):
            x=.10+i*.056+(j%2)*.028; b=.004+.0075*(x/.6)
            if x<.585 and y>.632+.30*max(x-.05,0)**1.9+.022: A.sil('led' if x>.33 else 'satin',(x,y,float(K.z(x,y))-.004),(x,y,float(K.z(x,y))+.004),b,b*.8,n=10)
    R=Ortu(A,I.yuz,.60,1.02,1.14,-1,pay=.003,maks=2,yum=2); R.serit('black',[(0,1.082),(.47,1.082)],.034,.001,.010); R.serit('tail',[(0,1.082),(.47,1.082)],.011,.010,.006)
    arka.plaka(A,.895,I.PLAKA['kale'])
EK=dict(kale=kale,pasa=pasa,bozkir=bozkir)

def norvexe(A,T):
    """düz burun yerine: geniş alt hava girişi, köşe girişleri, boydan boya ışık çizgisi, bölücü"""
    I=_i(); K=Ortu(A,I.yuz,.62,lambda x: .235+.10*np.clip((x-.40)/.22,0,1)**2,lambda x: .455-.16*np.clip((x-.30)/.32,0,1)**1.6,pay=.004,maks=2,yum=2,nx=48,ny=26)
    K.levha('black',0.,nx=48,ny=12); K.levha('mesh',.004,0,.57,.022,.022,kal=.002,nx=40,ny=8)
    for y in (.300,.345,.390): K.serit('carbon',[(0,y),(.50-.9*(y-.300),y)],.0055,.006,.008)
    for x in (.20,): K.serit('carbon',[(x,.250),(x,.440)],.006,.007,.010)
    G=Ortu(A,I.yuz,.95,.20,.80,pay=.004,maks=1,yum=1,nx=70,ny=50)
    K2=Ortu(A,I.yuz,.90,lambda x: .26+.10*np.clip((x-.70)/.20,0,1),lambda x: .50+.10*np.clip((x-.70)/.20,0,1),pay=.004,maks=2,yum=1,nx=60,ny=30); K2.levha('black',0.,.700,.880,nx=14,ny=10); K2.serit('drl',[(.715,.300),(.715,.470),(.860,.570)],.0075,.006,.006)
    G.serit('black',[(0,.668),(.42,.652)],.017,.000,.006); G.serit('drl',[(0,.668),(.42,.652)],.0060,.006,.005)
    G.serit('drl',[(.430,.650),(.560,.690),(.730,.735)],.0085,.006,.005)
    z=I.yuz(A,[0.],[.26])[0]; A.kut('carbon',(0,.150,z-.05),(.66,.010,.10),.006,ayna=False); A.kut('carbon',(.74,.160,z-.17),(.16,.010,.12),.006,M=don('y',.50))
def riva58(A,T):
    I=_i(); K=Ortu(A,I.yuz,.405,.520,.660,pay=.004,maks=2,yum=1); K.levha('black',0.,0,.385,.008,.008,kal=.004); K.levha('mesh',.002,0,.380,.012,.012,kal=.002)
    for y in np.linspace(.540,.640,6): K.serit('chrome',[(0,y),(.375,y)],.0042,.004,.005)
    K.serit('chrome',[(.0,.590),(.375,.590)],.010,.006,.008); A.kut('accent',(0,.590,float(K.z(0.,.590))+.014),(.030,.022,.005),.003,ayna=False)
    r=T['teker']
    V=topla(A,('paint',))
    for z in (T['zf_'],T['zr_']):   # çamurluk ağzına krom çıta: kaynak ağın tırtıklı kesimi kapanır
        o=np.abs(np.hypot(V[:,1]-r,V[:,2]-z)-r*1.10)<.05; x=np.percentile(np.abs(V[o,0]),92); b=dict(a0=28,a1=184) if z>0 else dict(a0=-6,a1=152); dudak(A,z,r,r*1.03,r*1.12,x-.12,x+.003,'paint',**b); dudak(A,z,r,r*1.005,r*1.045,x-.04,x+.010,'chrome',**b)
def dudak(A,z,y,r0,r1,x0,x1,mat,a0=-8,a1=188,n=40):
    """yuvarlak çamurluk dudağı"""
    a=np.radians(np.linspace(a0,a1,n)); q=[(x0,r0),(x1-.006,r0),(x1,r0+.006),(x1-.004,r1)]; P=[];N=[];I=[]
    for (xa,ra),(xb,rb) in zip(q[:-1],q[1:]):
        b=sum(map(len,P)); nx,nr=(rb-ra),-(xb-xa); l=np.hypot(nx,nr); nx/=l; nr/=l
        for x,r in((xa,ra),(xb,rb)): P.append(np.c_[np.full(n,x),y+r*np.sin(a),z+r*np.cos(a)]); N.append(np.c_[np.full(n,nx),nr*np.sin(a),nr*np.cos(a)])
        i=np.arange(n-1); I.append(np.c_[i,i+1,i+n,i+1,i+n+1,i+n].reshape(-1)+b)
    P=np.concatenate(P);N=np.concatenate(N);I=np.concatenate(I).reshape(-1,3); g=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); t=(g*N[I[:,0]]).sum(1)<0; I[t]=I[t][:,::-1]; A.ek(mat,P,N,I.reshape(-1))
def regents(A,T):
    I=_i(); K=Ortu(A,I.yuz,.375,lambda x: .592+.035*np.clip((x-.28)/.095,0,1)**2,lambda x: .752-.030*np.clip((x-.28)/.095,0,1)**2,pay=.004,maks=4,yum=2)
    K.levha('chrome',0.,kal=.02); K.levha('black',.003,0,.363,.011,.011,kal=.004); K.levha('mesh',.005,0,.355,.017,.017,kal=.002)
    for y in (.632,.672,.712): K.serit('satin',[(0,y),(.350,y)],.0050,.006,.007)
def trailforge(A,T):
    I=_i(); R=T['teker']; kt=[]
    for z in (T['zf_'],T['zr_']): kt+=[(.45,1.2,-.05,.80,z-.52,z+.52),(-1.2,-.45,-.05,.80,z-.52,z+.52)]
    at(A,kt,('chrome','trim','black','satin'),.40); at(A,[(-.2,.75,.55,1.1,-2.8,-2.1)],('trim','clear','chrome','black'),.45)
    at(A,[(-1.2,1.2,.42,.68,2.0,2.9)],('chrome','trim'))        # eski ince tampon
    zf=float(np.median(I.yuz(A,[0.,.3,.5],[.78,.78,.78],1,('paint','chrome','trim')))); zf=min(zf,2.45)
    tampon(A,zf)
def grandtour(A,T): at(A,[(-.12,.12,.80,1.40,1.9,2.75)],('chrome','satin'),.30)   # kaput süsü
def hunkar(A,T):
    I=_i(); grandtour(A,T); R=Ortu(A,I.yuz,.62,.98,1.22,-1,pay=.004,maks=2,yum=2); 
    zs=np.linspace(-1.45,.05,7); y=[I.tavan(A,.60,z)+.032 for z in zs]
    for a,b,ya,yb in zip(zs[:-1],zs[1:],y[:-1],y[1:]): A.sil('chrome',(.60,ya,a),(.60,yb,b),.012,n=8)
    for k in (0,3,6): A.sil('chrome',(.60,y[k]-.045,zs[k]),(.60,y[k],zs[k]),.013,n=8)
KAMYON=False
def tampon(A,zf,y=.600,w=.90,boru=True,ek='accent',yb=.985):
    """çelik arazi tamponu, vinç, sis farı, çeki halkası; istenirse alçak koruma borusu ve iki ek far"""
    A.kut('trim',(0,y,zf+.045),(w,.100,.105),.040,ayna=False); A.kut('trim',(w-.02,y+.015,zf-.075),(.13,.100,.13),.045,M=don('y',.55)); A.kut('black',(0,y,zf+.145),(.30,.058,.018),.014,ayna=False); A.sil('chrome',(-.15,y,zf+.142),(.15,y,zf+.142),.034,n=16,ayna=False)
    A.kut('satin',(0,y-.130,zf-.02),(.50,.010,.13),.008,M=don('x',.45),ayna=False)
    if boru:
        for a,b in (((0,yb,zf+.11),(.52,yb,zf+.11)),((.52,yb,zf+.11),(.66,y+.10,zf+.08)),((.22,yb,zf+.11),(.22,y+.09,zf+.10))): A.sil('black',a,b,.024,n=12)
        for x in (.40,.10): q=y+.235; A.sil('black',(x,q,zf+.075),(x,q,zf+.150),.080,n=24); A.sil('chrome',(x,q,zf+.146),(x,q,zf+.154),.074,n=24); A.sil('led',(x,q,zf+.152),(x,q,zf+.158),.052,n=20)
    A.kut('housing',(.62,y+.010,zf+.148),(.105,.044,.010),.010); [A.kut('led',(.62+t*.048,y+.010,zf+.159),(.038,.030,.004),.005) for t in (-1,1)]
    an=np.linspace(0,2*np.pi,15)
    for a,b in zip(an[:-1],an[1:]): A.sil(ek,(.40,y-.080+.040*np.sin(a),zf+.165+.040*np.cos(a)),(.40,y-.080+.040*np.sin(b),zf+.165+.040*np.cos(b)),.011,n=7)
def kaya(A,c,T):
    I=_i(); at(A,[(-1.2,1.2,-.1,.50,-3,3)],('under','trim','black'),.60)
    z=float(I.yuz(A,[.70],[.98],1,('trim',))[0]); I.lamba(A,.70,.98,z,.118); A.kut('amber',(.70,.812,float(I.yuz(A,[.70],[.812],1,('trim',))[0])+.004),(.10,.018,.008),.005)
    # ızgara: kaput burnuna kadar dolu levha, yatay çıtalar, krom kaş, üç küçük işaret ışığı
    g=z-.030; A.kut('black',(0,.915,g-.05),(.545,.255,.05),.012,ayna=False); A.kut('trim',(0,1.150,g+.005),(.545,.026,.022),.010,ayna=False); A.kut('mesh',(0,.900,g+.004),(.515,.215,.002),.002,ayna=False)
    for y in np.linspace(.735,1.085,8): A.kut('satin',(0,y,g+.016),(.515,.0065,.014),.004,ayna=False)
    for x in (.17,.345): A.kut('black',(x,.910,g+.020),(.0085,.205,.016),.004)
    A.kut('trim',(.530,.910,g+.012),(.016,.235,.026),.006); A.kut('trim',(0,.690,g+.012),(.545,.018,.026),.006,ayna=False)
    for x in (-.12,0,.12): A.kut('amber',(x,1.152,g+.030),(.028,.0085,.004),.003,ayna=False)
    # ayna, menteşe, hava borusu, çamurluk basamağı
    A.kut('trim',(1.035,1.335,.70),(.075,.105,.045),.022); A.kut('chrome',(1.035,1.335,.653),(.062,.090,.003),.004); A.sil('trim',(.90,1.27,.70),(1.0,1.30,.70),.016,n=8)
    arka.plaka(A,.74,I.PLAKA['kaya'],x=.52)
    if not KAMYON:
        I.sepet(A,-1.55,.10,.66,n=6); tampon(A,z+.02,.560,.90,True,'accent',.80)
        A.sil('black',(.985,1.20,.98),(.905,1.86,.60),.030,n=14,ayna=False); A.kut('black',(.905,1.90,.625),(.045,.050,.065),.018,ayna=False)
EK['kaya']=lambda A,c,T: ek90.kaya(A,c,T)
SON=dict(fr1=ek90.fr1,grandtour=grandtour,norvexe=norvexe,riva58=riva58,regents=regents,trailforge=trailforge,hunkar=hunkar)
def son(ad,A,T):
    if ad in SON: SON[ad](A,T)
