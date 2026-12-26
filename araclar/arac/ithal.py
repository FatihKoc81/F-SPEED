"""Ticari kullanıma izinli hazır modellerden oyun gövdesi (kaynak ve lisans: godot/assets/cars/CREDITS.md).
Teker, rozet, logo ve plaka yazısı çıkarılır; malzemeler oyunun malzemelerine bağlanır, sadeleştirilir, aks düzeni oyuna taşınır.
python3 ithal.py <ad> <klasör>   (modeller KOK altında; kaynak adresleri CREDITS'te)"""
import sys,json,os,glob
import numpy as np, glt, hiper, arka
from arac import Arac,don
KOK=os.environ.get('MODEL_KOK','/home/user/w/ara/m'); AT=None
def yon(z,on,ar): return lambda c: np.where(c[:,2]>z,0,1),(on,ar)
SH=KOK+'/showroom/client/public/3d'
C=dict(
 heritage72=dict(yol=KOK+'/must67/models/mustang/scene.gltf',boy=4.70,teker=('SideWall','Tread'),at=('Wheel','BrakeCaliber','BrakeDisc','BrakeDiscInner','SideWall','Tread','GlassYellow','GlassBlue'),
  m={'Paint':'paint','Interior':'interior','Chrome':'chrome','BlackPolished':'black','Material.005':'housing','GlassHeadlight':'clear','Emissive01':'led','Rubber':'trim','Glass':'glass','Glass_TailLight':'tail','ChromeFlat':'satin','NumberPlate':'plate','Mesh':'mesh','Material.004':'black','Material':'chrome','TailLightInsideDark':'lens','TailLightInside':'lens','Mirror':'chrome','Material.001':'tail','EmissiveRed':'tail','Material.002':'lens'},
  butce=dict(paint=30000,interior=9000,chrome=9000),ex=[(.42,.24,-2.16),(-.42,.24,-2.16)],eye=(.36,1.10,-.12),kanat=(.98,-2.02,.72)),
 norvex=dict(yol=KOK+'/c7/public/models/corvette_c7/scene.gltf',boy=4.50,teker=('TireMaterial',),at=('TireMaterial','Brake_Caliper','Brake_Disc','material','Lug_Nuts','CorvetteWingEmblem','Blinker_Glass_Cover','License_Plate'),
  m={'Car_Paint':'paint','Car_Paint_2':'black','Glossy_Plastic':'black','Plastic':'trim','Reflectors':'chrome','Mesh':'mesh','Exhaust':'chrome','Chrome':'chrome','Interior':'interior','Tail_Lights_Red_Cover':'tail','Wipers':'trim','Exhaust_Housing':'black','Rubber':'trim','Windows':'glass','Side_Reflectors_Cover':'lens','WindowBorder':'black','Main_Headlight_Lens':'led','Headlight_Cover':'clear','Undercarriage':'under','Tail_Lights_White_Cover':'lens','Daylight_Cover':'drl','Spoiler_Light_Cover':'tail','Side_Mirrors':'chrome','Tail_Lights_Red_Cover_2':'tail','Shadow':'black','LicensePlate_Frame':'black'},
  sil=[(('chrome','black','satin'),.30,.66,.84,-2.6,-2.02)],
  butce=dict(paint=26000,black=6500,trim=4500,chrome=2500,interior=5000,mesh=2500,tail=2500,lens=1800,led=2500,drl=1500,glass=3000,clear=1200,under=3000),ex=[(.09,.33,-2.20),(-.09,.33,-2.20),(.21,.33,-2.20),(-.21,.33,-2.20)],eye=(.36,1.02,-.30),kanat=(1.20,-2.02,.84)),
 zevran=dict(yol=KOK+'/sinnik/public/3d-assets/1989_lamborghini_countach/scene.gltf',boy=4.35,teker=('Tires',),at=('WheelMetal','Tires','Logo'),ymax=140,
  m={'BodyMetal':'paint','Black':'black','Interior':'accent','Seating':'seat','Undermetal':'under','Lights':(0,'led','tail'),'SteeringWheel':'interior','Handles':'trim','Windows':'glass','SignalLights':(0,'amber','tail'),'HeadlightMetal':'chrome','Metal':'satin','HoodInterior':'black','HeadlightGlass':'clear','Mirrors':'chrome','DashControls':'interior'},
  butce={},ex=[(.42,.26,-2.24),(-.42,.26,-2.24),(.32,.26,-2.24),(-.32,.26,-2.24)],eye=(.36,.92,.05),kanat=None),
 fr1=dict(yol=glob.glob(KOK+'/ferzor/public/models/lamb*')[0]+'/scene.gltf' if glob.glob(KOK+'/ferzor/public/models/lamb*') else '',don=-90,boy=4.55,tekerler=True,at=('glass_wheel','logo','logo.001','material','tore'),
  m={'wire_000000000':'paint','Strips':'drl','glass':'glass','metal':'black','back':(0,'drl','tail'),'redlight':'tail','Material.011':'drl'},
  ada=[(-.06,.06,.25,.38,2.1,2.35),(-.15,.15,.64,.69,-2.3,-2.15)],
  butce=dict(paint=42000),ex=[],eye=(.33,.92,.30),kanat=(1.12,-2.15,.86)),
 grandtour=dict(yol=SH+'/rollsroyce_ghost/scene.gltf',boy=5.45,teker=('caw_tyre',),at=('caw_tyre','logo','weel_r','car_brakee','srew_brake','brake_small','interior_clock','interior_car_steaing_suporter','under_car_wwe'),
  m={'Car_Paint':'paint','Stainless_Steel':'chrome','seat':'seat','car_side_window_black':'black','interior_back_window_black':'black','car_bottom':'under','light':(0,'led','tail'),'phong82':'black','car_front_small_wind_grill':'mesh','car_glass':'glass','car_body333':'chrome','interior_glass_rim':'black','outterior_metal':'chrome','front_small_blacks':'black','grill':'mesh','mirror_12':'chrome','under_the_car_2_box':'under','interior_cover_grill':'mesh','interior_box_white':'seat','interior_car_side_wall':'seat','interior_white_dash_board':'seat'},diger='interior',
  sil=[(('chrome','satin','plate','black'),.14,.93,1.4,2.15,2.75)],
  butce=dict(paint=26000,chrome=12000,seat=6000,interior=6000,black=5000,led=2500,tail=1500,under=1500,mesh=2500,glass=2000),ex=[(.62,.27,-2.62),(-.62,.27,-2.62)],eye=(.40,1.20,.18),kanat=(1.10,-2.42,.80)),
 regents=dict(yol=KOK+'/aster2/game/assets/vendor/mikepan/bmw_1m.glb',don=180,boy=4.38,teker=('CoastRubber',),at=('CoastRubber','CoastAlloy','CoastBrake','BMWWhite.001','BMWBlue.001'),
  m={'CoastPaint':'paint','CoastChrome':'chrome','CoastTrim':'trim','CoastHeadlamp':'led','CoastGlass':'glass','CoastLens':'clear','CoastTaillamp':'tail','CoastPlate':'plate'},
  sil=[(('chrome','trim'),.075,.74,1.02,1.75,2.2),(('chrome','trim'),.085,.86,1.06,-2.4,-1.7)],
  butce=dict(chrome=9000,trim=9000),ex=[(.46,.29,-2.12),(-.46,.29,-2.12),(.56,.29,-2.12),(-.56,.29,-2.12)],eye=(.36,1.10,-.05),kanat=(1.20,-1.98,.78)),
 norvexe=dict(yol='/mnt/project-files/f-speed/devam/model-adaylari/khronos-carconcept/car.glb',boy=4.62,xs=.86,teker=('Tireside','Tiretread'),at=('Rim1','Rim2','Brake','Disc','Tireside','Tiretread','License'),
  m={'Paint 1 Carmine':'paint','Paint 2 Carmine':'carbon','M2':'black','Glass':'glass','Interior 1':'interior','Interior 3 Carmine':'accent','Panel Sides':'interior','Hardware':'housing','Mechanical':'under','Interior 2':'seat','Floormat':'interior','Mirror':'chrome','Headlight':'led','Brakelight':'tail','Dashboard':'screen','Signallight':'amber'},
  butce=dict(paint=30000,carbon=12000,black=9000,interior=5000,glass=3000),ex=[(.30,.30,-2.10),(-.30,.30,-2.10)],eye=(.36,.98,.10),kanat=(1.22,-2.02,.86)),
 atmaca=dict(yol=KOK+'/rrbk/autoaid/autoaid/static/models/suv/scene.gltf',boy=4.88,teker=('Tire_No_Sidewall',),at=('Tire_No_Sidewall','Brake_Hub','Brake_Disc','Material.009','Material.015','Brake_Light_Cover','Material.016'),
  m={'Glossy_Black':'black','None':'interior','Car_Paint':'paint','Chrome':'chrome','hamna':'tail','Material.008':'housing','Material.007':'led','Diff_Plastic':'trim','Blurry_Chrome':'satin','TailLights':'tail','Mat.4':'tail','Material.010':'lens','Plastic':'trim','Windows':'glass','X_Blurry_Chrome':'satin','Material.005':'black','Light_Clear_Glass':'clear','Blocker':'black','Rubber_-_Black':'trim','Darker_Clear_Glass':'lens','Material.004':'chrome','Front_Bumper_DRLs':'drl','Front_LED':'led','TailLight_LEDs':'tail','Mat.001':'satin','Red_Taillights_Bump_Glass':'tail','Front_Sig_Ligh':'amber','Mirror':'chrome'},
  ada=[(-.65,-.30,.9,1.2,-2.6,-2.),(.30,.65,.9,1.2,-2.6,-2.),(-.4,.4,.85,1.15,2.0,2.7)],
  butce=dict(paint=24000,black=14000,chrome=5000,interior=5000,trim=5000,tail=2500,led=1500,housing=1200,satin=1500,glass=2000),ex=[(.55,.30,-2.36),(-.55,.30,-2.36)],eye=(.40,1.42,.12),kanat=None),
 asteron9r=dict(yol=KOK+'/p930b/911Turbo/scene.gltf',boy=4.36,teker=('930_tire',),at=('930_tire','930_rim','coat','930_wunderbaum','930_stickers','930_lights_refraction','material_0'),ymaxm=1.42,
  m={'930_plastics':'trim','paint':'paint','930_chromes':'black','930_lights':(0,'clear','tail'),'black':'black','glass':'glass','plate':'plate'},
  sil=[(('black','trim'),.16,.66,.90,-2.2,-1.75),(('black','trim'),.95,1.13,2.,.35,1.4)],fard=True,
  ada=[(-.2,.2,.6,.95,-2.2,-1.7),(-.08,.08,.5,.95,1.5,2.2),(-.85,-.6,.8,2.2,.6,1.0),(.6,.85,.8,2.2,.6,1.0)],
  butce=dict(paint=30000,trim=14000,black=8000,glass=2500),ex=[(.44,.27,-2.02),(-.44,.27,-2.02)],eye=(.36,1.06,-.02),kanat=None),
)
def _m65(q,t):
    r,g,b=q.T; o=np.full(len(q),'trim',dtype=object); o[(b>.16)&(b>r*2.2)&(b>g*1.5)]='paint'; o[(r>.42)&(r>b*1.25)]='krem'; o[(np.abs(r-b)<.10)&(r>.30)]='chrome'; o[(r<.05)&(g<.06)&(b<.08)]='trim'; o[(np.abs(r-.13)<.05)&(np.abs(b-.21)<.05)&(g>.12)]='tonneau'
    r_=np.minimum(np.hypot(t[:,2]-29.6,t[:,1]-5.42),np.hypot(t[:,2]+21.32,t[:,1]-5.4)); o[(o!='krem')&(r_>5.6)&(r_<8.2)&(t[:,1]>5.)&(np.abs(t[:,0])>14.6)]='paint'; return o
