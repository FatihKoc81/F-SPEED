"""Ekran kumandaları: direksiyon, gaz ve fren pedalı, nitro ve drift düğmesi (kendi modelimiz, marka yok) -> saydam PNG
python3 kumanda.py <çıktı klasörü> [boy] [spp] [ad,ad]"""
import sys, os, struct, subprocess, tempfile, numpy as np, sahne
from PIL import Image, ImageDraw, ImageFilter
from arac import Arac, don
from sdf import smin, smax, kutu, dis, poli, yuvar
RENK=dict(deri=(.030,.030,.033,0,.42),alkan=(.030,.030,.033,0,.92),karbon=(.030,.032,.037,.35,.16),siyah=(.012,.012,.014,.2,.30),mat=(.020,.020,.022,0,.62),satin=(.46,.47,.49,1,.27),krom=(.80,.81,.84,1,.10),koyu=(.20,.205,.22,.9,.30),
    kirmizi=(.72,.016,.012,0,.24),turuncu=(.95,.20,.02,0,.30),mavi=(.02,.16,.80,0,.24),yesil=(.02,.48,.13,0,.24),sari=(.90,.50,.02,0,.26),beyaz=(.80,.80,.82,0,.30),dikis=(.85,.16,.03,0,.7),kaucuk=(.016,.016,.017,0,.70),alu=(.80,.81,.84,.95,.23),
    nmavi=(.02,.20,.92,.55,.16),cam=(.010,.014,.020,.1,.05))
ISIK=dict(ledy=(.05,1.,.25),leds=(1.,.65,.05),ledk=(1.,.05,.03),ledb=(.15,.5,1.),ledt=(1.,.42,.05))
def ortam():
    """stüdyo: üstte büyük, yanlarda ince ışık kutuları"""
    im=Image.new('RGB',(1024,512),(26,28,33)); d=ImageDraw.Draw(im)
    for k in ((0,0,1024,60,120),(300,70,724,150,255),(60,120,150,330,235),(860,140,940,360,190),(420,300,600,322,120),(0,400,1024,512,14),(0,150,150,300,120),(874,150,1024,300,120),(0,215,1024,300,46)): d.rectangle(k[:4],fill=(k[4],k[4],min(255,int(k[4]*1.03))))
    return im.filter(ImageFilter.GaussianBlur(9))
