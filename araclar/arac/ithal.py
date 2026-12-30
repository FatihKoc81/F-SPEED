"""Ticari kullanıma izinli hazır modellerden oyun gövdesi (kaynak ve lisans: godot/assets/cars/CREDITS.md).
Teker, rozet, logo ve plaka yazısı çıkarılır; malzemeler oyunun malzemelerine bağlanır, sadeleştirilir, aks düzeni oyuna taşınır.
python3 ithal.py <ad> <klasör>   (modeller KOK altında; kaynak adresleri CREDITS'te)"""
import sys,json,os,glob
import numpy as np, glt, hiper, arka
from arac import Arac,don
KOK=os.environ.get('MODEL_KOK','/home/user/w/ara/m'); AT=None
def _sec(*k):
    """k: (ad, koşul) çiftleri, sondaki tek ad varsayılan"""
    def f(t):
        x,y,z=np.abs(t[:,0]),t[:,1],t[:,2]; o=np.full(len(t),k[-1],dtype=object)
        for ad,ks in k[-2::-1]: o[ks(x,y,z)]=ad
        return o
    return f
def yon(z,on,ar): return lambda c: np.where(c[:,2]>z,0,1),(on,ar)
SH=KOK+'/showroom/client/public/3d'
C=dict(
 heritage72=dict(yol=KOK+'/must67/models/mustang/scene.gltf',boy=4.70,teker=('SideWall','Tread'),at=('Wheel','BrakeCaliber','BrakeDisc','BrakeDiscInner','SideWall','Tread','GlassYellow','GlassBlue'),
  m={'Paint':'paint','Interior':'interior','Chrome':'chrome','BlackPolished':'black','Material.005':'housing','GlassHeadlight':'clear','Emissive01':'led','Rubber':'trim','Glass':'glass','Glass_TailLight':'tail','ChromeFlat':'satin','NumberPlate':'plate','Mesh':'mesh','Material.004':'black','Material':'chrome','TailLightInsideDark':'lens','TailLightInside':'lens','Mirror':'chrome','Material.001':'tail','EmissiveRed':'tail','Material.002':'lens'},
  butce=dict(paint=64000,interior=9000,chrome=12000),ex=[(.42,.24,-2.16),(-.42,.24,-2.16)],eye=(.36,1.10,-.12),kanat=(.98,-2.02,.72)),
 norvex=dict(yol=KOK+'/c7/public/models/corvette_c7/scene.gltf',boy=4.50,teker=('TireMaterial',),at=('TireMaterial','Brake_Caliper','Brake_Disc','material','Lug_Nuts','CorvetteWingEmblem','Blinker_Glass_Cover','License_Plate'),
  m={'Car_Paint':'paint','Car_Paint_2':'black','Glossy_Plastic':'black','Plastic':'trim','Reflectors':'chrome','Mesh':'mesh','Exhaust':'chrome','Chrome':'chrome','Interior':'interior','Tail_Lights_Red_Cover':'tail','Wipers':'trim','Exhaust_Housing':'black','Rubber':'trim','Windows':'glass','Side_Reflectors_Cover':'lens','WindowBorder':'black','Main_Headlight_Lens':'led','Headlight_Cover':'clear','Undercarriage':'under','Tail_Lights_White_Cover':'lens','Daylight_Cover':'drl','Spoiler_Light_Cover':'tail','Side_Mirrors':'chrome','Tail_Lights_Red_Cover_2':'tail','Shadow':'black','LicensePlate_Frame':'black'},
  sil=[(('chrome','black','satin'),.30,.66,.84,-2.6,-2.02)],
  butce=dict(paint=60000,black=10000,trim=7000,chrome=4000,interior=5000,mesh=2500,tail=2500,lens=1800,led=2500,drl=1500,glass=3000,clear=1200,under=3000),ex=[(.09,.33,-2.20),(-.09,.33,-2.20),(.21,.33,-2.20),(-.21,.33,-2.20)],eye=(.36,1.02,-.30),kanat=(1.20,-2.02,.84)),
 zevran=dict(yol=KOK+'/sinnik/public/3d-assets/1989_lamborghini_countach/scene.gltf',boy=4.35,teker=('Tires',),at=('WheelMetal','Tires','Logo'),ymax=140,
  m={'BodyMetal':'paint','Black':'black','Interior':'accent','Seating':'seat','Undermetal':'under','Lights':(0,'led','tail'),'SteeringWheel':'interior','Handles':'trim','Windows':'glass','SignalLights':(0,'amber','tail'),'HeadlightMetal':'chrome','Metal':'satin','HoodInterior':'black','HeadlightGlass':'clear','Mirrors':'chrome','DashControls':'interior'},
  butce={},ex=[(.42,.26,-2.24),(-.42,.26,-2.24),(.32,.26,-2.24),(-.32,.26,-2.24)],eye=(.36,.92,.05),kanat=None),
 fr1=dict(yol=glob.glob(KOK+'/ferzor/public/models/lamb*')[0]+'/scene.gltf' if glob.glob(KOK+'/ferzor/public/models/lamb*') else '',don=-90,boy=4.55,tekerler=True,at=('glass_wheel','logo','logo.001','material','tore'),
  m={'wire_000000000':'paint','Strips':'drl','glass':'glass','metal':'black','back':(0,'drl','tail'),'redlight':'tail','Material.011':'drl'},
  ada=[(-.06,.06,.25,.38,2.1,2.35),(-.15,.15,.64,.69,-2.3,-2.15)],
  butce=dict(paint=80000),ex=[],eye=(.33,.92,.30),kanat=(1.12,-2.15,.86)),
 grandtour=dict(yol=SH+'/rollsroyce_ghost/scene.gltf',boy=5.45,teker=('caw_tyre',),at=('caw_tyre','logo','weel_r','car_brakee','srew_brake','brake_small','interior_clock','interior_car_steaing_suporter','under_car_wwe'),
  m={'Car_Paint':'paint','Stainless_Steel':'chrome','seat':'seat','car_side_window_black':'black','interior_back_window_black':'black','car_bottom':'under','light':(0,'led','tail'),'phong82':'black','car_front_small_wind_grill':'mesh','car_glass':'glass','car_body333':'chrome','interior_glass_rim':'black','outterior_metal':'chrome','front_small_blacks':'black','grill':'mesh','mirror_12':'chrome','under_the_car_2_box':'under','interior_cover_grill':'mesh','interior_box_white':'seat','interior_car_side_wall':'seat','interior_white_dash_board':'seat'},diger='interior',
  sil=[(('chrome','satin','plate','black'),.14,.93,1.4,2.15,2.75)],
  butce=dict(paint=64000,chrome=16000,seat=6000,interior=6000,black=5000,led=2500,tail=1500,under=1500,mesh=2500,glass=2000),ex=[(.62,.27,-2.62),(-.62,.27,-2.62)],eye=(.40,1.20,.18),kanat=(1.10,-2.42,.80)),
 regents=dict(yol=KOK+'/aster2/game/assets/vendor/mikepan/bmw_1m.glb',don=180,boy=4.38,teker=('CoastRubber',),at=('CoastRubber','CoastAlloy','CoastBrake','BMWWhite.001','BMWBlue.001'),
  m={'CoastPaint':'paint','CoastChrome':'chrome','CoastTrim':'trim','CoastHeadlamp':'led','CoastGlass':'glass','CoastLens':'clear','CoastTaillamp':'tail','CoastPlate':'plate'},
  sil=[(('chrome','trim'),.075,.74,1.02,1.75,2.2),(('chrome','trim'),.085,.86,1.06,-2.4,-1.7)],
  butce=dict(chrome=9000,trim=9000),ex=[(.46,.29,-2.12),(-.46,.29,-2.12),(.56,.29,-2.12),(-.56,.29,-2.12)],eye=(.36,1.10,-.05),kanat=(1.20,-1.98,.78)),
 norvexe=dict(yol='/mnt/project-files/f-speed/devam/model-adaylari/khronos-carconcept/car.glb',boy=4.62,jteker=1,xs=.86,teker=('Tireside','Tiretread'),at=('Rim1','Rim2','Brake','Disc','Tireside','Tiretread','License'),
  m={'Paint 1 Carmine':'paint','Paint 2 Carmine':'carbon','M2':'black','Glass':'glass','Interior 1':'interior','Interior 3 Carmine':'accent','Panel Sides':'interior','Hardware':'housing','Mechanical':'under','Interior 2':'seat','Floormat':'interior','Mirror':'chrome','Headlight':'led','Brakelight':'tail','Dashboard':'screen','Signallight':'amber'},
  butce=dict(paint=60000,carbon=20000,black=12000,interior=5000,glass=3000),ex=[(.30,.30,-2.10),(-.30,.30,-2.10)],eye=(.36,.98,.10),kanat=(1.22,-2.02,.86)),
 atmaca=dict(normal=38,yol=KOK+'/rrbk/autoaid/autoaid/static/models/suv/scene.gltf',boy=4.88,teker=('Tire_No_Sidewall',),at=('Tire_No_Sidewall','Brake_Hub','Brake_Disc','Material.009','Material.015','Brake_Light_Cover','Material.016'),
  m={'Glossy_Black':'black','None':'interior','Car_Paint':'paint','Chrome':'chrome','hamna':'tail','Material.008':'housing','Material.007':'led','Diff_Plastic':'trim','Blurry_Chrome':'satin','TailLights':'tail','Mat.4':'tail','Material.010':'lens','Plastic':'trim','Windows':'glass','X_Blurry_Chrome':'satin','Material.005':'black','Light_Clear_Glass':'clear','Blocker':'black','Rubber_-_Black':'trim','Darker_Clear_Glass':'lens','Material.004':'chrome','Front_Bumper_DRLs':'drl','Front_LED':'led','TailLight_LEDs':'tail','Mat.001':'satin','Red_Taillights_Bump_Glass':'tail','Front_Sig_Ligh':'amber','Mirror':'chrome'},
  ada=[(-.65,-.30,.9,1.2,-2.6,-2.),(.30,.65,.9,1.2,-2.6,-2.),(-.4,.4,.85,1.15,2.0,2.7)],
  butce=dict(paint=60000,black=24000,chrome=5000,interior=4000,trim=7000,tail=2500,led=1500,housing=1200,satin=1500,glass=2000),ex=[(.55,.30,-2.36),(-.55,.30,-2.36)],eye=(.40,1.42,.12),kanat=None),
 asteron9r=dict(jteker=1,yol=KOK+'/p930b/911Turbo/scene.gltf',boy=4.36,teker=('930_tire',),at=('930_tire','930_rim','coat','930_wunderbaum','930_stickers','930_lights_refraction','material_0'),ymaxm=1.42,
  m={'930_plastics':'trim','paint':'paint','930_chromes':'black','930_lights':(0,'clear','tail'),'black':'black','glass':'glass','plate':'plate'},
  sil=[(('black','trim'),.16,.66,.90,-2.2,-1.75),(('black','trim'),.95,1.13,2.,.35,1.4)],fard=True,
  ada=[(-.2,.2,.6,.95,-2.2,-1.7),(-.08,.08,.5,.95,1.5,2.2),(-.85,-.6,.8,2.2,.6,1.0),(.6,.85,.8,2.2,.6,1.0)],
  butce=dict(paint=64000,trim=18000,black=9000,glass=2500),ex=[(.44,.27,-2.02),(-.44,.27,-2.02)],eye=(.36,1.06,-.02),kanat=None),
)
def _m65(q,t):
    r,g,b=q.T; o=np.full(len(q),'trim',dtype=object); o[(b>.16)&(b>r*2.2)&(b>g*1.5)]='paint'; o[(r>.42)&(r>b*1.25)]='krem'; o[(np.abs(r-b)<.10)&(r>.30)]='chrome'; o[(r<.05)&(g<.06)&(b<.08)]='trim'; o[(np.abs(r-.13)<.05)&(np.abs(b-.21)<.05)&(g>.12)]='tonneau'
    r_=np.minimum(np.hypot(t[:,2]-29.6,t[:,1]-5.42),np.hypot(t[:,2]+21.32,t[:,1]-5.4)); o[(o!='krem')&(r_>5.6)&(r_<8.2)&(t[:,1]>5.)&(np.abs(t[:,0])>14.6)]='paint'; return o