def _m65l(q,t):
    r,g,b=q.T; o=np.full(len(q),'chrome',dtype=object); o[(r>.4)&(g<.25)]='tail'; o[(r>.6)&(g>.25)&(b<.25)]='amber'; o[(np.abs(t[:,0])<5.5)&(t[:,1]<9)]='plate'; return o
C['riva58']=dict(yol=KOK+'/must65/data/art/traffic/mustang65-05f2a294/scene.gltf',boy=4.61,merkez=((29.6,5.42),(-21.32,5.40),5.45,12.6,16.4),at=(),doku={'surfaceShader9SG':_m65,'surfaceShader10SG':_m65l},
  m={**{'surfaceShader9SG:'+k:k for k in ('trim','paint','krem','chrome','tonneau')},**{'surfaceShader10SG:'+k:k for k in ('chrome','tail','amber','plate')},'surfaceShader11SG':'glass','surfaceShader12SG':'led'},
  butce=dict(paint=26000,krem=16000,chrome=14000,trim=9000),ada=[(-.45,.45,.655,.98,1.6,2.4),(-.25,.25,.5,.8,2.0,2.5)],ex=[(.46,.24,-2.14),(-.46,.24,-2.14)],eye=(.36,1.08,-.18),kanat=None)
# --- HÜNKÂR: Ghost gövdesinden biçim değiştirme ile yüksek, dik arkalı lüks SUV
def _suv(P,N,yer):
    """yükselt, tavanı arkaya uzat, arka camı dikleştir (N sonradan üçgenlerden hesaplanır)"""
    Q=P.copy(); y=P[:,1]; z=P[:,2]; Q[:,1]=.055+y*1.135
    bel,tav=1.00,1.53; h=np.clip((y-bel)/(tav-bel),0,1); zw=np.interp(h,[0,.25,.5,.75,1],[-2.06,-1.74,-1.42,-1.12,-.78]); zn=np.interp(h,[0,.25,.5,.75,1],[-2.50,-2.44,-2.36,-2.26,-2.10]); z0=-.30; zs=-2.75
    ic=z>zw; z1=np.where(ic,z0+(z-z0)*(zn-z0)/(zw-z0),zn+(z-zw)*(zs-zn)/(zs-zw)); g=np.clip((y-.80)/.20,0,1); g=g*g*(3-2*g); Q[:,2]=np.where(z<z0,z+(z1-z)*g,z)
    # tavan arkaya doğru alçalmasın: uzayan bölümde yükselti
    a=np.clip((z0-Q[:,2])/1.6,0,1)*np.clip((h-.45)/.5,0,1)*(z<z0); Q[:,1]+=.16*np.clip((1.0-h),0,.5)*2*a*0+.075*a*np.clip(1-np.abs(h-.8)/.35,0,1)
    return Q