def ciz(A,yol,yari,boy,spp,egim=0.,fov=16.,merkez=(0,0,0),kare=1.):
    S=sahne.Scene(); S.env=(ortam(),1.55,.0); S.sun((-.35,-.75,-.55),(2.2,2.15,2.05),.12); M={}
    for (g,m),l in A.p.items():
        if m not in M: M[m]=S.mat(dict(col=[0,0,0,1],rough=.5,metal=0,em=[x*2.6 for x in ISIK[m]])) if m in ISIK else S.mat(dict(col=[*RENK[m][:3],1],metal=RENK[m][3],rough=RENK[m][4]))
        for P,N,I in l: S.add(P,N,np.zeros((len(P),2)),I,M[m])
    ss=2; W,H=int(boy*kare)*ss,boy*ss; t=np.tan(np.radians(fov)/2); uz=yari/t; a=np.radians(egim); at=np.array(merkez,float); eye=at+uz*np.array([0,np.sin(a),np.cos(a)]); z=(at-eye)/uz; x=np.cross(z,(0,1,0)); x/=np.linalg.norm(x); y=np.cross(x,z)
    fd,f=tempfile.mkstemp()
    with os.fdopen(fd,'wb') as h: S._write(h); h.write(struct.pack('<ii12ff',W,H,*eye,*x,*y,*z,t))
    subprocess.run([sahne.HERE+'/iz',f,'cam',f+'o',str(spp),'5'],check=True); o=np.fromfile(f+'o',np.float32).reshape(H,W,9); os.remove(f); os.remove(f+'o')
    al=(np.linalg.norm(o[...,6:9],axis=-1)>.05).astype(np.float32); c=sahne.denoise(o,3)*.62; c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14); c=np.clip(c,0,1)**(1/2.2)
    k=np.concatenate([c*al[...,None],al[...,None]],-1).reshape(H//ss,ss,W//ss,ss,4).mean((1,3)); al=k[...,3:]; c=np.where(al>1e-3,k[...,:3]/np.maximum(al,1e-3),0); im=Image.fromarray((np.concatenate([c,al],-1)*255+.5).astype(np.uint8)); im.save(yol,optimize=True); return im
def bolge(p,a0,a1,bos=.006):
    """|x| ile bakışık açı dilimi (derece; 90 üst orta): simit üzerinde mesafe olarak, dışarıda artı"""
    a=np.degrees(np.arctan2(p[:,1],np.abs(p[:,0])+1e-9)); r=np.hypot(p[:,0],p[:,1])+1e-9; return np.maximum(a0-a,a-a1)*np.pi/180*r+bos
def direksiyon():
    A=Arac(); G=dict(ayna=False); lo,hi=(-1.08,-.98,-.26),(1.08,1.08,.26)
    def merkez(p): return smax(np.hypot(p[:,0],p[:,1])-.885,-(p[:,1]+.735),.30)                     # altı düz daire
    def simit(p,ek=0.):
        a=np.degrees(np.arctan2(p[:,1],np.abs(p[:,0])+1e-9)); s=merkez(p); b=np.exp(-((a-33)/11)**2)*.020+np.exp(-((a+24)/20)**2)*.008; return (np.hypot(s/(.098+b),p[:,2]/(.108+b*.6))-1)*.095+ek
    A.sdf('deri',lambda p: smax(simit(p),bolge(p,-34,50),.014),lo,hi,.0085,**G)
    A.sdf('karbon',lambda p: smax(simit(p,.004),bolge(p,51.5,91),.012),lo,hi,.0085,**G)
    A.sdf('alkan',lambda p: smax(simit(p,.001),bolge(p,-91,-35.5),.014),lo,hi,.0085,**G)
    A.sdf('turuncu',lambda p: smax(simit(p,-.0035),np.abs(p[:,0])-.040,.006),(-.08,.70,-.2),(.08,1.08,.2),.006,**G)
    # dikişler: iç kenarda, deri bölümünde
    for sx in (-1,1):
        for a in np.arange(-32,49,2.6):
            t=np.radians(a); r=.885 if .885*np.sin(t)>-.60 else .87
            for s in (1,):
                q=np.array([np.cos(t)*sx,np.sin(t),0]); z0=.082; ri=r-.062; u=np.array([-np.sin(t)*sx,np.cos(t),0]); A.sil('dikis',q*ri+u*.010+[0,0,z0],q*(ri+.020)-u*.004+[0,0,z0+.018],.0042,n=6,**G)
    # göbek gövdesi ve kollar
    def govde(p):
        x,y,z=np.abs(p[:,0]),p[:,1],p[:,2]; g=poli(x,y,yuvar([(-.5,.255),(.33,.255),(.50,.160),(.80,.095),(.80,-.055),(.52,-.150),(.36,-.265),(.235,-.70),(.150,-.70),(.125,-.36),(-.5,-.36)],[0,.10,.10,.0,.0,.12,.10,.0,.0,.05,0]))
        kub=.050-.05*np.clip((x-.25)/.6,0,1)**2; return smax(g,np.abs(z-kub*.6)-.052,.050)
    A.sdf('koyu',govde,(-.86,-.76,-.10),(.86,.32,.20),.0085,**G)
    # ön karbon levhalar (iki yan düğme alanı) ve alt kol içi
    def yan(p,pay): x,y,z=np.abs(p[:,0]),p[:,1],p[:,2]; return smax(poli(x,y,yuvar([(.245,.205),(.335,.205),(.490,.118),(.665,.075),(.665,-.035),(.500,-.105),(.345,-.205),(.255,-.205)],[.03,.06,.07,.02,.02,.08,.05,.03]))+pay,np.abs(z-.090+.05*np.clip((x-.25)/.6,0,1)**2)-.012,.010)
    A.sdf('karbon',lambda p: yan(p,0.),(-.72,-.25,.0),(.72,.25,.16),.0065,**G)
    # orta kapak: deri, satin halka, amblem
    A.sdf('satin',lambda p: smax(np.abs(np.hypot(p[:,0],p[:,1])-.232)-.013,np.abs(p[:,2]-.100)-.030,.012),(-.27,-.27,.05),(.27,.27,.15),.0055,**G)
    A.sdf('mat',lambda p: smax(np.hypot(p[:,0],p[:,1])-.222,np.abs(p[:,2]-.085-.045*np.clip(1-(p[:,0]**2+p[:,1]**2)/.05,0,1))-.028,.020),(-.25,-.25,.0),(.25,.25,.20),.007,**G)
    # vites lambaları: üstte yay
    A.sdf('siyah',lambda p: smax(np.abs(np.hypot(p[:,0],p[:,1]+.62)-.855)-.030,np.maximum(np.abs(p[:,0])-.265,np.abs(p[:,2]-.100)-.020),.016),(-.31,.12,.05),(.31,.30,.15),.006,**G)
    for i in range(-4,5):
        t=np.radians(90+i*-3.9); c=np.array([.855*np.cos(t),.855*np.sin(t)-.62,.118]); A.sil(('ledy','ledy','ledy','leds','leds','leds','ledk','ledk','ledk')[i+4],c,c+[0,0,.007],.0155,n=18,**G)
    # düğmeler
    def dugme(x,y,m,r=.032):
        z=.098-.05*max((abs(x)-.25)/.6,0)**2; A.sil('krom',(x,y,z),(x,y,z+.014),r*1.28,r*1.18,n=28,**G); A.sil('siyah',(x,y,z+.010),(x,y,z+.018),r*1.10,r*1.06,n=28,**G); A.sil(m,(x,y,z+.012),(x,y,z+.036),r*.94,r*.80,n=28,**G)
    for x,y,m in ((-.318,.135,'kirmizi'),(-.445,.082,'beyaz'),(-.570,.030,'yesil'),(-.330,.030,'sari'),(.318,.135,'mavi'),(.445,.082,'beyaz'),(.570,.030,'turuncu'),(.330,.030,'yesil')): dugme(x,y,m)
    for sx,m in ((-1,'mavi'),(1,'kirmizi')):   # çevirmeli ayar
        x,y,z=sx*.400,-.082,.096; A.sil('satin',(x,y,z),(x,y,z+.018),.062,.058,n=36,**G); A.sil('siyah',(x,y,z+.016),(x,y,z+.046),.048,.043,n=30,**G)
        for k in range(12): t=k*np.pi/6; A.sil('siyah',(x+.047*np.cos(t),y+.047*np.sin(t),z+.018),(x+.043*np.cos(t),y+.043*np.sin(t),z+.045),.0055,n=6,**G)
        A.kut(m,(x-sx*.012,y+.020,z+.047),(.0065,.024,.003),.002,M=don('z',sx*.5),**G)
    # alt kol: iki satin çıta, ortada karbon
    for sx in (-1,1): A.kut('satin',(sx*.196,-.47,.090),(.010,.155,.007),.004,M=don('z',sx*.245),**G)
    for sx in (-1,1):   # kol uçlarındaki cıvatalar
        for y in (.045,-.005): A.sil('krom',(sx*.735,y+.0,.040),(sx*.735,y,.066),.0135,n=14,**G)
    # vites kulakçıkları (arkada)
    def kulak(p): x,y,z=np.abs(p[:,0]),p[:,1],p[:,2]; return smax(poli(x,y,yuvar([(.36,.10),(.62,.10),(.735,.34),(.700,.455),(.610,.440),(.44,.30)],[.03,.05,.06,.04,.05,.08])),np.abs(z+.115)-.014,.012)
    A.sdf('kirmizi',kulak,(-.80,.05,-.16),(.80,.50,-.06),.0075,**G)
    return A
def pedal(gaz):
    """delikli alüminyum pedal, kauçuk tırnaklar; gaz uzun, fren geniş"""
    A=Arac(); G=dict(ayna=False); w,h=(.50,.96) if gaz else (.66,.70); dar=.07 if gaz else .03
    bic=lambda x,y,e: poli(x,y,yuvar([(-(w-dar)+e,h-e),((w-dar)-e,h-e),(w-e,-h+e),(-w+e,-h+e)],[.15,.15,.15,.15]))
    A.sdf('kaucuk',lambda p: smax(bic(p[:,0],p[:,1],-.045),np.abs(p[:,2]+.075)-.055,.05),(-w-.1,-h-.1,-.2),(w+.1,h+.1,.05),.014,**G)
    deli=[]; nx,ny=(3,5) if gaz else (4,3); u,v=(.275,.29) if gaz else (.295,.31); y0=.10; kub=lambda x,y: .20*(1-np.clip(y/h,-1,1)**2)+.05*(1-np.clip(x/w,-1,1)**2)-.03
    for j in range(ny):
        for i in range(nx): deli.append(((i-(nx-1)/2)*u*(1-(.10 if gaz else .04)*(j/(ny-1)-.5)),(j-(ny-1)/2)*v+y0))
    def plaka(p):
        d=smax(bic(p[:,0],p[:,1],0.),np.abs(p[:,2]-.035-kub(p[:,0],p[:,1]))-.040,.045)
        for a,b in deli: d=smax(d,.080-np.hypot(p[:,0]-a,p[:,1]-b),.018)
        return d
    A.sdf('alu',plaka,(-w-.05,-h-.05,-.05),(w+.05,h+.05,.32),.0095,**G)
    for a,b in deli: q=float(kub(np.float64(a),np.float64(b))); A.sil('kaucuk',(a,b,-.02),(a,b,.092+q),.066,.056,n=22,**G); A.sil('kaucuk',(a,b,.088+q),(a,b,.106+q),.056,.036,n=22,**G)
    m='yesil' if gaz else 'kirmizi'; A.sdf(m,lambda p: smax(kutu(p*[1,1,0],(0,-h+.150,0),(w-.13,.024,1.),.02),np.abs(p[:,2]-.078-kub(p[:,0],p[:,1]))-.010,.006),(-w,-h,-.05),(w,-h+.3,.3),.0095,**G)
    return A,h+.09,(w+.075)/(h+.09)
def govde_dugme(A,halka):
    G=dict(ayna=False); r=lambda p: np.hypot(p[:,0],p[:,1])
    A.sdf('koyu',lambda p: smax(r(p)-.97,np.abs(p[:,2]+.05)-.10,.09),(-1.05,-1.05,-.2),(1.05,1.05,.1),.016,**G); A.sdf('satin',lambda p: smax(np.abs(r(p)-.885)-.050,np.abs(p[:,2]-.05)-.050,.040),(-1.,-1.,-.05),(1.,1.,.15),.011,**G)
    A.sdf(halka,lambda p: smax(np.abs(r(p)-.800)-.016,np.abs(p[:,2]-.045)-.018,.012),(-.9,-.9,-.05),(.9,.9,.12),.009,**G); A.sdf('siyah',lambda p: smax(r(p)-.775,np.abs(p[:,2]-.020)-.040,.02),(-.85,-.85,-.1),(.85,.85,.1),.014,**G)
def nitro():
    A=Arac(); govde_dugme(A,'ledb'); G=dict(ayna=False); M=don('z',-.55); T=lambda q: M@np.array(q,float)+[0,-.02,.17]
    A.sil('nmavi',T((0,-.42,0)),T((0,.18,0)),.185,n=48,**G); f=lambda p: smax(dis((p-T((0,.18,0)))@M*[1,1.15,1])-.185,-((p-T((0,.18,0)))@M)[:,1]-.02,.01); A.sdf('nmavi',f,(-.5,-.3,-.1),(.5,.6,.45),.011,**G); A.sil('nmavi',T((0,-.455,0)),T((0,-.42,0)),.160,.185,n=48,**G)
    A.sil('krom',T((0,.32,0)),T((0,.42,0)),.070,n=24,**G); A.sil('satin',T((0,.41,0)),T((0,.50,0)),.045,n=20,**G); A.kut('kirmizi',T((0,.525,0)),(.115,.026,.045),.018,M=M,**G); A.sil('krom',T((.03,.445,0)),T((.17,.445,0)),.028,n=16,**G)
    for y in (-.30,.06): A.sil('krom',T((0,y-.014,0)),T((0,y+.014,0)),.191,n=48,**G)
    A.sil('beyaz',T((0,-.24,0)),T((0,.0,0)),.1875,n=48,**G); A.kut('nmavi',T((0,-.12,.186)),(.020,.075,.006),.004,M=M@don('z',.45),**G); [A.kut('nmavi',T((s*.052,-.12,.180)),(.017,.075,.006),.004,M=M@don('y',s*.28),**G) for s in (-1,1)]
    return A
def drift():
    """arkasını açmış yarış arabası ve iki lastik izi (kuş bakışı)"""
    A=Arac(); govde_dugme(A,'ledt'); G=dict(ayna=False)
    def iz(p):
        d=np.full(len(p),9.)
        for r0 in (.60,.80): d=np.minimum(d,np.abs(np.hypot(p[:,0]+.42,p[:,1]+.52)-r0)-.030)
        a=np.degrees(np.arctan2(p[:,1]+.52,p[:,0]+.42)); return smax(smax(d,np.maximum(-2-a,a-46)*.012,.01),np.maximum(np.abs(p[:,2]-.066)-.012,np.hypot(p[:,0],p[:,1])-.74),.008)
    A.sdf('ledt',iz,(-.8,-.8,.0),(.8,.8,.12),.010,**G)
    M=don('z',.95); c=np.array([-.02,.20,.13]); T=lambda p: (p-c)@M
    def araba(p): q=T(p); x,y=np.abs(q[:,0]),q[:,1]; return smax(poli(x,y,yuvar([(-.3,.40),(.115,.40),(.165,.30),(.150,.12),(.170,-.08),(.170,-.33),(.130,-.38),(-.3,-.38)],[0,.05,.05,.06,.05,.05,.03,0])),np.abs(q[:,2])-.050-.045*np.clip(1-((y+.06)/.26)**2,0,1),.050)
    A.sdf('turuncu',araba,(-.6,-.4,.0),(.6,.75,.32),.010,**G)
    def cam(p): q=T(p); x,y=np.abs(q[:,0]),q[:,1]; return smax(np.minimum(poli(x,y,yuvar([(-.3,.135),(.080,.135),(.108,.045),(-.3,.045)],[0,.02,.02,0])),poli(x,y,yuvar([(-.3,-.20),(.100,-.20),(.080,-.27),(-.3,-.27)],[0,.02,.02,0]))),np.abs(q[:,2]-.06)-.045,.01)
    A.sdf('cam',cam,(-.6,-.4,.0),(.6,.75,.32),.008,**G)
    for x in (-1,1):
        for y in (.24,-.24): A.kut('kaucuk',c+M@np.array([x*.165,y,-.02]),(.030,.070,.045),.012,M=M,**G)
    A.kut('siyah',c+M@np.array([0,-.375,.06]),(.170,.026,.012),.006,M=M,**G)
    return A
if __name__=='__main__':
    kl=sys.argv[1]; boy=int(sys.argv[2]) if len(sys.argv)>2 else 512; spp=int(sys.argv[3]) if len(sys.argv)>3 else 24; sec=sys.argv[4].split(',') if len(sys.argv)>4 else ['direksiyon','gaz','fren','nitro','drift']
    if 'direksiyon' in sec:
        im=ciz(direksiyon(),f'{kl}/direksiyon.png',1.02,boy,spp,0.,14.); lg=Image.open(os.path.dirname(os.path.abspath(__file__))+'/../../godot/assets/ui/logo.png').convert('RGBA'); w=int(boy*.185); lg=lg.resize((w,w*lg.size[1]//lg.size[0]),Image.LANCZOS); im.alpha_composite(lg,((boy-w)//2,(boy-lg.size[1])//2)); im.save(f'{kl}/direksiyon.png',optimize=True)
    for ad,g in (('gaz',True),('fren',False)):
        if ad in sec: A,y,k=pedal(g); ciz(A,f'{kl}/{ad}.png',y,int(boy*.70*(1. if g else .77)),spp,9.,16.,kare=k)
    for ad,f in (('nitro',nitro),('drift',drift)):
        if ad in sec: ciz(f(),f'{kl}/{ad}.png',1.02,int(boy*.40),spp,8.,16.)