def _m65l(q,t):
    r,g,b=q.T; o=np.full(len(q),'chrome',dtype=object); o[(r>.4)&(g<.25)]='tail'; o[(r>.6)&(g>.25)&(b<.25)]='amber'; o[(np.abs(t[:,0])<5.5)&(t[:,1]<9)]='plate'; return o
C['riva58']=dict(yol=KOK+'/must65/data/art/traffic/mustang65-05f2a294/scene.gltf',boy=4.61,merkez=((29.6,5.42),(-21.32,5.40),5.45,12.6,16.4),at=(),doku={'surfaceShader9SG':_m65,'surfaceShader10SG':_m65l},
  m={**{'surfaceShader9SG:'+k:k for k in ('trim','paint','krem','chrome','tonneau')},**{'surfaceShader10SG:'+k:k for k in ('chrome','tail','amber','plate')},'surfaceShader11SG':'glass','surfaceShader12SG':'led'},
  butce=dict(paint=60000,krem=16000,chrome=14000,trim=9000),ada=[(-.45,.45,.655,.98,1.6,2.4),(-.25,.25,.5,.8,2.0,2.5)],ex=[(.46,.24,-2.14),(-.46,.24,-2.14)],eye=(.36,1.08,-.18),kanat=None)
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
C['kaya']=dict(yol=KOK+'/defender/static/models/LandRover/scene.gltf',boy=4.42,wsk=1.10,teker=('rubber___tires.001',),tz=(-375,0,40),at=('brakeCalipers','chrome.001','Material','Material.004','defender_projection'),xmax=130.,onarka=(('tireProtector','rubber___tires.001','rim.001'),-375),
  m={'body_color_supra.001':'paint','plasticMatte':'trim','chrome_StopLight':'chrome','glass':'glass','metal_1.001':'under','Material.003':'under','Material.001':'black','blockers':'black','bumpers':'black','stoplightCover':'tail','rubber_trim':'trim','rubber___tires.001':'tyre','rim.001':'satin','tireProtector':'trim','defender_projection':'led'},
  butce=dict(paint=20000,trim=9000,chrome=4000,glass=3000),ex=[(.80,.32,-.60),(-.80,.32,-.60)],eye=(.40,1.55,-.10),kanat=None)
C['trailforge']=dict(ada=[(-1.2,-.80,.95,1.35,.2,1.3),(.80,1.2,.95,1.35,.2,1.3),(-.9,.9,.98,1.4,-2.8,-2.2),(-.46,.46,.80,1.2,1.9,2.8)],yol=KOK+'/landc/resources/Models/toyota/scene.gltf',boy=4.95,zyukari=True,teker=('tire',),tz=(-175,205,55),at=('material','Material__1','Material__2','Material__3','Material__4','orange','yellow'),
  m={'carpaint':'paint','black':'trim','chrome':'chrome','orangeglass':'amber','clearglass':'clear','interior':'interior','windowglass':'glass','redglass':'tail','mirror':'chrome','tire':'trim'},
  butce=dict(paint=60000,trim=20000,chrome=18000,interior=5000,amber=1200,clear=1500,glass=2000,tail=800),ex=[(-.55,.40,-2.42)],eye=(.40,1.55,.10),kanat=None)
def _bukum(P,k,d):
    """dikey/boyuna büküm: k: (y kaynak, y hedef) kırık çizgisi; d: arka çizgi (yükseklik oranı, z kaynak, z hedef), bel, tavan, z0, kuyruk (kaynak, hedef)"""
    Q=P.copy(); y,z=P[:,1],P[:,2]; h=np.clip((y-d['bel'])/(d['tav']-d['bel']),0,1); a=np.array(d['arka']); zw=np.interp(h,a[:,0],a[:,1]); zn=np.interp(h,a[:,0],a[:,2]); z0=d['z0']; zs,zt=d['kuyruk']
    ust=np.where(z>zw,z0+(z-z0)*(zn-z0)/(zw-z0),zn+(z-zw)*(zt-zn)/(zs-zw)); alt=z0+(z-z0)*(zt-z0)/(zs-z0); g=np.clip((y-d['bel']+.18)/.18,0,1); g=g*g*(3-2*g); Q[:,2]=np.where(z<z0,alt+(ust-alt)*g,z); Q[:,1]=np.interp(y,k[0],k[1]); return Q
C['kale']=dict(yol=KOK+'/suvfut/public/models/cars/SUV/scene.gltf',boy=4.80,teker=('tire',),at=('tire','metal_rough_dark','metal_rough','metal_rough_plus','metal_brush_cirular','plate','intD'),
  m={'plastic_rough_black':'trim','leather_grey':'interior','carpaint_metalic_green':'paint','plastic_shiny_black':'black','chrome':'chrome','chromerough':'satin','glass_clear':_sec(('clear',lambda x,y,z:(z>1.45)&(y<1.02)),'glass'),'glass_red':'tail','plastic_rough_black_plus':'trim','metal_black':'black','glass_red_bumpB':'tail','glass_bumpG':'led','material':'interior','seats':'seat','glass_bumpA':'amber','material_22':'housing','glass_bumpL':'led','red_illum':'tail','chromeBumpA':'chrome','red_illumB':'tail','reflectBumpG':'tail'},
  butce=dict(paint=60000,trim=16000,black=14000,interior=6000,chrome=5000,satin=3000,glass=3000,tail=3000),ex=[],eye=(.40,1.44,.10),kanat=None,wsk=1.06,kalk=.05)
