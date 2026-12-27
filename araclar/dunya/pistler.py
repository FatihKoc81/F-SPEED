import sys; sys.path.insert(0,'/home/user/w/mod')
from dunya import *; import esya as E, sehir as S
def koru():
    T=dict(cp=[(0,0,0),(0,-200,1),(0,-400,2),(30,-540,1),(130,-610,-2),(260,-600,-7),(370,-640,-10),(490,-640,-10),(580,-570,-8),(560,-470,-5),(450,-440,0),(340,-400,5),(310,-300,9),(380,-220,11),(500,-190,9),(610,-120,6),(640,0,3),(590,110,1),(470,140,0),(380,90,0),(290,110,-1),(230,210,-2),(140,290,-3),(40,280,-3),(0,180,-1.5)],
      en=13.,duvar=10.,kacis=24.,bordur=True,cakil=1.,set=5.,tepe=34.,sirt=62.,gunes=(.52,.80,-.62),duvar_ozel=[(-60,150,-1,8.6),(-40,150,1,9.4)])
    d=kur(T); d.P_yum=d.P[:,1]; G=Ag(110.); t0=time.time(); arazi(d,G); seritler(d,G); n=d.n; yas=[]
    E.bariyer(d,G,atla=[(-60,150,-1)]); E.beton(d,G,-60,150,-1); E.izler(d,G)
    for s in (-1,1):
        m=(d.cakil[s]>.55); E.lastik_duvar(d,G,s,m); b=np.where(m&~np.roll(m,1))[0]
        for a in b:
            c=a; 
            while m[(c+1)%n]: c+=1
            if c-a>14: E.pano_dizi(d,G,s,a+2,c-1,ras=int(a)); 
        # fren tabelaları
        ff=np.where((d.fren>.5)&(np.roll(d.fren,1)<=.5))[0]
        for a in ff:
            for k in range(3): E.tabela(d,G,s,a-6+k*12,3-k)
    E.tribun(d,G,18,66,1,yasak=yas); E.tribun(d,G,72,112,1,yasak=yas,renk=(.42,.03,.03,1)); E.pit_bina(d,G,8,78,-1,yasak=yas); E.kemer(d,G,4,0); E.kemer(d,G,430,2); E.kemer(d,G,1180,6)
    E.tel_orgu(d,G,1,10,120); E.pano_dizi(d,G,1,120,200); E.pano_dizi(d,G,-1,150,215,ras=2)
    for i,s in ((300,-1),(600,-1),(1010,-1),(1440,-1),(770,1)): E.tribun(d,G,i-14,i+14,s,e=7,kat=9,cati=(i in (300,1440)),yasak=yas,renk=[(.05,.1,.3,1),(.42,.03,.03,1),(.5,.35,.03,1)][i%3])
    for i,s,k in ((205,1,0),(255,-1,3),(395,1,7),(470,-1,1),(545,-1,4),(640,1,5),(735,-1,0),(850,1,6),(905,-1,2),(985,-1,3),(1090,-1,0),(1170,1,4),(1290,1,1),(1365,-1,7),(1490,-1,5),(1535,1,6)): E.buyuk_pano(d,G,i,s,k=k,e=8)
    for a,s in ((155,1),(330,-1),(655,1),(870,-1),(1050,-1),(1330,-1),(1500,1)): E.bayraklar(d,G,s,a,a+36)
    E.direkler(d,G,1,8,200); E.direkler(d,G,-1,90,260)
    for i,s,m in ((225,-1,5),(340,-1,3),(560,-1,4),(700,1,4),(930,-1,3),(1110,-1,4),(1250,1,3),(1465,-1,4)): E.cadir(d,G,i,s,14,m,yas,renk=[E.BEYAZ,(.05,.10,.35,1),(.5,.03,.03,1)][i%3])
    ag=agaclar(d,yas); M,bil=pickle.load(open(AG+'model.pkl','rb')); print('ağaç',len(ag),'süre',round(time.time()-t0)); golge(d,G,ag,M,T['gunes']); print('gölge',round(time.time()-t0)); return d,G,ag,T