C['hunkar']={**C['grandtour'],'boy':5.36,'bicim':_suv,'wsk':1.10,'eye':(.40,1.42,.18),'kanat':None}
def donustur(P,N,a):
    t=np.radians(a); R=np.array([[np.cos(t),0,np.sin(t)],[0,1,0],[-np.sin(t),0,np.cos(t)]]); return P@R.T,N@R.T
def tekerbul(V):
    """teker köşelerinden merkez/yarıçap: [(xi,xo,cy,cz,R)] sağ-sol ortalaması, ön ve arka"""
    out=[]; zm=(V[:,2].min()+V[:,2].max())/2
    for s in (1,-1):
        q=V[(V[:,2]-zm)*s>0]; cz=(q[:,2].min()+q[:,2].max())/2; R=(q[:,2].max()-q[:,2].min())/2; cy=q[:,1].min()+R; x=np.abs(q[:,0]); out.append((x.min(),x.max(),cy,cz,R))
    return out
def oku(ad):
    c=C[ad]; g=glt.G(c['yol']); mats=g.j['materials']; L=[]
    for nm,mi,P,N,U,I,_,_ in g.parts():
        k=str(mats[mi].get('name') or 'M%d'%mi)
        if k.startswith('material') and k!='material' and ad=='norvex': k='material'
        P,N=donustur(P,N,c.get('don',0)); I=np.asarray(I).reshape(-1,3)
        if k in c.get('doku',{}):   # tek dokulu model: üçgenin doku rengine göre parça adı
            im=np.asarray(g.tex(mats[mi]['pbrMetallicRoughness']['baseColorTexture']).convert('RGB')).astype(float)/255; h_,w_=im.shape[:2]; u=U[I].mean(1); q=im[(np.mod(u[:,1],1)*(h_-1)).astype(int),(np.mod(u[:,0],1)*(w_-1)).astype(int)]
            ks=c['doku'][k](q,P[I].mean(1))
            for kk in np.unique(ks): L.append([nm,k+':'+kk,P,N,U,I[ks==kk]])
            continue
        L.append([nm,k,P,N,U,I])
    return c,g,L