# 8.9: PAŞA ve BOZKIR'ın kendi gövdeleri, KALE'nin bükülmemiş hali
C['pasa']=dict(yol=KOK+'/tahoe/data/art/traffic/tahoe-39b86984/scene.gltf',boy=5.45,don=-3.555,mxk=-4.116,dar=1,merkez=((30.12,3.087),(8.145,3.087),2.745,4.28,5.89),teker=('tyre',),at=('tyre','sticker','Material__6873','Material__9457','wire_000000000'),
  m={'default':'paint','blackplast':'black','Chrome':'chrome','inter01':'trim','Material__7388':'interior','Material__7390':'seat','stuf':'interior','blackplast1':'trim','frlight':'clear','Material__7582':'interior','Material__9570':'plate','tree':'tail','Material__7548':'interior','Material__9571':'housing','Material__12163':'chrome','Material__7389':'interior'},
  butce={},ex=[(.70,.34,-2.55)],eye=(.42,1.50,.30),kanat=None,yaz=0)
C['bozkir']=dict(normal=38,yol=KOK+'/unn/waforspeed/models/jeep-compass/jeep-compass.json',boy=4.78,dar=1,wsk=1.13,kalk=.075,merkez=((1.4505,-.332),(-1.503,-.332),.394,.702,.966),teker=('00_-_TYRE',),at=('00_-_TYRE','00_-_RIMS_GOLD','plate','plate_frame','00_-_WHITE_GLOSSY'),
  m={'00_-_PLASTIC_BLACK':'trim','00_-_CHROME':'chrome','00_-_BODY':'paint','00_-_DARK_SILVER_GLOSSY':'satin','00_-_RED_GLASS':'tail','00_-_CLEAR_GLASS':_sec(('clear',lambda x,y,z:(z>1.5)&(y<1.2)),('lens',lambda x,y,z:(z<-1.75)&(y<1.24)&(x>.38)),'glass'),'00_-_RED_GLOSSY':'tail','00_-_PLATE_HOLDER':'black','00_-_BLACK_GLOSSY':'black','00_-_RIMS':'satin'},
  butce={},ex=[(.48,.34,-2.28)],eye=(.40,1.45,.10),kanat=None)
def donustur(P,N,a):
    t=np.radians(a); R=np.array([[np.cos(t),0,np.sin(t)],[0,1,0],[-np.sin(t),0,np.cos(t)]]); return P@R.T,N@R.T
def tekerbul(V):
    """teker köşelerinden merkez/yarıçap: [(xi,xo,cy,cz,R)] sağ-sol ortalaması, ön ve arka"""
    out=[]; zm=(V[:,2].min()+V[:,2].max())/2
    for s in (1,-1):
        q=V[(V[:,2]-zm)*s>0]; cz=(q[:,2].min()+q[:,2].max())/2; R=(q[:,2].max()-q[:,2].min())/2; cy=q[:,1].min()+R; x=np.abs(q[:,0]); out.append((x.min(),x.max(),cy,cz,R))
    return out
HAM=None
def oku(ad):
    global HAM; HAM=None
    c=C[ad]; g=(__import__('mopt').load if c['yol'].endswith('.json') else glt.G)(c['yol']); mats=g.j['materials']; L=[]
    for nm,mi,P,N,U,I,_,_ in g.parts():
        k=str(mats[mi].get('name') or 'M%d'%mi)
        if k.startswith('material') and k!='material' and ad=='norvex': k='material'
        if c.get('zyukari'): P=np.stack([P[:,0],P[:,2],-P[:,1]],1); N=np.stack([N[:,0],N[:,2],-N[:,1]],1)
        P,N=donustur(P,N,c.get('don',0)); I=np.asarray(I).reshape(-1,3)
        if k in c.get('doku',{}):   # tek dokulu model: üçgenin doku rengine göre parça adı
            im=np.asarray(g.tex(mats[mi]['pbrMetallicRoughness']['baseColorTexture']).convert('RGB')).astype(float)/255; h_,w_=im.shape[:2]; u=U[I].mean(1); q=im[(np.mod(u[:,1],1)*(h_-1)).astype(int),(np.mod(u[:,0],1)*(w_-1)).astype(int)]
            ks=c['doku'][k](q,P[I].mean(1))
            for kk in np.unique(ks): L.append([nm,k+':'+kk,P,N,U,I[ks==kk]])
            continue
        if c.get('onarka') and k in c['teker']: HAM=P if HAM is None else np.concatenate([HAM,P])
        if c.get('onarka') and k in c['onarka'][0]: I=I[P[I][:,:,2].max(1)<c['onarka'][1]]
        if c.get('xmax'): I=I[P[I][:,:,0].max(1)<c['xmax']]
        L.append([nm,k,P,N,U,I])
    return c,g,L
def yuz(A,x,y,yon=1,mats=None):
    """(x,y) noktalarında en öndeki (yon=1) ya da en arkadaki (-1) yüzeyin z değeri"""
    x=np.atleast_1d(np.asarray(x,float)); y=np.atleast_1d(np.asarray(y,float)); z=np.full(len(x),-9.)
    for (g,m),l in A.p.items():
        if g!='Body' or m in('clear','plate') or (mats and m not in mats): continue
        for P,N,I in l:
            t=P[np.asarray(I).reshape(-1,3)]; t=t[(t[:,:,2]*yon).max(1)>1.2]; 
            if not len(t): continue
            a,b,c=t[:,0],t[:,1],t[:,2]; d=(b[:,1]-c[:,1])*(a[:,0]-c[:,0])+(c[:,0]-b[:,0])*(a[:,1]-c[:,1]); d=np.where(np.abs(d)<1e-10,1e-10,d)
            for i in range(len(x)):
                u=((b[:,1]-c[:,1])*(x[i]-c[:,0])+(c[:,0]-b[:,0])*(y[i]-c[:,1]))/d; v=((c[:,1]-a[:,1])*(x[i]-c[:,0])+(a[:,0]-c[:,0])*(y[i]-c[:,1]))/d; o=(u>=0)&(v>=0)&(u+v<=1)
                if o.any(): z[i]=max(z[i],((u*a[:,2]+v*b[:,2]+(1-u-v)*c[:,2])[o]*yon).max())
    return z*yon
class Kabuk:
    """ön/arka yüze uydurulmuş düzgün eğri yüzey: üstüne ızgara, ışık şeridi ve LED yerleştirmek için"""
    def __init__(s,A,x1,y0,y1,yon=1,pay=.006):
        X,Y=np.meshgrid(np.linspace(0,x1,9),np.linspace(y0,y1,6)); X=X.ravel();Y=Y.ravel(); Z=yuz(A,X,Y,yon)*yon; o=Z>1; X,Y,Z=X[o],Y[o],Z[o]; s.F=lambda x,y: np.stack([np.ones_like(x),x**2,x**4,y,y*y,x*x*y],-1); w=np.ones(len(X))
        for _ in range(12): k=np.linalg.lstsq(s.F(X,Y)*w[:,None],Z*w,rcond=None)[0]; r=Z-s.F(X,Y)@k; w=np.where(r>0,1.,.35)
        s.k=k; s.k[0]+=max(np.percentile(r,96),0)+pay; s.yon=yon; s.A=A
    def z(s,x,y): return s.F(np.asarray(x,float),np.asarray(y,float))@s.k*s.yon
    def yama(s,mat,x0,x1,y0,y1,d=0.,nx=14,ny=6,ayna=True,kal=.02):
        X,Y=np.meshgrid(np.linspace(x0,x1,nx),np.linspace(y0,y1,ny)); P=np.stack([X,Y,s.z(X,Y)+s.yon*d],-1).reshape(-1,3); h=1e-3; gx=(s.z(X+h,Y)-s.z(X-h,Y))/2/h; gy=(s.z(X,Y+h)-s.z(X,Y-h))/2/h; N=np.stack([-gx,-gy,np.ones_like(X)],-1).reshape(-1,3)*s.yon; N/=np.linalg.norm(N,axis=1,keepdims=True)
        i=(np.arange(ny-1)[:,None]*nx+np.arange(nx-1)).ravel(); I=np.concatenate([np.c_[i,i+1,i+nx],np.c_[i+1,i+nx+1,i+nx]]); I=I if s.yon>0 else I[:,::-1]
        # kenar etekleri: levhaya kalınlık verir
        k=np.concatenate([np.arange(nx),np.arange(1,ny)*nx+nx-1,(ny-1)*nx+np.arange(nx-2,-1,-1),np.arange(ny-2,0,-1)*nx]); b=len(P); Q=P[k]-[0,0,s.yon*kal]; n=len(k); c=P.mean(0); M=P[k]-c; M[:,2]=0; M/=np.linalg.norm(M,axis=1,keepdims=True)+1e-9; P2=np.concatenate([P,P[k],Q]); N2=np.concatenate([N,M,M]); j=np.arange(n); jn=(j+1)%n; E=np.concatenate([np.c_[b+j,b+n+j,b+jn],np.c_[b+jn,b+n+j,b+n+jn]]); E=E if s.yon>0 else E[:,::-1]
        s.A.ek(mat,P2,N2,np.concatenate([I,E]).reshape(-1),ayna)
    def cizgi(s,mat,pts,en=.008,d=.004,ayna=True):
        for (xa,ya),(xb,yb) in zip(pts[:-1],pts[1:]):
            n=max(1,int(np.hypot(xb-xa,yb-ya)/.06)); t=np.linspace(0,1,n+1)
            for u,v in zip(t[:-1],t[1:]):
                p,q=[np.array([xa+(xb-xa)*w,ya+(yb-ya)*w,s.z(xa+(xb-xa)*w,ya+(yb-ya)*w)+s.yon*d]) for w in (u,v)]; e=q-p; l=np.linalg.norm(e); e/=l; o=np.array([0,0,float(s.yon)]); y=np.cross(o,e); y/=np.linalg.norm(y); o=np.cross(e,y); s.A.kut(mat,tuple((p+q)/2),(l/2+.002,en,.004),.0015,M=np.stack([e,y,o],1),ayna=ayna)