def daglar():
    T=dict(cp=[(0,0,20),(0,-300,22),(10,-620,28),(90,-860,38),(260,-1010,50),(480,-1060,60),(700,-1010,66),(880,-1080,70),(1060,-1230,72),(1290,-1270,66),(1480,-1160,56),(1540,-950,46),(1440,-740,40),(1290,-560,36),(1250,-330,30),(1360,-110,24),(1420,120,18),(1310,330,12),(1080,420,8),(830,380,6),(600,420,6),(380,540,8),(170,520,12),(50,380,16),(5,200,18.5)],
      en=15.,duvar=10.4,kacis=2.,bordur=False,cakil=0.,vmax=100.,g=11.,dag=24.,vadi=17.,yan=0.,set=3.,pay=5.5,tepe=58.,sirt=120.,gunes=(.60,.42,-.68),orman=.75,seyrek=.42,agac_pay=9.,cam_esik=.52,agac_ara=7.5,yamac_ozel=[(-70,60,0,.12)])
    d=kur(T); d.P_yum=d.P[:,1]; G=Ag(160.); t0=time.time(); arazi(d,G,adim=6.); ufuk(d,G); seritler(d,G); n=d.n; yas=[]
    E.bariyer(d,G); E.izler(d,G,yogun=.35); E.ok_dizisi(d,G); E.kemer(d,G,4,0)
    for i,a in ((300,('yon1','yon2')),(1010,('yon2',)),(1720,('yon3','yon1')),(2380,('yon1',))): E.portal(d,G,i,a)
    for i in (560,1980): E.ust_gecit(d,G,i)
    E.tabelalar(d,G,[(120,1,'hiz',1.1,1.1),(395,1,'viraj',1.2,1.2),(700,-1,'km',.9,.9),(860,1,'viraj',1.2,1.2),(1150,1,'hiz',1.1,1.1),(1290,1,'viraj',1.2,1.2),(1500,1,'yon2',4.4,1.1),(1640,1,'viraj',1.2,1.2),(1850,-1,'km',.9,.9),(2080,1,'viraj',1.2,1.2),(2260,1,'hiz',1.1,1.1),(2520,1,'viraj',1.2,1.2),(2700,1,'yon3',4.4,1.1)])
    for a,b,s in ((30,520,1),(620,1100,-1),(1180,1660,1),(2020,2600,-1)): E.elektrik(d,G,s,a,b)
    for i,s,k in ((90,-1,0),(480,1,3),(940,-1,1),(1400,1,7),(1800,-1,5),(2200,1,4),(2820,-1,6)): E.buyuk_pano(d,G,i,s,k=k,e=11)
    d.kaya=E.kayalar(d); ag=agaclar(d,yas); M,bil=pickle.load(open(AG+'model.pkl','rb')); print('ağaç',len(ag),'kaya',len(d.kaya),'süre',round(time.time()-t0)); golge(d,G,ag,M,T['gunes'],piksel=.6); return d,G,ag,T
def _bitir(d,G,T,yas,ek=(),piksel=.5,agac=True):
    t0=time.time(); ag=agaclar(d,yas) if agac else np.zeros((0,6),np.float32); ek=np.array(ek,np.float32).reshape(-1,6); ag=np.concatenate([ag,ek]).astype(np.float32); M,bil=pickle.load(open(AG+'model.pkl','rb')); golge(d,G,ag,M,T['gunes'],piksel=piksel); print('ağaç',len(ag),'gölge sn',round(time.time()-t0)); return d,G,ag,T