def ek_isler(ad,A,c):
    """plaka (uydurma yazı), far içi ve benzeri küçük ekler"""
    L=A.p.pop(('Body','plate'),[])
    if L:
        V=np.concatenate([P for P,_,_ in L]); q=V[V[:,2]<0]
        if len(q): arka.plaka(A,(q[:,1].min()+q[:,1].max())/2,PLAKA[ad],z=q[:,2].min()+.006)
    if c.get('fard'):
        V=np.concatenate([P for P,_,_ in A.p[('Body','clear')]]); q=V[(V[:,1]>.55)&(V[:,0]>.4)&(V[:,2]>0)]; m=(q.min(0)+q.max(0))/2; r=(q[:,1].max()-q[:,1].min())/2; z=q[:,2].max()-.075
        A.sil('chrome',(m[0],m[1],z+.01),(m[0],m[1],z+.035),r*.93,r*.80,n=30); A.sil('housing',(m[0],m[1],z+.03),(m[0],m[1],z+.040),r*.50,r*.44,n=28); A.sil('led',(m[0],m[1],z+.03),(m[0],m[1],z+.048),r*.34,r*.30,n=20)
    if ad in('grandtour','hunkar'): # doku kartı far yerine gerçek parçalar
        L=A.p.get(('Body','led'),[]); A.p[('Body','led')]=[]; V=np.concatenate([P for P,_,_ in L]); A.p.setdefault(('Body','housing'),[]).extend(L)
        q=V[V[:,0]>0]; x0,x1=q[:,0].min(),q[:,0].max(); y0,y1=q[:,1].min(),q[:,1].max(); ym=(y0+y1)/2
        zz=lambda x: np.interp(x,*(lambda o: (q[o,0],q[o,2]))(np.argsort(q[:,0])))
        for f in (.22,.44,.66): x=x0+(x1-x0)*f; A.sil('chrome',(x,ym,zz(x)-.004),(x,ym,zz(x)+.004),.034,n=20); A.sil('led',(x,ym,zz(x)+.002),(x,ym,zz(x)+.007),.022,n=18)
        xs=np.linspace(x0+.02,x1-.02,14)
        for a,b in zip(xs[:-1],xs[1:]):
            for yy in (y0+.014,y1-.012): A.kut('drl',((a+b)/2,yy+(0 if yy>ym else 0),(zz(a)+zz(b))/2+.004),((b-a)/2+.002,.0065,.004),.002,M=don('y',-np.arctan2(zz(b)-zz(a),b-a)))
    if ad=='riva58': # yuvarlak farlar: düz beyaz yerine yansıtıcı + ampul
        L=A.p.pop(('Body','led')); V=np.concatenate([P for P,_,_ in L]); q=V[V[:,0]>0]; m=(q.min(0)+q.max(0))/2; r=(q[:,1].max()-q[:,1].min())/2; z=q[:,2].min()
        A.sil('chrome',(m[0],m[1],z-.04),(m[0],m[1],z-.010),r*.99,r*.84,n=30); A.sil('housing',(m[0],m[1],z-.02),(m[0],m[1],z-.005),r*.50,r*.44,n=28); A.sil('led',(m[0],m[1],z-.02),(m[0],m[1],z+.003),r*.34,r*.30,n=20); A.p[('Body','clear')]=L
    if ad=='norvexe': # arka: boydan boya ışık şeridi, plaka çukuru, yayıcı kanatları
        xs=np.linspace(-.60,.60,17); y=.80; zz=[arka.arkaz(A,x,y) for x in xs]
        for a,b,za,zb in zip(xs[:-1],xs[1:],zz[:-1],zz[1:]):
            M=don('y',-np.arctan2(zb-za,b-a)); A.kut('black',((a+b)/2,y,(za+zb)/2-.001),((b-a)/2+.003,.026,.008),.003,M=M,ayna=False); A.kut('tail',((a+b)/2,y,(za+zb)/2-.008),((b-a)/2+.002,.011,.005),.002,M=M,ayna=False)
        arka.plaka(A,.56,PLAKA[ad])
        for x in (-.42,-.21,0,.21,.42): A.kut('carbon',(x,.20,arka.arkaz(A,0,.30)+.16),(.006,.055,.16),.003,ayna=False)
    if ad in('norvex','zevran','fr1','atmaca'): arka.plaka(A,dict(norvex=.52,zevran=.55,fr1=.33,atmaca=.86)[ad],PLAKA[ad])
    if ad=='regents': # tek parça ızgara
        V=np.concatenate([P for P,_,_ in A.p[('Body','chrome')]]); q=V[(np.abs(V[:,0])<.42)&(V[:,1]>.55)&(V[:,1]<.85)&(V[:,2]>1.8)]; ym=(q[:,1].min()+q[:,1].max())/2; z=q[:,2].max(); h=(q[:,1].max()-q[:,1].min())/2
        A.kut('black',(0,ym,z-.035),(.40,h+.012,.050),.03,ayna=False); A.kut('mesh',(0,ym,z+.012),(.375,h-.012,.006),.005,ayna=False)
        for k in (-1,0,1): A.kut('chrome',(0,ym+k*h*.5,z+.020),(.37,.004,.004),.002,ayna=False)
