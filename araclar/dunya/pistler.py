import sys; sys.path.insert(0,'/home/user/w/mod')
from dunya import *; import esya as E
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
def uzak_birles(d,G,ag):
    """uzak ağaç kartları hücre başına tek ağ: pist yakınında 110 m (u0), hep uzakta kalanda 330 m (u1)"""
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
    j=dict(n=d.n,adim=d.ds,uzunluk=d.n*d.ds,en=T['en'],gunes=list(T['gunes']),P=b64(d.P),R=b64(d.R),T=b64(d.T),hiz=b64(d.v),ideal=b64(d.y),yaricap=b64(np.minimum(1/np.maximum(np.abs(d.k),1e-4),9999)),sag=b64(d.B[1]),sol=b64(d.B[-1]),duvar_sag=b64(W[1]),duvar_sol=b64(W[-1]),bordur_sag=b64(d.bor[1]),bordur_sol=b64(d.bor[-1]),cakil_sag=b64(d.cakil[1]),cakil_sol=b64(d.cakil[-1]),agac=b64(ag),turler=['mese','kayin','ihlamur','cali','cam_a','cam_b'])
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