def merkez():
    """MERKEZ: gündüz şehir sokak pisti"""
    T=dict(cp=[(0,0,3),(0,-260,3),(40,-400,4),(160,-470,6),(300,-440,9),(370,-330,11),(340,-200,10),(250,-140,8),(230,-40,6),(300,60,5),(330,200,4),(250,320,3),(110,360,2),(-30,330,2),(-120,250,2),(-150,130,2.5),(-80,60,3)],
      en=14.,duvar=8.6,kacis=7.,bordur=True,cakil=0.,set=0.,tepe=0.,sirt=0.,gunes=(.62,.74,-.42),orman=0.,seyrek=0.)
    d=kur(T); d.P_yum=d.P[:,1]; G=Ag(130.); r=np.random.default_rng(21); arazi(d,G,adim=9.); seritler(d,G); n=d.n; yas=[]; ek=[]
    for s in (-1,1): E.beton(d,G,0,n,s,h=.95); E.lastik_duvar(d,G,s,(d.fren>.45)&(-s*d.k_s>-.002)&(np.roll(-s*d.k_s,-18)>.006))
    E.izler(d,G,yogun=.8); E.tribun(d,G,16,60,1,yasak=yas); E.tribun(d,G,64,100,1,yasak=yas,renk=(.42,.03,.03,1)); E.pit_bina(d,G,8,66,-1,yasak=yas); E.kemer(d,G,4,0); E.kemer(d,G,330,2); E.kemer(d,G,760,4)
    for i,s in ((262,-1),(520,1),(655,-1),(890,-1)): E.tribun(d,G,i-13,i+13,s,e=6,kat=8,cati=True,yasak=yas,renk=[(.05,.1,.3,1),(.42,.03,.03,1)][i%2])
    D=S.Dolu(d); S.tribun_ekle(D,yas); S.sokak(d,G,D,r,e0=8.5,h=(17,38)); m=S.dolgu(d,G,D,r,ara=37.,pay=360.,yuk=(28,125)); print('bina',len(D.L))
    for s in (-1,1): 
        S.lambalar(d,G,s,6 if s>0 else 13,n-6,adim=17); S.sira_agac(d,ek,s,3,n,adim=8,e=3.6,tur=2,r=r); E.tel_orgu(d,G,s,0,n-1,h=2.4,e=.3)
        for a in range(110,n-40,120): E.pano_dizi(d,G,s,a,a+44,e=-.32,h0=.02,h=.86,ras=a//40)
    ek=[q for q in ek if not any((abs((q[0]-x)*c+(q[2]-z)*sn)<hx+1)&(abs(-(q[0]-x)*sn+(q[2]-z)*c)<hz+1) for x,z,c,sn,hx,hz in yas)]
    for i,s,k in ((180,-1,3),(420,1,7),(600,-1,1),(820,1,5)): E.buyuk_pano(d,G,i,s,k=k,e=4,w=8.5,h=3.4,ay=6)
    return _bitir(d,G,T,yas,ek,agac=False)
def kiyi():
    """KIYI: deniz kenarı yol, beyaz evler, çamlık yamaç"""
    T=dict(cp=[(0,0,7),(0,-400,8),(30,-520,10),(120,-600,15),(240,-610,22),(330,-560,28),(350,-470,31),(300,-390,31),(310,-300,29),(390,-250,27),(420,-150,24),(390,-50,20),(310,0,16),(230,-10,14),(160,40,12),(140,130,10),(80,190,8),(10,170,7),(-5,90,6.6)],
      en=13.,duvar=9.6,kacis=7.,bordur=True,cakil=.7,set=3.,dag=13.,vadi=6.,yan=.55,pay=5.5,tepe=42.,sirt=95.,gunes=(-.58,.66,-.48),orman=.95,seyrek=.8,agac_pay=7.,cam_esik=.50,deniz=lambda x,z: np.maximum(-23-x+7*np.sin(z/90.)+3*np.sin(z/31.),(z-265+14*np.sin(x/70.))),kiyi=11.,yamac_ozel=[(-160,300,-1,-1.),(-60,60,1,.1)])
    d=kur(T); d.P_yum=d.P[:,1]; G=Ag(150.); r=np.random.default_rng(31); arazi(d,G,adim=6.); 
    T['ufuk_kes']=True; seritler(d,G); n=d.n; yas=[]; S.deniz(d,G,T['deniz'],y=.2)
    E.bariyer(d,G); E.izler(d,G,yogun=.6); E.kemer(d,G,4,0); E.tribun(d,G,14,52,1,yasak=yas); E.tribun(d,G,60,90,1,yasak=yas,renk=(.42,.03,.03,1))
    for s in (-1,1): m=(d.cakil[s]>.5); E.lastik_duvar(d,G,s,m)
    D=S.Dolu(d); S.tribun_ekle(D,yas); from dunya import arz_h; m=0
    for q in range(5000):
        x,z=r.uniform(d.P[:,0].min()-60,d.P[:,0].max()+240),r.uniform(d.P[:,2].min()-240,d.P[:,2].max()+40); c=np.array([x,0,z]); y=arz_h(d,np.array([x-5,x+5,x,x]),np.array([z,z,z-5,z+5])); 
        if T['deniz'](x,z)>-14 or y.max()-y.min()>4.5 or fbm(np.array([x/150.]),np.array([z/150.]),2,91)[0]<.5: continue
        w=r.uniform(9,14); on=np.array([-1.,0,r.normal()*.25]); 
        if not D.uygun(c,on,w,9.,7): continue
        c[1]=y.min()+.7; S.ev(G,c,on,r,w=w,dp=r.uniform(8,10),kat=int(r.integers(1,4))); D.koy(c,on,w+5,14); yas.append((x,z,1,0,w/2+1,6)); m+=1
        if m>95: break
    print('ev',m); S.lambalar(d,G,-1,20,300,adim=16)
    for a,b,s in ((100,200,1),(420,520,-1),(760,840,1)): E.pano_dizi(d,G,s,a,b,ras=a//30)
    for i,s,k in ((250,1,2),(480,1,5),(700,-1,3),(930,1,1)): E.buyuk_pano(d,G,i%n,s,k=k,e=9)
    E.ok_dizisi(d,G,esik=.008); d.kaya=E.kayalar(d,yogun=.7); return _bitir(d,G,T,yas)
def akcakoca():
    """AKÇAKOCA: Karadeniz kıyısı; uzun sahil düzlüğü, çam ve kayın ormanı, yamaçta evler (pist çizgisi F-SPEED Chroma 9.6.0'dan)"""
    T=dict(cp=[(0,0,6),(0,-250,6),(0,-510,7),(42,-628,9.5),(165,-680,14),(276,-627,19),(322,-500,24),(421,-452,28),(531,-490,31),(624,-440,32),(654,-318,30),(599,-217,27),(470,-155,24.5),(372,-198,24),(288,-302,22),(191,-310,18),(142,-224,15),(194,-114,14),(365,-8,16),(413,108,15),(349,208,12),(205,245,9),(60,200,7),(2,110,6.2)],
      en=13.5,duvar=9.8,kacis=9.,bordur=True,cakil=.7,set=3.5,dag=11.,vadi=6.5,yan=.45,pay=5.5,tepe=62.,sirt=150.,gunes=(-.46,.70,-.55),orman=1.,seyrek=.95,agac_pay=6.5,cam_esik=.43,agac_kiyi=26.,deniz=lambda x,z: np.maximum(-24-x+8*np.sin(z/110.)+3*np.sin(z/37.),-9999.),kiyi=12.,yamac_ozel=[(-130,290,-1,-1.),(-60,215,1,.12)])
    d=kur(T); d.P_yum=d.P[:,1]; G=Ag(150.); r=np.random.default_rng(81); arazi(d,G,adim=6.5)
    seritler(d,G); n=d.n; yas=[]; S.deniz(d,G,T['deniz'],y=.2)
    E.bariyer(d,G); E.izler(d,G,yogun=.7); E.kemer(d,G,4,0); E.kemer(d,G,n//2,3); E.tribun(d,G,14,54,1,yasak=yas); E.tribun(d,G,60,92,1,yasak=yas,renk=(.04,.20,.32,1))
    for s in (-1,1): m=(d.cakil[s]>.5); E.lastik_duvar(d,G,s,m)
    for i,s in ((n*36//100,1),(n*70//100,-1)): E.tribun(d,G,i-12,i+12,s,e=7,kat=8,cati=False,yasak=yas,renk=(.42,.03,.03,1))
    D=S.Dolu(d); S.tribun_ekle(D,yas); m=0
    for q in range(6000):
        x,z=r.uniform(d.P[:,0].min()-60,d.P[:,0].max()+220),r.uniform(d.P[:,2].min()-220,d.P[:,2].max()+220); c=np.array([x,0,z]); y=arz_h(d,np.array([x-5,x+5,x,x]),np.array([z,z,z-5,z+5]))
        if T['deniz'](x,z)>-16 or y.max()-y.min()>4.2 or fbm(np.array([x/130.]),np.array([z/130.]),2,97)[0]<.54: continue
        w=r.uniform(9,13); on=np.array([-1.,0,r.normal()*.3])
        if not D.uygun(c,on,w,9.,7): continue
        c[1]=y.min()+.7; S.ev(G,c,on,r,w=w,dp=r.uniform(8,10),kat=int(r.integers(1,4))); D.koy(c,on,w+5,14); yas.append((x,z,1,0,w/2+1,6)); m+=1
        if m>80: break
    print('ev',m,'n',n); S.lambalar(d,G,-1,20,270,adim=16)
    for a,b,s in ((104,190,1),(n*30//100,n*30//100+80,-1),(n*62//100,n*62//100+70,1),(n*84//100,n*84//100+70,-1)): E.pano_dizi(d,G,s,a,b,ras=a//30)
    for i,s,k in ((240,1,2),(n*41//100,1,5),(n*55//100,-1,3),(n*78//100,1,1),(n*92//100,-1,7)): E.buyuk_pano(d,G,i%n,s,k=k,e=9)
    E.bayraklar(d,G,1,200,236); E.ok_dizisi(d,G,esik=.008); K=np.array(E.kayalar(d,yogun=.45)); ok=np.ones(len(K),bool)
    for cx,cz,cs,sn,hx,hz in yas: rx=(K[:,0]-cx)*cs+(K[:,2]-cz)*sn; rz=-(K[:,0]-cx)*sn+(K[:,2]-cz)*cs; ok&=~((abs(rx)<hx+4+3*K[:,4])&(abs(rz)<hz+4+3*K[:,4]))
    d.kaya=K[ok]; print('kaya',len(K),ok.sum()); return _bitir(d,G,T,yas)
def liman():
    """LİMAN: konteyner sahası, vinçler, gemiler"""
    T=dict(cp=[(0,0,3),(0,-190,3),(35,-285,3),(130,-320,3),(450,-320,3),(525,-290,3),(535,-215,3),(475,-165,3),(385,-160,3),(335,-100,3),(345,-15,3),(410,50,3),(395,150,3),(300,180,3),(215,130,3),(140,140,3),(80,190,3),(20,160,3),(2,80,3)],
      en=14.,duvar=9.4,kacis=9.,bordur=True,cakil=0.,set=0.,tepe=0.,sirt=0.,gunes=(.55,.70,.46),orman=0.,seyrek=0.,deniz=lambda x,z: -(z+372.),kiyi=3.)
    d=kur(T); d.P_yum=d.P[:,1]; G=Ag(140.); r=np.random.default_rng(41); arazi(d,G,adim=8.,pay=420.); seritler(d,G); n=d.n; yas=[]; S.deniz(d,G,T['deniz'],y=.1); import esya
    for s in (-1,1): E.beton(d,G,0,n,s,h=.95); E.lastik_duvar(d,G,s,(d.fren>.45)&(np.roll(-s*d.k_s,-18)>.006))
    E.izler(d,G); E.kemer(d,G,4,0); E.kemer(d,G,300,3); E.tribun(d,G,12,50,1,yasak=yas); E.tribun(d,G,56,84,1,yasak=yas,renk=(.42,.03,.03,1)); D=S.Dolu(d); S.tribun_ekle(D,yas)
    G.ek('beton',*kutu(yer(np.array([260.,.6,-375.]),(1,0,0)),(720,2.4,3.)),yer=(260,0,-375)); 
    for x in (-60,60,185,330,455,610): S.vinc(G,np.array([x+0.,2.7,-357.]),(1,0,0),(0,0,-1),renk=[(.62,.16,.02,1),(.05,.17,.36,1)][(x//60)%2])
    for x,z,o in ((95,-398,1),(395,-398,-1),(-190,-470,1)): S.gemi(G,np.array([x+0.,-.6,z+0.]),(o,0,.0 if z>-420 else .4),r)
    for q in range(2600):
        x,z=r.uniform(-300,840),r.uniform(-345,460); nx,nz=int(r.integers(2,6)),int(r.integers(3,8)); on=(0,0,1) if r.random()<.75 else (1,0,0); w,dp=nx*12.7,nz*2.75; c=np.array([x,2.9,z]); 
        if z<-338+dp/2: continue
        ro,ds,_=yakin(d,c[[0]],c[[2]],4)
        if ds[0]>270 and r.random()<.7: continue
        if not D.uygun(c,on,w,dp,6.5): continue
        D.koy(c,on,w+7,dp+7); 
        if ds[0]>70 and r.random()<.22: S.ambar(G,c-[0,.2,0],on,max(w,34),max(dp,18),9.5,[(.42,.44,.47,1),(.20,.30,.40,1),(.45,.18,.12,1)][r.integers(3)])
        else: S.blok(G,c,np.cross((0,1,0),S.don(on)),nx,nz,r,kat=5)
    print('blok',len(D.L)); 
    for s in (-1,1): E.direkler(d,G,s,20 if s>0 else 60,n,adim=95,e=5.,h=24); E.tel_orgu(d,G,s,0,n-1,h=2.6,e=.3); [E.pano_dizi(d,G,s,a,a+44,e=-.32,h0=.02,h=.86,ras=a//40) for a in range(100,n-40,110)]
    return _bitir(d,G,T,yas,agac=False)
def havalimani():
    """HAVALİMANI: uçak pisti, terminal, hangar"""
    T=dict(cp=[(0,0,4),(0,-350,4),(10,-650,4.5),(60,-740,5),(150,-770,5),(230,-720,5),(250,-620,5),(200,-540,4.5),(190,-450,4),(260,-380,4),(330,-300,4),(340,-180,4),(280,-100,4),(290,0,4),(250,110,4),(150,150,4),(60,130,4),(5,70,4)],
      en=14.,duvar=12.5,kacis=22.,bordur=True,cakil=.9,set=0.,tepe=6.,sirt=48.,gunes=(-.50,.76,.42),orman=.8,seyrek=.7,agac_pay=150.)
    d=kur(T); d.P_yum=d.P[:,1]; G=Ag(150.); r=np.random.default_rng(51); arazi(d,G,adim=9.); seritler(d,G); n=d.n; yas=[]; k=arz_h
    E.bariyer(d,G); E.izler(d,G); E.kemer(d,G,4,0); E.kemer(d,G,520,3); E.tribun(d,G,14,58,1,yasak=yas); E.tribun(d,G,64,98,1,yasak=yas,renk=(.42,.03,.03,1)); D=S.Dolu(d); S.tribun_ekle(D,yas)
    for s in (-1,1): E.lastik_duvar(d,G,s,d.cakil[s]>.5)
    def yama(x0,x1,z0,z1,mat,C=(1,1,1,1),h=.10,ad=14.):
        nx,nz=max(2,int((x1-x0)/ad)),max(2,int((z1-z0)/ad)); X,Z=np.meshgrid(np.linspace(x0,x1,nx),np.linspace(z0,z1,nz)); Y=arz_h(d,X,Z)+h; izgara(G,mat,'ap%d_%d'%(x0,z0),np.stack([X,Y,Z],-1),X-x0,Z-z0,np.broadcast_to(np.array(C,float),X.shape+(4,)),True)
    for z0 in range(-1100,420,152): yama(-172,-127,z0,z0+152,'apron',h=.22); [yama(x,x+.9,z0,z0+152,'renk',(.62,.62,.6,1),h=.27) for x in (-170.5,-129.5)]; [yama(-150.4,-149.5,z0+a,z0+a+30,'renk',(.62,.62,.6,1),h=.27) for a in (10,60,110)]
    yama(-104,-86,-1100,420,'apron',h=.2); [yama(-128,-86,z,z+18,'apron',h=.21) for z in (-900,-560,-200,160)]; 0
    yama(28,104,-520,-228,'apron',h=.2)
    S.terminal(G,np.array([122.,3.5,-376.]),(-1,0,0),w=262,dp=32,h=15); S.kule(G,np.array([112.,3.5,-222.]),h=30.); yas.append((122,-376,1,0,26,140)); yas.append((112,-222,1,0,12,12))
    for j,z in enumerate((-272,-336,-404,-470)): S.ucak(G,np.array([64.,arz_h(d,64,z)+.2,z+0.]),(1,0,.0),ol=1.12,kuyruk=[(.05,.13,.32,1),(.45,.04,.04,1),(.04,.25,.16,1),(.5,.3,.03,1)][j])
    S.ucak(G,np.array([-150.,arz_h(d,-150,-420)+.3,-420.]),(0,0,-1),ol=1.3,kuyruk=(.45,.04,.04,1)); S.ucak(G,np.array([-95.,arz_h(d,-95,-560)+.3,-560.]),(0,0,1),ol=1.2); S.ucak(G,np.array([-62.,arz_h(d,-62,-300)+.3,-300.]),(1,0,-.35),ol=1.12,kuyruk=(.5,.3,.03,1))
    for x,z,on in ((-72,-150,(1,0,0)),(-72,-212,(1,0,0)),(-72,-88,(1,0,0)),(450,-250,(-1,0,0)),(455,-190,(-1,0,0)),(452,-310,(-1,0,0)),(400,60,(-1,0,.1)),(400,125,(-1,0,.1)),(330,-660,(-1,0,.2))): S.hangar(G,np.array([x+0.,arz_h(d,x,z)-.1,z+0.]),on,renk=[(.55,.57,.60,1),(.22,.32,.42,1),(.60,.58,.52,1)][abs(x+z)%3]); yas.append((x,z,1,0,34,34))
    yama(-104,-40,-250,-50,'apron',h=.19); yama(360,430,-345,-150,'apron',h=.19)
    for a,b,s in ((100,300,-1),(110,190,1),(560,640,1),(760,840,-1)): E.pano_dizi(d,G,s,a,b,ras=a//30)
    for i,s,kk in ((340,1,0),(470,1,2),(620,1,5),(850,-1,7),(980,1,3)): E.buyuk_pano(d,G,i%n,s,k=kk,e=8)
    for a,s in ((330,-1),(700,1),(1010,-1)): E.bayraklar(d,G,s,a%n,a%n+36)
    E.direkler(d,G,1,120,n-60,adim=130,h=20); return _bitir(d,G,T,yas)
def otoban():
    """OTOBAN: hız ovali, geniş otoyol, yeşil tepeler"""
    T=dict(cp=[(0,0,8),(0,-500,14),(0,-1000,20),(76,-1184,22),(260,-1260,23),(444,-1184,22),(520,-1000,20),(520,-500,13),(520,0,9),(520,500,14),(520,1000,20),(444,1184,22),(260,1260,22),(76,1184,20),(0,1000,17),(0,500,10)],
      en=18.,duvar=12.6,kacis=2.,bordur=False,cakil=0.,vmax=140.,g=15.,dag=11.,vadi=9.,set=2.,pay=5.5,tepe=46.,sirt=95.,gunes=(.62,.66,-.42),orman=.9,seyrek=.75,agac_pay=8.,yamac_ozel=[(-80,80,0,.1)])
    d=kur(T); d.P_yum=d.P[:,1]; G=Ag(200.); arazi(d,G,adim=8.); ufuk(d,G,boy=170.); seritler(d,G); n=d.n; yas=[]
    E.bariyer(d,G); E.izler(d,G,yogun=.25); E.kemer(d,G,4,0); E.tribun(d,G,14,54,1,yasak=yas); E.pit_bina(d,G,8,60,-1,yasak=yas)
    for i,a in ((260,('yon1','yon2')),(880,('yon3',)),(1500,('yon2','yon1')),(2050,('yon3','yon1')),(2560,('yon2',))): E.portal(d,G,i%n,a,h=6.8)
    for i in (420,1180,1760,2330): E.ust_gecit(d,G,i%n,h=7.)
    for a,b,s in ((110,560,1),(1000,1400,-1),(1850,2280,1)): E.elektrik(d,G,s,a,b)
    for s in (-1,1): S.lambalar(d,G,s,30 if s>0 else 40,n-20,adim=24,e=1.,h=11.)
    for i,s,k in ((150,1,0),(330,-1,3),(700,1,1),(1080,-1,7),(1330,1,5),(1650,-1,4),(1990,1,6),(2240,-1,2),(2500,1,0)): E.buyuk_pano(d,G,i%n,s,k=k,e=10,w=13,h=5)
    E.tabelalar(d,G,[(200,1,'hiz',1.2,1.2),(620,1,'yon1',4.6,1.15),(950,1,'viraj',1.3,1.3),(1700,1,'yon3',4.6,1.15),(2180,1,'viraj',1.3,1.3)]); d.kaya=E.kayalar(d,yogun=.35); return _bitir(d,G,T,yas,piksel=.65)
def uzak_birles(d,G,ag):
    """uzak ağaç kartları hücre başına tek ağ: pist yakınında 110 m (u0), hep uzakta kalanda 330 m (u1)"""
    if not len(ag): return
    M,bil=pickle.load(open(AG+'model.pkl','rb')); ks=list(M); w=2048.; h=110.; Q=d.P[::4][:,[0,2]]
    cx=np.floor(ag[:,0]/h); cz=np.floor(ag[:,2]/h); mer=np.stack([(cx+.5)*h,(cz+.5)*h],1); uz=np.sqrt(((mer[:,None]-Q[None])**2).sum(-1).min(1)); ton=np.mod(ag[:,0]*.731+ag[:,2]*.317,1.)
    kk=[(0,int(a),int(b)) if u<=340 else (1,int(a//3),int(b//3)) for a,b,u in zip(cx,cz,uz)]; from collections import defaultdict; H=defaultdict(list)
    for i,k in enumerate(kk): H[k].append(i)
    for k,L in H.items():
        P=[];N=[];U=[];C=[]
        for i in L:
            x,y,z,yon,ol,t=ag[i]; j,R,Hh=bil[ks[int(t)]]; u0,u1=j*341/w,(j+1)*341/w
            for b in range(2):
                an=b*np.pi/2+.3+yon; X=np.array([np.cos(an),0,-np.sin(an)]); q=np.array([-X*R,X*R,X*R+[0,Hh,0],-X*R+[0,Hh,0]])*ol+[x,y,z]; P.append(q); N.append(np.array([-X*.6+[0,.5,0],X*.6+[0,.5,0],X*.5+[0,.8,0],-X*.5+[0,.8,0]])); v0,v1=b*.5,(b+1)*.5; U.append([(u0,v1),(u1,v1),(u1,v0),(u0,v0)]); C.append([(1,ton[i],0,1)]*4)
        P=np.concatenate(P);N=np.concatenate(N);N/=np.linalg.norm(N,axis=1,keepdims=True); m=len(P)//4; I=(np.arange(m)[:,None]*4+np.array([0,1,2,0,2,3])).reshape(-1); G.ek('uzak',P,N,np.concatenate(U),I,C=np.concatenate(C),grup='u%d_%d_%d'%k)
    print('uzak hücre',len(H))
def yaz(ad,d,G,ag,T):
    uzak_birles(d,G,ag)
    os.makedirs(CIK,exist_ok=True); tri=glb(d,G,CIK+ad+'.glb'); y={s:E.kenar_y(d,s) for s in (-1,1)}; W={}
    for s in (-1,1): q=d.P+d.R*(s*d.B[s])[:,None]; q[:,1]=y[s]; W[s]=q
    j=dict(n=d.n,adim=d.ds,uzunluk=d.n*d.ds,en=T['en'],gunes=list(T['gunes']),P=b64(d.P),R=b64(d.R),T=b64(d.T),hiz=b64(d.v),ideal=b64(d.y),yaricap=b64(np.minimum(1/np.maximum(np.abs(d.k),1e-4),9999)),sag=b64(d.B[1]),sol=b64(d.B[-1]),duvar_sag=b64(W[1]),duvar_sol=b64(W[-1]),bordur_sag=b64(d.bor[1]),bordur_sol=b64(d.bor[-1]),cakil_sag=b64(d.cakil[1]),cakil_sol=b64(d.cakil[-1]),kaya=b64(getattr(d,'kaya',np.zeros((0,6)))),agac=b64(ag),turler=['mese','kayin','ihlamur','cali','cam_a','cam_b'])
    json.dump(j,open(CIK+ad+'.json','w')); print(ad,'üçgen',tri,'glb MB',os.path.getsize(CIK+ad+'.glb')/1e6,'json KB',os.path.getsize(CIK+ad+'.json')//1000)
def agac_glb():
    M,bil=pickle.load(open(AG+'model.pkl','rb')); W=glt.W(); mats=['yaprak','cam','kabuk']; W.j['materials']=[dict(name=m) for m in mats]
    from agacmodel import uzak_ag
    for k,G in M.items():
        for ek,A in (('',G),): W.j['meshes'].append(dict(name=k+ek,primitives=[W.prim(P,N,U,I,mats.index(m),C=C) for (_,m),P,N,U,I,C in A.al()])); W.j['nodes'].append(dict(name=k+ek,mesh=len(W.j['meshes'])-1)); W.j['scenes'][0]['nodes'].append(len(W.j['nodes'])-1)
    W.save(CIK+'agac.glb')
if __name__=='__main__':
    if sys.argv[1]=='agac': agac_glb()
    else: yaz(sys.argv[1],*globals()[sys.argv[1]]())