PLAKA=dict(norvexe='34 FS 701',norvex='34 FS 077',zevran='34 FS 185',fr1='34 FS 063',atmaca='34 FS 516',heritage72='34 FS 672',riva58='34 FS 658',regents='34 FS 136',asteron9r='34 FS 675',grandtour='34 FS 214',hunkar='34 FS 860')
def adalar(P,T):
    """üçgenlerin bağlı parça numarası ve parça kutuları (konuma göre)"""
    _,q=np.unique(np.round(P*2e3).astype(np.int64),axis=0,return_inverse=True); q=q.reshape(-1); t=q[T]; l=np.arange(q.max()+1)
    while True:
        m=l[t].min(1); y=l.copy(); [np.minimum.at(y,l[t[:,j]],m) for j in range(3)]; y=np.minimum(y,y[l]); 
        while (y[y]!=y).any(): y=y[y]
        if (y==l).all(): break
        l=y
    lt=l[t[:,0]]; k,lt=np.unique(lt,return_inverse=True); lt=lt.reshape(-1); a=np.full((len(k),3),1e9); b=-a; tv=P[T]; np.minimum.at(a,lt,tv.min(1)); np.maximum.at(b,lt,tv.max(1)); return lt,a,b
def kaynak(P,N,I):
    """ayrık üçgenleri birleştir: aynı yerdeki ve yönü yakın köşeler tek köşe olur (sadeleştirme için)"""
    q=np.round(P/2e-4).astype(np.int64); _,g=np.unique(q,axis=0,return_inverse=True); g=g.reshape(-1); o=np.zeros((g.max()+1,3)); np.add.at(o,g,N); o/=np.linalg.norm(o,axis=1,keepdims=True)+1e-9
    yum=(N*o[g]).sum(1)>.80; k=np.where(yum,0,1+((N>0.35)*[1,2,4]).sum(1)+8*((N<-.35)*[1,2,4]).sum(1)); _,h,inv=np.unique(np.stack([g,k],1),axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1); M=np.zeros((len(h),3)); np.add.at(M,inv,N); M/=np.linalg.norm(M,axis=1,keepdims=True)+1e-9
    T=inv[np.asarray(I).reshape(-1,3)]; T=T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])]; return P[h],M,T.reshape(-1)