def lamba(A,x,y,z,r,yon=1):
    A.sil('black',(x,y,z-yon*.03),(x,y,z+yon*.012),r*1.10,r*1.06,n=30); A.sil('chrome',(x,y,z+yon*.006),(x,y,z+yon*.014),r*.98,r*.90,n=30); A.sil('housing',(x,y,z+yon*.010),(x,y,z+yon*.018),r*.84,r*.80,n=28); A.sil('drl',(x,y,z+yon*.012),(x,y,z+yon*.021),r*.74,r*.72,n=28); A.sil('housing',(x,y,z+yon*.014),(x,y,z+yon*.024),r*.60,r*.58,n=26); A.sil('led',(x,y,z+yon*.02),(x,y,z+yon*.028),r*.36,r*.34,n=20)
def tavan(A,x,z): return max(P[(np.abs(P[:,0]-x)<.08)&(np.abs(P[:,2]-z)<.10),1].max(initial=0) for (g,m),l in A.p.items() if g=='Body' for P,_,_ in l)
def sepet(A,z0,z1,x,isik=True,n=6):
    """tavan taşıyıcı: yan borular, çıtalar, önde ışık barı"""
    y=max(tavan(A,x*.8,z) for z in np.linspace(z0+.1,z1-.1,6))+.045
    for a,b in (((x,y,z0),(x,y,z1)),((x,y+.075,z0+.05),(x,y+.075,z1-.12))): A.sil('black',a,b,.016,n=8)
    for z in np.linspace(z0,z1,6): A.kut('black',(0,y,z),(x,.010,.022),.004,ayna=False)
    for z in np.linspace(z0+.05,z1-.12,4): A.sil('black',(x,y-.055,z),(x,y+.075,z),.012,n=6)
    A.sil('black',(-x,y+.075,z0+.05),(x,y+.075,z0+.05),.016,n=8,ayna=False)
    if isik:
        A.kut('black',(0,y+.045,z1+.02),(x*.86,.045,.035),.012,ayna=False)
        for i in range(n): q=((i-(n-1)/2)*2*x*.84/n,y+.045,z1+.054); A.kut('chrome',q,(x*.84/n*.90,.034,.004),.003,ayna=False); A.kut('led',(q[0],q[1],q[2]+.004),(x*.84/n*.78,.024,.003),.003,ayna=False)
def ek_isler(ad,A,c,T_=None):
    """plaka (uydurma yazı), far içi ve benzeri küçük ekler"""
    import ek89
    if ad in ek89.EK: return ek89.EK[ad](A,c,T_)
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
    if ad in('norvex','zevran','fr1','atmaca','kale','trailforge'): arka.plaka(A,dict(norvex=.52,zevran=.55,fr1=.33,atmaca=.86,pasa=.98,kale=.98,trailforge=.76)[ad],PLAKA[ad])
    if ad=='pasa': # dikey ışık imzası ve dev krom ızgara
        K=Kabuk(A,.60,.66,1.06); K.yama('chrome',0,.545,.62,1.085,0.); K.yama('black',0,.515,.645,1.060,.006)
        for y in np.linspace(.675,1.03,8): K.cizgi('chrome',[(0,y),(.505,y)],.0075,.012)
        K.cizgi('chrome',[(0,.645),(0,1.06)],.016,.016,ayna=False)
        for y in np.linspace(.46,.90,8): z=yuz(A,[.80],[y],1,('paint','trim','black'))[0]; A.kut('drl',(.80,y,z+.006),(.013,.026,.008),.004)
        R=Kabuk(A,.66,1.06,1.30,-1); R.yama('black',0,.60,1.07,1.285,.0); arka.plaka(A,1.175,PLAKA[ad]); R.cizgi('tail',[(0,1.315),(.80,1.315)],.010,.012)
    if ad=='bozkir': # boydan boya ışıklı ızgara, kemerler, yedek teker
        r_=T_['teker']*1.16; K=Kabuk(A,.86,.92,1.22,1,.018); K.yama('black',0,.90,.93,1.20,.0,nx=20)
        for i in range(3): K.yama('drl',.035+i*.200,.035+i*.200+.170,1.02,1.10,.006,nx=4,ny=2,kal=.004); K.yama('black',.050+i*.200,.035+i*.200+.155,1.035,1.085,.009,nx=4,ny=2,kal=.004)
        K.yama('led',.66,.84,1.00,1.12,.006,nx=4,ny=3,kal=.004); K.cizgi('drl',[(0,1.175),(.88,1.175)],.008,.006)
        for z in (T_['zf_'],T_['zr_']): kemer(A,z,r_,r_*1.10,r_*1.29,.86,1.15)
        z=yuz(A,[0.],[.62])[0]; A.kut('trim',(0,.64,z-.07),(.80,.115,.12),.05,ayna=False); A.kut('trim',(.84,.655,z-.17),(.17,.11,.12),.05,M=don('y',.60)); A.kut('satin',(0,.50,z-.10),(.55,.012,.15),.008,M=don('x',.4),ayna=False)
        for x in (.44,): A.kut('chrome',(x,.66,z+.06),(.028,.045,.025),.012); A.kut('led',(.66,.66,z+.045),(.10,.030,.006),.006)
        zz=yuz(A,[0.,.3],[1.25,1.25],-1).min(); arka.yedek(A,1.14,zz-.20,.385); arka.plaka(A,.80,PLAKA[ad]); sepet(A,-1.75,.30,.66,isik=True,n=7)
    if ad=='kale': # siyah ön levha, nokta LED blokları, boydan boya şerit
        K=Kabuk(A,.80,.80,1.20); K.yama('black',0,.80,.86,1.17,.0,nx=20)
        for i in range(5):
            for j in range(4): K.yama('led',.52+i*.052,.52+i*.052+.034,.905+j*.060,.905+j*.060+.038,.006,nx=2,ny=2,kal=.004)
        for y in np.linspace(.92,1.10,5): K.cizgi('satin',[(0,y),(.46,y)],.0045,.004)
        K.cizgi('drl',[(0,1.150),(.77,1.150)],.0060,.005)
        R=Kabuk(A,.55,1.12,1.24,-1); R.cizgi('black',[(0,1.20),(.62,1.20)],.030,.002); R.cizgi('tail',[(0,1.20),(.64,1.20)],.011,.010)
    if ad=='trailforge':
        sepet(A,-1.95,.35,.66,n=6)
    if ad in('atmaca','bozkir','pasa'): # stop lambasının içinde ışıklı çerçeve
        V=np.concatenate([P for P,_,_ in A.p[('Body','lens')]]); q=V[(V[:,0]>.4)&(V[:,2]<-1.5)&(V[:,1]>.8)]; x0,x1,y0,y1=q[:,0].min()+.02,np.percentile(q[:,0],80),q[:,1].min()+.030,q[:,1].max()-.030
        for ya,yb,xa,xb in ((y1,y1,x0,x1),(y0,y0,x0,x1),(y0,y1,x0,x0),((y0+y1)/2,(y0+y1)/2,x0+.05,x1)):
            n=6; T=np.linspace(0,1,n+1); X=xa+(xb-xa)*T; Y=ya+(yb-ya)*T; Z=yuz(A,X,Y,-1); Z=np.where(np.abs(Z)>5,np.nan,Z)
            if np.isnan(Z).all(): continue
            Z=np.where(np.isnan(Z),np.nanmedian(Z),Z)
            for k in range(n):
                a_,b_=np.array([X[k],Y[k],Z[k]-.004]),np.array([X[k+1],Y[k+1],Z[k+1]-.004]); e=b_-a_; l=np.linalg.norm(e); e/=l
                if l>.12: continue
                o=np.array([0,0,-1.]); y=np.cross(o,e); y/=np.linalg.norm(y); o=np.cross(e,y); A.kut('tail',tuple((a_+b_)/2),(l/2+.002,.0085,.004),.0015,M=np.stack([e,y,o],1))
    if ad in('grandtour','hunkar'): arka.plaka(A,dict(grandtour=.735,hunkar=.86)[ad],PLAKA[ad])
    if ad=='kale': # sökülen amblemin çukuru düzlenir
        L=A.p[('Body','paint')]; V=np.concatenate([P for P,_,_ in L]); f=lambda P: np.c_[np.ones(len(P)),P[:,0]**2,P[:,1],P[:,1]**2]
        o=(np.abs(V[:,0])<.34)&(V[:,1]>1.10)&(V[:,1]<1.36)&(V[:,2]<-2.2); ic=lambda P: (np.abs(P[:,0])<.16)&(P[:,1]>1.165)&(P[:,1]<1.30)&(P[:,2]<-2.2)
        q=V[o&~ic(V)]; k=np.linalg.lstsq(f(q),q[:,2],rcond=None)[0]; print('kale düz',len(q),ic(V).sum(),np.abs(f(q)@k-q[:,2]).max().round(3))
        for n_,(P,N,I) in enumerate(L):
            m=ic(P)
            if m.any(): P=P.copy();N=N.copy(); P[m,2]=f(P[m])@k; g=np.c_[2*k[1]*P[m,0],k[2]+2*k[3]*P[m,1],-np.ones(m.sum())]; N[m]=g/np.linalg.norm(g,axis=1,keepdims=True); L[n_]=(P,N,I)
    if ad=='fr1': # arka: içi karartan panel, dudağın altında boydan boya ışık, iki yanda kırık lamba, dörtlü egzoz
        A.kut('black',(0,.50,-1.60),(.86,.23,.02),.01,ayna=False); A.kut('black',(0,.50,-1.80),(.36,.16,.02),.01,ayna=False)
        X=[0,.2,.4,.6,.75]; zz=[-2.215,-2.200,-2.100,-1.945,-1.780]; f=lambda x: np.interp(x,X,zz); xs=np.linspace(0,.80,13)
        for a,b in zip(xs[:-1],xs[1:]):
            M=don('y',np.arctan2(-(f(b)-f(a)),b-a)); A.kut('black',((a+b)/2,.655,(f(a)+f(b))/2+.012),((b-a)/2+.004,.022,.020),.003,M=M); A.kut('tail',((a+b)/2,.655,(f(a)+f(b))/2-.010),((b-a)/2+.003,.0105,.005),.002,M=M)
        for (x0,y0),(x1,y1) in (((.62,.650),(.86,.560)),((.86,.560),(.70,.470))):
            p,q=np.array([x0,y0,f(min(x0,.75))-(.0 if x0<.8 else -.02)]),np.array([x1,y1,f(.75)+(.02 if x1>.8 else -.06)]); e=q-p; l=np.linalg.norm(e); e/=l; o=np.array([0,0,-1.]); y=np.cross(o,e); y/=np.linalg.norm(y); o=np.cross(e,y); M=np.stack([e,y,o],1)
            A.kut('black',tuple((p+q)/2),(l/2+.012,.026,.016),.004,M=M); A.kut('tail',tuple((p+q)/2+o*.016),(l/2+.004,.012,.005),.002,M=M)
        for x in (.075,.215): A.sil('chrome',(x,.455,-1.80),(x,.455,-2.00),.058,n=24); A.sil('black',(x,.455,-1.98),(x,.455,-2.004),.047,n=22)