def ithal(ad):
    c,g,L=oku(ad); V=np.concatenate([p[2] for p in L if p[1] not in ('material_0',)]); 
    if c.get('ymax'): V=V[V[:,1]<c['ymax']]
    lo,hi=V.min(0),V.max(0); s=c['boy']/(hi[2]-lo[2]); mx=(lo[0]+hi[0])/2
    if c.get('merkez'): # tekerler gövdeyle tek ağ: ölçülmüş merkezler
        f,r_,R,xi,xo=c['merkez']; tv=np.concatenate([np.array([[x,cy+R*np.sin(a),cz+R*np.cos(a)] for x in (-xo,-xi,xi,xo)]) for cz,cy in (f,r_) for a in np.linspace(0,2*np.pi,25)])
    elif 'tekerler' in c: tv=np.concatenate([p[2] for p in L if p[0][:3] in ('BKL','BKR','FTL','FTR')])
    else: tv=np.concatenate([p[2] for p in L if p[1] in c['teker']])
    mx=(tv[:,0].min()+tv[:,0].max())/2; T=tekerbul((tv-[mx,0,0])*s); yer=min(t[2]-t[4] for t in T); aks=T[0][3]-T[1][3]; orta=(T[0][3]+T[1][3])/2; R=np.mean([t[4] for t in T])
    A=Arac(); kova={}
    for nm,k,P,N,U,I in L:
        if k in c['at'] or ('tekerler' in c and nm[:3] in ('BKL','BKR','FTL','FTR')): continue
        P=(P-[mx,0,0])*s*[c.get('xs',1.),1,1]-[0,yer,orta]; t=P[I].mean(1); kal=np.ones(len(I),bool)
        for xi,xo,cy,cz,r in [(a*c.get('xs',1.),b*c.get('xs',1.),d,e,f) for a,b,d,e,f in T]: kal&=~((np.hypot(t[:,1]-(cy-yer),t[:,2]-(cz-orta))<r*1.0)&(np.abs(t[:,0])>xi-.10)&(np.abs(t[:,0])<xo+.02))
        if c.get('merkez') and not k.endswith(':paint'):
            for xi,xo,cy,cz,r in T: kal&=~((np.hypot(t[:,1]-(cy-yer),t[:,2]-(cz-orta))<r*1.13)&(np.abs(t[:,0])>xi-.12)&(np.abs(t[:,0])<xo+.06))
        ym=c.get('ymaxm') or (c['ymax']*s if c.get('ymax') else None)
        if ym: kal&=t[:,1]<ym
        if c.get('bicim'): P=c['bicim'](P,N,0); N=glt.normals(P,I[kal].reshape(-1)) if kal.any() else N
        m=c['m'].get(k,c.get('diger'))
        if m is None: print('  eşlenmedi',k,len(I)); m='trim'
        if c.get('ada') and len(t):
            lt,a_,b_=adalar(P,I); at_=np.zeros(len(a_),bool)
            for x0,x1,y0,y1,z0,z1 in c['ada']:
                w_=(a_[:,0]>x0)&(b_[:,0]<x1)&(a_[:,1]>y0)&(b_[:,1]<y1)&(a_[:,2]>z0)&(b_[:,2]<z1); at_|=w_
                if w_.any() and c.get('yaz'): print(k,m,w_.sum(),a_[w_].min(0).round(2),b_[w_].max(0).round(2))
            kal&=~at_[lt]
        if c.get('ayri') and len(t) and m=='paint': # arka kanat ayrı ağ: garajda değişebilsin
            x0,x1,y0,y1,z0,z1,u0,u1,v0,o0,o1=c['ayri']; lt,a_,b_=adalar(P,I); w_=(a_[:,0]>x0)&(b_[:,0]<x1)&(a_[:,1]>y0)&(b_[:,1]<y1)&(a_[:,2]>z0)&(b_[:,2]<z1); q_=(w_[lt]|((np.abs(t[:,0])>u0)&(np.abs(t[:,0])<u1)&(t[:,1]>v0)&(t[:,2]>o0)&(t[:,2]<o1)))&kal; kal&=~q_
            if c.get('yaz') and w_.any(): print('kanat',k,w_.sum(),a_[w_].min(0).round(2),b_[w_].max(0).round(2))
            if q_.any(): i_,P_,N_=glt.compact(I[q_].reshape(-1),P,N); P_,N_,i_=kaynak(P_,N_,i_); A.ek(m if isinstance(m,str) else 'black',P_,N_,i_,False,'Wing2')
        for ml,sx,y0,y1,z0,z1 in c.get('sil',[]):
            for mm in ml:
                if mm==m or (not isinstance(m,str) and mm in m[1:]): kal&=~((np.abs(t[:,0])<sx)&(t[:,1]>y0)&(t[:,1]<y1)&(t[:,2]>z0)&(t[:,2]<z1))
        for mm,se in ([(m,kal)] if isinstance(m,str) else [(m[1],kal&(t[:,2]>m[0])),(m[2],kal&(t[:,2]<=m[0]))]):
            if se.any(): kova.setdefault(mm,[]).append((P,N,I[se].reshape(-1)))
    ic=('interior','seat','accent','screen','krem')
    for m,l in kova.items():
        top=sum(len(i)//3 for *_,i in l); h=c['butce'].get(m); oran=1. if not h or top<=h else h/top
        for P,N,I in l:
            I,P,N=glt.compact(I,P,N); P,N,I=kaynak(P,N,I)
            if len(I)<3: continue
            if oran<1 and len(I)//3>60:
                I2=glt.simplify(P,I,max(24,int(len(I)//3*oran)),maxe=.012 if m=='paint' else (.05 if m in('mesh','lens','led','clear','glass') else .02)); I,P,N=glt.compact(I2,P,N)
            A.ek(m,P,N,I,False,'Interior' if m in ic and ad!='riva58' else 'Body')
    ek_isler(ad,A,c)
    A.alt=A.dolu=None; A.ex=[tuple(e) for e in c['ex']]; 
    A.ex=[(x,y,z-orta*0) for x,y,z in A.ex]; A.eye=c['eye']
    zr=(lo[2]*s-orta); zf=(hi[2]*s-orta)
    if c.get('kanat'):
        y,z,x=c['kanat']; hiper.kanat(A,0,y,z,x=x,c=.155,ucy=.09,ayak='yok',mat='carbon',uc='carbon'); 
        V=np.concatenate([q[0] for (gg,m),l in A.p.items() if gg=='Body' and m in('paint','black') for q in l]); k=(np.abs(np.abs(V[:,0])-.42)<.07)&(np.abs(V[:,2]-z)<.10); yb=V[k,1].max() if k.any() else .85
        A.kut('black',(.42,(y+yb)/2,z+.02),(.010,max((y-yb)/2,.02)+.01,.055),.006,grup='Wing2')
    R*=c.get('wsk',1.)
    hw=(T[0][1]*.5+T[1][1]*.5)*c.get('xs',1.)
    return A,dict(aks=aks,w=hw,teker=R,zf=zf,zr=zr,kay=None,yari=(hi[0]-lo[0])*s/2*c.get('xs',1.),yuk=(hi[1]*s if not c.get('ymax') else c['ymax']*s)-yer)
JANT=dict(heritage72=('Wheel',),norvex=('material','Lug_Nuts'),zevran=('WheelMetal',),grandtour=('Stainless_Steel',),regents=('CoastAlloy',),norvexe=('Rim1','Rim2'),atmaca=('Glossy_Black',),asteron9r=('930_rim',),fr1=('wire_000000000',),riva58=('surfaceShader9SG:chrome',))
def jant(ad,kl,hedef=3600):
    """modelin kendi jantı: lastik yarıçapı 1, dış yüz +x; malzemeler rim/dark. Düğüm adı RR_<jant/lastik oranı*1000>"""
    c,g,L=oku(ad); s=1.; lo=np.min([p[2].min(0) for p in L],0); hi=np.max([p[2].max(0) for p in L],0)
    if c.get('merkez'): (z,cy),_,R,xi,xo=c['merkez']
    else:
        tv=np.concatenate([p[2] for p in L if (p[1] in c.get('teker',()) or ('tekerler' in c and p[0][:3] in('BKL','BKR','FTL','FTR')))]); mx=(tv[:,0].min()+tv[:,0].max())/2; tv=tv-[mx,0,0]; xi,xo,cy,z,R=tekerbul(tv)[0]
        for p in L: p[2]=p[2]-[mx,0,0]
    w=xo-xi; PP=[];NN=[];II=[];DD=[];b=0
    for nm,k,P,N,U,I in L:
        if k not in JANT[ad]: continue
        t=P[I].mean(1); r=np.hypot(t[:,1]-cy,t[:,2]-z); ke=(r<R*dict(grandtour=.80).get(ad,.90))&(t[:,0]>xi+w*.05)&(t[:,0]<xo+w*.15)
        if 'tekerler' in c: ke&=r<R*.80
        if not ke.any(): continue
        i,P,N=glt.compact(I[ke].reshape(-1),P,N); PP.append(P);NN.append(N);II.append(i+b);DD.append(np.full(len(P),0));b+=len(P)
    P=np.concatenate(PP);N=np.concatenate(NN);I=np.concatenate(II); P=(P-[(xi+xo)/2,cy,z])/R; P,N,I=kaynak(P*.35,N,I); P=P/.35
    P[:,0]*=c.get('xs',1.); P[:,0]+=.365-np.percentile(P[:,0],99.8); I=I.reshape(-1,3); I=I[P[I][:,:,0].min(1)>-.37].reshape(-1)
    P[:,0]=np.maximum(P[:,0],-.36)
    if len(I)//3>hedef: I=glt.simplify(P,I,hedef,maxe=.03); I,P,N=glt.compact(I,P,N)
    rr=np.percentile(np.hypot(P[:,1],P[:,2]),99.5); A=Arac(); A.ek('rim',P,N,I,False,'Rim'); A.ex=[]; n=A.yaz(f'{kl}/{ad}.glb'); print(ad,'jant',n,'oran',round(rr,3),'x',P[:,0].min().round(2),P[:,0].max().round(2),'gen/R',round(w/R,2)); return rr
def uret(ad,kl):
    A,T=ithal(ad); L=T['aks']/2.71; A.tasi((0,.30-T['teker'],.025*L)); n=A.yaz(f'{kl}/{ad}.glb')
    print(json.dumps(dict(ad=ad,L=round(L,4),W=round((T['w']-.145)/.93,3),ws=round(T['teker']/.35,3),bl=round(T['zf']-T['zr'],2),yari=round(T['yari'],2),yuk=round(T['yuk'],2),ucgen=n,mb=round(os.path.getsize(f'{kl}/{ad}.glb')/1e6,2))))
if __name__=='__main__':
    if os.environ.get('YAZ'): [C[a].update(yaz=1) for a in C]
    for a in sys.argv[1].split(','): (jant if len(sys.argv)>3 else uret)(a,sys.argv[2])