PLAKA=dict(bozkir='34 FS 562',norvexe='34 FS 701',norvex='34 FS 077',zevran='34 FS 185',fr1='34 FS 063',atmaca='34 FS 516',heritage72='34 FS 672',riva58='34 FS 658',regents='34 FS 136',asteron9r='34 FS 675',grandtour='34 FS 214',kaya='34 FS 800',trailforge='34 FS 244',pasa='34 FS 861',kale='34 FS 864',hunkar='34 FS 860')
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
def puruzsuz(P,I,aci=38,tut=1.5e-4):
    """köşe normallerini yüzeyden yeniden hesaplar (alan ve köşe açısı ağırlıklı, kırılma açısından keskin kenar): kaynakta bozuk normal boyada göçük gibi görünüyordu"""
    T=np.asarray(I).reshape(-1,3); q=np.round(P/tut).astype(np.int64); _,g=np.unique(q,axis=0,return_inverse=True); g=g.reshape(-1); a,b,c=P[T[:,0]],P[T[:,1]],P[T[:,2]]; f=np.cross(b-a,c-a); al=np.linalg.norm(f,axis=1); ok=al>1e-12; T=T[ok]; f=f[ok]/al[ok,None]; al=al[ok]
    e=[P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,1]],P[T[:,0]]-P[T[:,2]]]; e=[x/(np.linalg.norm(x,axis=1,keepdims=True)+1e-12) for x in e]; an=[np.arccos(np.clip(-(e[k]*e[k-1]).sum(1),-1,1)) for k in range(3)]
    kos=np.concatenate([g[T[:,k]] for k in range(3)]); yuz=np.tile(np.arange(len(T)),3); w=np.concatenate(an)*np.tile(np.sqrt(al),3); sr=np.argsort(kos,kind='stable'); ks=kos[sr]; bas=np.flatnonzero(np.r_[True,ks[1:]!=ks[:-1]]); say=np.diff(np.r_[bas,len(ks)]); gr=np.repeat(np.arange(len(bas)),say); ilk=bas[gr]; adet=say[gr]
    n=len(sr); yi=np.repeat(np.arange(n),adet); ic=np.arange(len(yi))-np.repeat(np.cumsum(np.r_[0,adet[:-1]]),adet); yj=ilk[yi]+ic; fi=f[yuz[sr[yi]]]; fj=f[yuz[sr[yj]]]; k=(fi*fj).sum(1)>np.cos(np.radians(aci)); M=np.zeros((n,3)); 
    for d in range(3): M[:,d]=np.bincount(yi[k],(fj[k,d]*w[sr[yj[k]]]),minlength=n)
    M/=np.linalg.norm(M,axis=1,keepdims=True)+1e-12; Nk=np.empty((n,3)); Nk[sr]=M; Pk=np.concatenate([P[T[:,k]] for k in range(3)]); L=len(T); Ik=np.stack([np.arange(L),np.arange(L)+L,np.arange(L)+2*L],1)
    r=np.concatenate([np.round(Pk/tut),np.round(Nk*200)],1).astype(np.int64); _,h,inv=np.unique(r,axis=0,return_index=True,return_inverse=True); return Pk[h],Nk[h],inv.reshape(-1)[Ik].reshape(-1)
def ithal(ad):
    c,g,L=oku(ad); V=np.concatenate([p[2] for p in L if p[1] not in ('material_0',)]); 
    if c.get('ymax'): V=V[V[:,1]<c['ymax']]
    lo,hi=V.min(0),V.max(0); s=c['boy']/(hi[2]-lo[2]); mx=(lo[0]+hi[0])/2
    if c.get('merkez'): # tekerler gövdeyle tek ağ: ölçülmüş merkezler
        f,r_,R,xi,xo=c['merkez']; tv=np.concatenate([np.array([[x+c.get('mxk',0.),cy+R*np.sin(a),cz+R*np.cos(a)] for x in (-xo,-xi,xi,xo)]) for cz,cy in (f,r_) for a in np.linspace(0,2*np.pi,25)])
    elif 'tekerler' in c: tv=np.concatenate([p[2] for p in L if p[0][:3] in ('BKL','BKR','FTL','FTR')])
    else:
        tv=np.concatenate([p[2] for p in L if p[1] in c['teker']]) if not c.get('onarka') else HAM
        if c.get('tz'): tv=tv[(tv[:,2]>c['tz'][0])&(tv[:,2]<c['tz'][1])&(np.abs(tv[:,0])>c['tz'][2])]
    mx=(tv[:,0].min()+tv[:,0].max())/2; T=tekerbul((tv-[mx,0,0])*s); yer=min(t[2]-t[4] for t in T); aks=T[0][3]-T[1][3]; orta=(T[0][3]+T[1][3])/2; R=np.mean([t[4] for t in T])
    A=Arac(); kova={}
    for nm,k,P,N,U,I in L:
        if k in c['at'] or ('tekerler' in c and nm[:3] in ('BKL','BKR','FTL','FTR')): continue
        P=(P-[mx,0,0])*s*[c.get('xs',1.),1,1]-[0,yer,orta]; t=P[I].mean(1); kal=np.ones(len(I),bool)
        for xi,xo,cy,cz,r in [(a*c.get('xs',1.),b*c.get('xs',1.),d,e,f) for a,b,d,e,f in T]: kal&=~((np.hypot(t[:,1]-(cy-yer),t[:,2]-(cz-orta))<r*1.0)&(np.abs(t[:,0])>xi-.10)&(np.abs(t[:,0])<xo+.02))
        if c.get('merkez') and not c.get('dar') and not k.endswith(':paint'):
            for xi,xo,cy,cz,r in T: kal&=~((np.hypot(t[:,1]-(cy-yer),t[:,2]-(cz-orta))<r*1.13)&(np.abs(t[:,0])>xi-.12)&(np.abs(t[:,0])<xo+.06))
        ym=c.get('ymaxm') or (c['ymax']*s if c.get('ymax') else None)
        if ym: kal&=t[:,1]<ym
        if c.get('bicim'): P=c['bicim'](P,N,0); N=glt.normals(P,I[kal].reshape(-1)) if kal.any() else N
        m=c['m'].get(k,c.get('diger'))
        if m is None: print('  eşlenmedi',k,len(I)); m='trim'
        if c.get('ada') and len(t):
            lt,a_,b_=adalar(P,I); at_=np.zeros(len(a_),bool)
            for x0,x1,y0,y1,z0,z1 in c['ada']:
                if m=='paint': break
                w_=(a_[:,0]>x0)&(b_[:,0]<x1)&(a_[:,1]>y0)&(b_[:,1]<y1)&(a_[:,2]>z0)&(b_[:,2]<z1); at_|=w_
                if w_.any() and c.get('yaz'): print(k,m,w_.sum(),a_[w_].min(0).round(2),b_[w_].max(0).round(2))
            kal&=~at_[lt]
        if c.get('ayri') and len(t) and m=='paint': # arka kanat ayrı ağ: garajda değişebilsin
            x0,x1,y0,y1,z0,z1,u0,u1,v0,o0,o1=c['ayri']; lt,a_,b_=adalar(P,I); w_=(a_[:,0]>x0)&(b_[:,0]<x1)&(a_[:,1]>y0)&(b_[:,1]<y1)&(a_[:,2]>z0)&(b_[:,2]<z1); q_=(w_[lt]|((np.abs(t[:,0])>u0)&(np.abs(t[:,0])<u1)&(t[:,1]>v0)&(t[:,2]>o0)&(t[:,2]<o1)))&kal; kal&=~q_
            if c.get('yaz') and w_.any(): print('kanat',k,w_.sum(),a_[w_].min(0).round(2),b_[w_].max(0).round(2))
            if q_.any(): i_,P_,N_=glt.compact(I[q_].reshape(-1),P,N); P_,N_,i_=kaynak(P_,N_,i_); A.ek(m if isinstance(m,str) else 'black',P_,N_,i_,False,'Wing2')
        for ml,sx,y0,y1,z0,z1 in c.get('sil',[]):
            for mm in ml:
                if mm==m or callable(m) or (not isinstance(m,str) and mm in m[1:]): kal&=~((np.abs(t[:,0])<sx)&(t[:,1]>y0)&(t[:,1]<y1)&(t[:,2]>z0)&(t[:,2]<z1))
        if callable(m): mk=m(t); bol=[(mm,kal&(mk==mm)) for mm in np.unique(mk) if mm]
        else: bol=None
        for mm,se in bol if bol is not None else ([(m,kal)] if isinstance(m,str) else [(m[1],kal&(t[:,2]>m[0])),(m[2],kal&(t[:,2]<=m[0]))]):
            if se.any(): kova.setdefault(mm,[]).append((P,N,I[se].reshape(-1)))
    ic=('interior','seat','accent','screen','krem')
    for m,l in kova.items():
        top=sum(len(i)//3 for *_,i in l); h=c['butce'].get(m); oran=1. if not h or top<=h else h/top
        for P,N,I in l:
            I,P,N=glt.compact(I,P,N); P,N,I=kaynak(P,N,I)
            if len(I)<3: continue
            if oran<1 and len(I)//3>60:
                I2=glt.simplify(P,I,max(24,int(len(I)//3*oran)),maxe=.012 if m=='paint' else (.05 if m in('mesh','lens','led','clear','glass') else .02)); I,P,N=glt.compact(I2,P,N)
            if m=='paint' and c.get('normal'): P,N,I=puruzsuz(P,I,c['normal'])
            A.ek(m,P,N,I,False,'Interior' if m in ic and ad!='riva58' else 'Body')
    T_=dict(teker=R,zf_=aks/2,zr_=-aks/2); ek_isler(ad,A,c,T_); __import__('ek89').son(ad,A,T_)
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
def kes(P,N,I,zc):
    """z>zc yarı uzayı kalsın; düzlemi kesen üçgenler tam kesilir"""
    I=np.asarray(I).reshape(-1,3); ic=P[:,2]>=zc; k=ic[I].sum(1); tam=I[k==3]; PP=[P];NN=[N];TT=[tam]; b=len(P)
    for t in I[(k==1)|(k==2)]:
        q=[]; 
        for a in range(3):
            u,v=t[a],t[(a+1)%3]
            if ic[u]: q.append((P[u],N[u]))
            if ic[u]!=ic[v]: w=(zc-P[u,2])/(P[v,2]-P[u,2]); n=N[u]+(N[v]-N[u])*w; q.append((P[u]+(P[v]-P[u])*w,n/(np.linalg.norm(n)+1e-9)))
        PP.append(np.array([x[0] for x in q])); NN.append(np.array([x[1] for x in q])); TT.append(np.array([[b,b+c,b+c+1] for c in range(1,len(q)-1)])); b+=len(q)
    return np.concatenate(PP),np.concatenate(NN),np.concatenate(TT).astype(int)
def kemer(A,z,y,r0,r1,x0,x1,mat='trim',a0=-14,a1=194,n=26):
    """çamurluk çıkıntısı: köşeli arazi kemeri"""
    a=np.radians(np.linspace(a0,a1,n)); f=1+.045*np.cos(4*a); q=[(x0,r0),(x1-.012,r0),(x1,r0+.012),(x1,r1-.030),(x1-.035,r1),(x0,r1+.012)]; P=[];N=[];I=[]
    for (xa,ra),(xb,rb) in zip(q[:-1],q[1:]):
        b=sum(map(len,P)); nx,nr=(rb-ra),-(xb-xa); l=np.hypot(nx,nr); nx/=l; nr/=l
        for x,r in((xa,ra),(xb,rb)): P.append(np.c_[np.full(n,x),y+r*f*np.sin(a),z+r*f*np.cos(a)]); N.append(np.c_[np.full(n,nx),nr*np.sin(a),nr*np.cos(a)])
        i=np.arange(n-1); I.append(np.c_[i,i+1,i+n,i+1,i+n+1,i+n].reshape(-1)+b)
    P=np.concatenate(P);N=np.concatenate(N);I=np.concatenate(I).reshape(-1,3); g=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); t=(g*N[I[:,0]]).sum(1)<0; I[t]=I[t][:,::-1]; A.ek(mat,P,N,I.reshape(-1))
    for u in (a0,a1): c,s_=np.cos(np.radians(u)),np.sin(np.radians(u)); g=1+.045*np.cos(4*np.radians(u)); A.kut(mat,((x0+x1)/2,y+(r0+r1)/2*g*s_,z+(r0+r1)/2*g*c),((x1-x0)/2,.006,(r1-r0)/2),.003,M=don('x',-np.radians(u)))
def onkoruma(A,z,renk='black',ek='accent'):
    """çelik tampon, vinç, koruma demiri, ek farlar, çeki halkaları"""
    A.kut('trim',(0,.70,z+.02),(.93,.115,.13),.045,ayna=False); A.kut('trim',(.86,.72,z-.12),(.14,.12,.14),.05,M=don('y',.55)); A.kut('black',(0,.70,z+.145),(.34,.065,.02),.015,ayna=False); A.sil('chrome',(-.17,.70,z+.14),(.17,.70,z+.14),.038,n=16,ayna=False); A.kut('satin',(0,.555,z-.02),(.55,.012,.16),.008,M=don('x',.45),ayna=False)
    for a,b in (((.0,1.16,z+.16),(.40,1.16,z+.16)),((.40,1.16,z+.16),(.60,.80,z+.12)),((.40,1.16,z+.16),(.40,.80,z+.15)),((.0,.96,z+.17),(.49,.96,z+.17))): A.sil(renk,a,b,.027,n=12)
    for x in (.62,): A.kut('housing',(x,.72,z+.15),(.125,.050,.012),.012); [A.kut('led',(x+t*.058,.72,z+.163),(.046,.036,.005),.006) for t in (-1,1)]
    an=np.linspace(0,2*np.pi,15); 
    for a,b in zip(an[:-1],an[1:]): A.sil(ek,(.42,.60+.048*np.sin(a),z+.19+.048*np.cos(a)),(.42,.60+.048*np.sin(b),z+.19+.048*np.cos(b)),.013,n=7)
def kamyonet(ad,kl):
    """6x6 kamyonet: ön ve kabin lisanslı SUV'den, kasa ve arka akslar kendi üreticimizden (suv.alti)"""
    G=ad=='goliath'; tb,k,ky,xk=dict(goliath=('pasa',1.075,1.0,1.0),ironclad=('kaya',1.12,1.02,1.03))[ad]; import ek89; ek89.KAMYON=True; A,T=ithal(tb); ek89.KAMYON=False; dy=.455-T['teker']*k*ky+.075; dz=1.975-T['aks']/2*k; zc=-.66; B=Arac(); B.eye=(.40,1.52,.58); print(ad,T,dy,dz)
    for (g_,m),l in A.p.items():
        if g_.startswith('Wing') or m in('plate','plateb'): continue
        for P,N,I in l:
            P=P*k*[xk,ky,1]+[0,dy,dz]; P,N,I=kes(P,N,I,zc)
            t=P[I].mean(1); I=I[~((np.hypot(t[:,1]-.455,t[:,2]+.849)<.52)&(np.abs(t[:,0])>.70))]   # orta aksın yuvası
            if m not in('paint','glass','chrome') and len(I): t=P[I].mean(1); I=I[~((t[:,1]<.66)&(t[:,2]<-.22)&(np.abs(t[:,0])>.55))]
            if len(I): I,P,N=glt.compact(I.reshape(-1),P,N); B.ek(m,P,N,I,False,g_)
    # kabin arka duvarı
    def dort(mat,p,z,n=-1.): p=np.array(p,float); P=np.c_[p,np.full(len(p),z)]; I=np.array([[0,i+1,i] for i in range(1,len(p)-1)]) if n<0 else np.array([[0,i,i+1] for i in range(1,len(p)-1)]); f=np.cross(P[I[0,1]]-P[I[0,0]],P[I[0,2]]-P[I[0,0]])[2]; I=I if f*n>0 else I[:,::-1]; B.ek(mat,P,np.tile([0,0,n],(len(p),1)),I.reshape(-1),False)
    q=[]
    for (g_,m),l in B.p.items():
        if g_=='Body' and m in('paint','black','glass','trim'): q+=[P[np.abs(P[:,2]-zc)<.03] for P,_,_ in l]
    q=np.concatenate(q); ys=np.linspace(.75,q[:,1].max()-.01,14); xs=[np.abs(q[np.abs(q[:,1]-y)<.06][:,0]).max(initial=.6)-.004 for y in ys]; xs=np.minimum.accumulate(np.array(xs)[::1]) if False else np.array(xs)
    dort('black',[(x,y) for x,y in zip(xs,ys)]+[(-x,y) for x,y in zip(xs[::-1],ys[::-1])],zc-.002); dort('trim',[(x,y) for x,y in zip(xs,ys)]+[(-x,y) for x,y in zip(xs[::-1],ys[::-1])],zc+.004,1.)
    yb=1.36; o=[(x-.10,y) for x,y in zip(xs,ys) if yb<y<ys[-1]-.12]; dort('glass',o+[(-x,y) for x,y in o[::-1]],zc-.012)
    B.kut('trim',(1.005,.99,-.665),(.040,.37,.075),.02)   # kabin ile kasa arasındaki boşluk
    # kasa: önceki üretimin arkası
    g=glt.G(f'{os.path.dirname(os.path.abspath(__file__))}/taban/taban_{ad}.glb'); mn=[m['name'] for m in g.mats()]
    for nm,mi,P,N,U,I,_,_ in g.parts():
        P=P+[0,.155,-.0365]; I=I.reshape(-1,3); t=P[I].mean(1); z0=-.66 if mn[mi]!='trim' else -.30
        ke=(t[:,2]<z0)&~((t[:,1]>1.75)&(t[:,2]>-.9)); 
        if mn[mi]=='trim': ke&=~((np.abs(t[:,0])>.9)&(t[:,1]<1.15)&(t[:,2]>-2.75))   # eski kemerler
        if ke.any() and nm=='Body': i,p,n=glt.compact(I[ke].reshape(-1),P,N); B.ek(mn[mi],p,n,i,False)
    B.alt=B.dolu=None; zf=yuz(B,[0.],[.95],1)[0]; ek89.at(B,[(-1.,1.,-.6,.36,1.,3.5)],('black','under','trim'))
    for z in (1.975,-.849,-1.975): kemer(B,z,.455,.500,.585,.90,1.165,a0=4,a1=176)
    B.sil('black',(1.09,.60,1.42),(1.09,.60,-.28),.045,n=14); B.kut('trim',(1.09,.645,.57),(.075,.012,.74),.008); [B.kut('glow' if G else 'amber',(1.168,.60,z),(.004,.012,.10),.003) for z in (1.0,.1)]
    onkoruma(B,zf,ek='glow' if G else 'amber'); sepet(B,-.52,.52,.66,n=7)
    y=tavan(B,.5,0.)+.10
    for c,b_,m in (((-.32,y,-.10),(.27,.085,.22),'trim'),((.30,y-.01,-.06),(.25,.075,.20),'accent')): B.kut(m,c,b_,.03,ayna=False)
    B.kut('black',(.34,yuz_ust(B,.34,2.05)+.012,2.05),(.11,.016,.20),.012,M=don('x',.10)); arka.HARF; B.ex=[(1.08,.60,-.30),(-1.08,.60,-.30)]
    B.tasi((0,.30-.455,.025*3.95/2.71)); n=B.yaz(f'{kl}/{ad}.glb'); print(json.dumps(dict(ad=ad,ucgen=n,mb=round(os.path.getsize(f'{kl}/{ad}.glb')/1e6,2),zf=round(float(zf),2))))
def kaya_yap(kl):
    """KALDOR KAYA: kendi köşeli gövdemiz (taban/taban_kaya.glb) + geniş kemer, dikey çıtalı ızgara, yuvarlak LED far, yarış tamponu"""
    g=glt.G(f'{os.path.dirname(os.path.abspath(__file__))}/taban/taban_kaya.glb'); mn=[m['name'] for m in g.mats()]; B=Arac(); B.eye=(.40,1.52,-.10); from ayikla import adalar
    for nm,mi,P,N,U,I,_,_ in g.parts():
        if nm.startswith('Wing') or mn[mi] in('plate','plateb'): continue
        m=mn[mi]; F=I.reshape(-1,3)
        if nm=='Body' and m in('trim','chrome','black','housing','drl','led','mesh','paint','amber'):
            c=adalar(P,F); ke=np.ones(len(F),bool)
            for k in np.unique(c):
                q=P[F[c==k]].reshape(-1,3); o=(q.min(0)+q.max(0))/2; b=q.max(0)-q.min(0)
                if o[2]>2.12 and m not in('paint','amber') and o[1]<1.0: ke[c==k]=False       # eski ön yüz: ızgara, far, tampon
                if m=='trim' and o[2]>2.2 and o[1]<.6: ke[c==k]=False
                if m in('chrome','paint','black') and abs(o[0])<.1 and o[2]<-2.3 and abs(o[1]-.91)<.05: ke[c==k]=False  # yedek teker kapağı yenilenir
                if m=='chrome' and abs(o[0])>.90 and o[1]<.33: ke[c==k]=False
            F=F[ke]
        if len(F): I,P,N=glt.compact(F.reshape(-1),P,N); B.ek(m,P,N,I,False,nm)
    zf,zr=1.38*1.0664,-1.33*1.0664
    for z in (zf,zr): kemer(B,z,.405,.445,.545,.86,1.085)
    # yan basamak ve çift yan egzoz
    B.kut('trim',(.985,.300,.05),(.085,.020,.80),.012); B.kut('satin',(.985,.322,.05),(.070,.004,.76),.003)
    for d in (0,.085): B.sil('chrome',(.93,.245,-.50-d),(1.055,.245,-.56-d),.036,n=16); B.sil('black',(1.03,.245,-.548-d),(1.058,.245,-.5615-d),.029,n=14)
    # ızgara: çerçeve, ağ, dikey çıtalar
    z=float(np.median(yuz(B,[.0,.2,.40],[.76,.76,.76],1,('paint',))))
    if z<1.5: z=2.235
    B.kut('chrome',(0,.755,z+.010),(.515,.185,.022),.030,ayna=False); B.kut('black',(0,.755,z+.020),(.492,.163,.020),.022,ayna=False); B.kut('mesh',(0,.755,z+.042),(.478,.150,.002),.002,ayna=False)
    for x in np.linspace(.034,.442,7): B.kut('chrome',(x,.755,z+.050),(.0085,.146,.014),.005)
    B.kut('satin',(0,.755,z+.060),(.478,.010,.010),.004,ayna=False); B.sil('satin',(0,.755,z+.048),(0,.755,z+.074),.060,.056,n=32,ayna=False); B.sil('black',(0,.755,z+.066),(0,.755,z+.077),.046,.044,n=28,ayna=False)
    # farlar
    B.sil('trim',(.735,.775,z-.05),(.735,.775,z+.040),.185,.178,n=36); lamba(B,.735,.775,z+.046,.158); B.sil('clear',(.735,.775,z+.070),(.735,.775,z+.092),.146,.122,n=32)
    # tampon: üç hava girişi, sis farı, alt koruma, çeki halkası
    B.kut('trim',(0,.455,z+.055),(.94,.125,.105),.050,ayna=False); B.kut('trim',(.895,.465,z-.060),(.085,.120,.150),.045,M=don('y',.22))
    B.kut('mesh',(0,.460,z+.160),(.40,.070,.004),.010,ayna=False)
    for y in (.405,.460,.515): B.kut('black',(0,y,z+.166),(.40,.0075,.010),.003,ayna=False)
    B.kut('black',(.655,.460,z+.156),(.170,.075,.010),.018); B.kut('chrome',(.655,.460,z+.158),(.176,.004,.012),.002)
    for t in (-1,1): B.sil('housing',(.655+t*.070,.500,z+.162),(.655+t*.070,.500,z+.172),.030,n=18); B.sil('led',(.655+t*.070,.500,z+.168),(.655+t*.070,.500,z+.176),.021,n=16)
    B.kut('satin',(0,.325,z+.075),(.60,.012,.115),.010,M=don('x',.42),ayna=False)
    for x in (.50,): B.sil('accent',(x,.345,z+.165),(x,.345,z+.215),.030,n=14)
    # kapı menteşeleri, kulp yuvası, çamurluk sinyal çerçevesi, kaput menteşesi
    for zz in (.925,-.135):
        for y in (.62,.96): B.sil('black',(.992,y-.035,zz),(.992,y+.035,zz),.013,n=10)
    # arka: çelik jantlı gerçek yedek teker, basamak, lamba kafesi
    q=float(np.median(yuz(B,[0.,.2],[1.05,1.05],-1,('paint',)))); arka.yedek(B,.93,q-.115,.372)
    B.kut('trim',(0,.545,-2.36),(.86,.012,.075),.006,ayna=False)
    # tavan: ışık barı ve raylar
    y=tavan(B,.0,.70)+.045; B.kut('black',(0,y,.62),(.66,.042,.040),.014,ayna=False)
    for i in range(8): x=(i-3.5)*.158; B.kut('chrome',(x,y,.660),(.070,.032,.004),.003,ayna=False); B.kut('led',(x,y,.664),(.060,.023,.003),.003,ayna=False)
    arka.plaka(B,.44,PLAKA['kaya'],x=0.); B.ex=[(1.06,.245,-.56),(-1.06,.245,-.56)]; B.alt=B.dolu=None
    n=B.yaz(f'{kl}/kaya.glb'); print('kaya',n,'z',round(z,3),'arka',round(q,3),round(os.path.getsize(f'{kl}/kaya.glb')/1e6,2))
def yuz_ust(A,x,z):
    y=0.
    for (g,m),l in A.p.items():
        if g=='Body' and m=='paint':
            for P,_,_ in l:
                for g_ in (.10,.18,.30):
                    q=P[(np.abs(P[:,0]-x)<g_)&(np.abs(P[:,2]-z)<g_*1.2)]; k=q[:,1]>.9
                    if k.any(): y=max(y,np.median(q[k,1])); break
    return y
JANT=dict(heritage72=('Wheel',),norvex=('material','Lug_Nuts'),zevran=('WheelMetal',),grandtour=('Stainless_Steel',),regents=('CoastAlloy',),norvexe=('Rim1','Rim2'),atmaca=('Glossy_Black',),asteron9r=('930_rim',),fr1=('wire_000000000',),riva58=('surfaceShader9SG:chrome',))
def dogrult(P,N,F):
    """kaynakta direksiyon ya da kamber açısıyla duran jantın eksenini +x'e çevirir, merkezini 0'a alır"""
    for _ in range(3):
        a,b,c=P[F[:,0]],P[F[:,1]],P[F[:,2]]; A=np.linalg.norm(np.cross(b-a,c-a),axis=1)/2; m=(a+b+c)/3; o=(m*A[:,None]).sum(0)/A.sum(); q=m-o
        w,V=np.linalg.eigh((q*A[:,None]).T@q); e=V[:,int(np.argmin([abs(w[1]-w[2]),abs(w[0]-w[2]),abs(w[0]-w[1])]))]; e=e*np.sign(e[0]); x=np.array([1.,0,0])
        if e[0]>.9:
            v=np.cross(e,x); K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); M=np.eye(3)+K+K@K/(1+e[0]); P=P@M.T; N=N@M.T
        an=np.arctan2(P[:,2],P[:,1]); r=np.hypot(P[:,1],P[:,2]); D=np.array([P[(k:=np.where(np.abs(np.angle(np.exp(1j*(an-t))))<.12)[0])[np.argmax(r[k])]] for t in np.linspace(0,2*np.pi,24,False)]) if len(P) else P
        S=np.c_[2*D[:,1:],np.ones(len(D))]; y=np.linalg.lstsq(S,(D[:,1:]**2).sum(1),rcond=None)[0]; P=P-[0,y[0],y[1]]
    print('eğim',np.degrees(np.arccos(min(1,e[0]))).round(2),'merkez',y[:2].round(3)); return P,N
def jant(ad,kl,hedef=3600):
    """modelin kendi jantı: lastik yarıçapı 1, dış yüz +x; malzemeler rim/dark. Düğüm adı RR_<jant/lastik oranı*1000>"""
    c,g,L=oku(ad); s=1.; lo=np.min([p[2].min(0) for p in L],0); hi=np.max([p[2].max(0) for p in L],0)
    if c.get('merkez'): (z,cy),_,R,xi,xo=c['merkez']
    else:
        tv=np.concatenate([p[2] for p in L if (p[1] in c.get('teker',()) or ('tekerler' in c and p[0][:3] in('BKL','BKR','FTL','FTR')))]); mx=(tv[:,0].min()+tv[:,0].max())/2; tv=tv-[mx,0,0]; xi,xo,cy,z,R=tekerbul(tv)[c.get('jteker',0)]
        for p in L: p[2]=p[2]-[mx,0,0]
    w=xo-xi; PP=[];NN=[];II=[];DD=[];b=0
    for nm,k,P,N,U,I in L:
        if k not in JANT[ad]: continue
        t=P[I].mean(1); r=np.hypot(t[:,1]-cy,t[:,2]-z); ke=(r<R*dict(grandtour=.80).get(ad,.90))&(t[:,0]>xi+w*.05)&(t[:,0]<xo+w*.15)
        if 'tekerler' in c: ke&=r<R*.80
        if not ke.any(): continue
        i,P,N=glt.compact(I[ke].reshape(-1),P,N); PP.append(P);NN.append(N);II.append(i+b);DD.append(np.full(len(P),0));b+=len(P)
    P=np.concatenate(PP);N=np.concatenate(NN);I=np.concatenate(II); P=(P-[(xi+xo)/2,cy,z])/R; P,N=dogrult(P,N,I.reshape(-1,3)); P,N,I=kaynak(P*.35,N,I); P=P/.35
    P[:,0]*=c.get('xs',1.); P[:,0]+=.365-np.percentile(P[:,0],99.8); I=I.reshape(-1,3); I=I[P[I][:,:,0].min(1)>-.37].reshape(-1)
    P[:,0]=np.maximum(P[:,0],-.36)
    if len(I)//3>hedef: I=glt.simplify(P,I,hedef,maxe=.03); I,P,N=glt.compact(I,P,N)
    rr=np.percentile(np.hypot(P[:,1],P[:,2]),99.5); A=Arac(); A.ek('rim',P,N,I,False,'Rim'); A.ex=[]; n=A.yaz(f'{kl}/{ad}.glb'); print(ad,'jant',n,'oran',round(rr,3),'x',P[:,0].min().round(2),P[:,0].max().round(2),'gen/R',round(w/R,2)); return rr
def uret(ad,kl):
    A,T=ithal(ad); L=T['aks']/2.71; A.tasi((0,.30-T['teker']+C[ad].get('kalk',0.),.025*L)); n=A.yaz(f'{kl}/{ad}.glb')
    print(json.dumps(dict(ad=ad,L=round(L,4),W=round((T['w']-.145)/.93,3),ws=round(T['teker']/.35,3),bl=round(T['zf']-T['zr'],2),yari=round(T['yari'],2),yuk=round(T['yuk'],2),ucgen=n,mb=round(os.path.getsize(f'{kl}/{ad}.glb')/1e6,2))))
if __name__=='__main__':
    if os.environ.get('YAZ'): [C[a].update(yaz=1) for a in C]
    for a in sys.argv[1].split(','): (lambda a,k:kaya_yap(k)) (a,sys.argv[2]) if a=='kaya' and len(sys.argv)==3 else (jant if len(sys.argv)>3 else kamyonet if a in('goliath','ironclad') else uret)(a,sys.argv[2])
