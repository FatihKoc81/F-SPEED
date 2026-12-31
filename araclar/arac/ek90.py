"""8.10 gövdeleri: KAYA V8 (köşeli, dört kapılı arazi aracı) ve IRONCLAD 6X6 (dört kapılı çöl kamyoneti); kaynak ve lisans CREDITS.md'de.
pah(): sert kenarlara gölgelemede yuvarlak pah verir, ışık kenarda ince çizgi olarak akar."""
import os,numpy as np,glt,arka
from arac import Arac,don
def _i(): import ithal; return ithal
def pah(P,I,w=.014,aci=(24,100),kir=38):
    """sert kenar boyunca w genişliğinde şerit açar; kenardaki normal iki yüzün ortası olur (biçim değişmez, köşe yuvarlak görünür)"""
    I0=_i(); P=np.asarray(P,float); T=np.asarray(I).reshape(-1,3); _,g=np.unique(np.round(P/2e-4).astype(np.int64),axis=0,return_inverse=True); g=g.reshape(-1); f=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); al=np.linalg.norm(f,axis=1); ok=al>1e-10; T=T[ok]; f=f[ok]/al[ok,None]
    Pk,Nk,Ik=I0.puruzsuz(P,T.reshape(-1),kir); 
    # puruzsuz üçgen sırasını korur
    Tk=Ik.reshape(-1,3); G=g[T]; E={}
    for t in range(len(T)):
        for k in range(3): a,b=G[t,k],G[t,(k+1)%3]; E.setdefault((min(a,b),max(a,b)),[]).append(t)
    M=np.zeros((g.max()+1,3)); M[g]=P; sert={}
    for (a,b),l in E.items():
        if len(l)!=2 or np.linalg.norm(M[a]-M[b])<1e-4: continue
        c=f[l[0]]@f[l[1]]
        if np.cos(np.radians(aci[1]))<c<np.cos(np.radians(aci[0])):
            o=[x for x in G[l[1]] if x not in(a,b)]
            if not o: continue
            if (M[o[0]]-M[a])@f[l[0]]<0: sert[(a,b)]=(f[l[0]]+f[l[1]])/np.linalg.norm(f[l[0]]+f[l[1]])   # yalnız dış köşeler
    kom={}
    for (a,b),n in sert.items(): kom.setdefault(a,[]).append((a,b,n)); kom.setdefault(b,[]).append((a,b,n))
    QP=[];QN=[];QT=[]; s=0
    for t in range(len(T)):
        c=[M[G[t,k]] for k in range(3)]; n=[Nk[Tk[t,k]] for k in range(3)]; pol=[[(c[k],n[k]) for k in range(3)]]; L={}
        for k in range(3):
            for a,b,ne in kom.get(G[t,k],[]):
                if abs((M[b]-M[a])@f[t])<.02*np.linalg.norm(M[b]-M[a])+1e-6 and ne@f[t]>.5: L[(a,b)]=ne
        for (a,b),ne in L.items():
            e=M[b]-M[a]; e/=np.linalg.norm(e); d=np.cross(f[t],e); m=sum(c)/3
            if d@(m-M[a])<0: d=-d
            y=[]
            for q in pol:
                h=[(p-M[a])@d-w for p,_ in q]
                if max(h)<=1e-5 or min(h)>=-1e-5: y.append(q); continue
                for sg in (1,-1):
                    r=[]
                    for i in range(len(q)):
                        j=(i+1)%len(q); hi,hj=h[i]*sg,h[j]*sg
                        if hi>=0: r.append(q[i])
                        if (hi>0 and hj<0) or (hi<0 and hj>0): u=hi/(hi-hj); r.append((q[i][0]+(q[j][0]-q[i][0])*u,q[i][1]+(q[j][1]-q[i][1])*u))
                    if len(r)>2: y.append(r)
            pol=y
        for q in pol:
            for p,nn in q:
                top=nn/(np.linalg.norm(nn)+1e-9); agr=1.
                for (a,b),ne in L.items():
                    ab=M[b]-M[a]; u=np.clip((p-M[a])@ab/(ab@ab),0,1); d=np.linalg.norm(p-M[a]-ab*u)
                    if d<w: top=top+ne*(1-d/w)*2.5/max(.12,1); 
                    if d<w*.02: top=ne*1.
                QP.append(p); QN.append(top/(np.linalg.norm(top)+1e-9))
            for i in range(1,len(q)-1): QT.append((s,s+i,s+i+1))
            s+=len(q)
    QP=np.array(QP);QN=np.array(QN);QT=np.array(QT); r=np.concatenate([np.round(QP/1e-4),np.round(QN*120)],1).astype(np.int64); _,h,inv=np.unique(r,axis=0,return_index=True,return_inverse=True); return QP[h],QN[h],inv.reshape(-1)[QT].reshape(-1)
def pahla(A,mats=('paint',),w=.014,**k):
    for (g,m),l in A.p.items():
        if g=='Body' and m in mats: A.p[(g,m)]=[pah(P,I,w,**k) for P,N,I in l]
def ic_mekan(A,yer=.62,on=.20,arka_=-.62,x=.37,bel=1.18,on_z=.78,gen=.70,renk='seat',cift=True,dir=True):
    """koltuklar, gösterge paneli ve direksiyon: camın ardında gerçek iç mekân (yer: koltuk minderi altı)"""
    def koltuk(x,z,e=.23,ayna=True):
        A.kut(renk,(x,yer+.07,z+.02),(e,.075,.25),.03,ayna=ayna,grup='Interior'); A.kut(renk,(x,yer+.38,z-.25),(e*.92,.29,.065),.03,M=don('x',-.20),ayna=ayna,grup='Interior')
        for t in (-1,1): A.kut('interior',(x+t*e*.92,yer+.32,z-.19),(.035,.22,.075),.016,M=don('x',-.20),ayna=ayna,grup='Interior')
        A.kut(renk,(x,yer+.76,z-.345),(.13,.085,.05),.022,M=don('x',-.16),ayna=ayna,grup='Interior')
        for t in (-.05,.05): A.sil('chrome',(x+t,yer+.64,z-.315),(x+t,yer+.72,z-.335),.007,n=6,ayna=ayna,kapak=False,grup='Interior')
    koltuk(x,on)
    if cift: koltuk(x*.92,arka_,.27); A.kut(renk,(0,yer+.07,arka_+.02),(.16,.065,.24),.04,ayna=False,grup='Interior')
    A.kut('interior',(0,bel-.10,on_z),(gen,.10,.17),.06,ayna=False,grup='Interior'); A.kut('black',(0,bel-.03,on_z-.15),(.15,.075,.02),.012,ayna=False,grup='Interior'); A.kut('screen',(0,bel-.03,on_z-.172),(.135,.062,.003),.002,ayna=False,grup='Interior'); A.kut('screen',(x,bel-.015,on_z-.13),(.13,.045,.004),.003,ayna=False,grup='Interior')
    A.kut('interior',(0,yer+.10,(on+on_z)/2-.10),(.10,.10,.42),.04,ayna=False,grup='Interior')
    if dir:
        c=np.array([x,bel-.06,on_z-.33]); a=np.linspace(0,2*np.pi,19); e=.42; Q=np.c_[.17*np.cos(a),.17*np.sin(a)*np.cos(e),-.17*np.sin(a)*np.sin(e)*-1]+c
        for p,q in zip(Q[:-1],Q[1:]): A.sil('interior',p,q,.015,n=7,ayna=False,kapak=False,grup='Interior')
        A.kut('interior',tuple(c+[0,-.01,.01]),(.055,.045,.02),.015,M=don('x',e),ayna=False,grup='Interior')
        for t in (-1,1): A.kut('satin',tuple(c+[t*.10,-.01,.005]),(.06,.014,.008),.004,M=don('x',e),ayna=False,grup='Interior')
        A.sil('interior',tuple(c+[0,-.02,.02]),tuple(c+[0,-.10,.25]),.03,n=8,ayna=False,grup='Interior')
def dok(A,eksen,U,mats=('paint',)):
    """eksen boyunca en dıştaki yüzey: eksen 'x' için U=(z,y), 'y' için (x,z), 'z' için (x,y), '-z' arka; değer ve normal döner"""
    U=np.asarray(U,float); k={'x':0,'y':1,'z':2,'-z':2}[eksen]; a,b={'x':(2,1),'y':(0,2),'z':(0,1),'-z':(0,1)}[eksen]; sg=-1. if eksen=='-z' else 1.; D=np.full(len(U),-9.); NN=np.zeros((len(U),3))
    for (g,m),l in A.p.items():
        if g!='Body' or m not in mats: continue
        for P,N,I in l:
            I=np.asarray(I).reshape(-1,3); t=P[I]; lo=t[:,:,[a,b]].min(1); hi=t[:,:,[a,b]].max(1); o=(hi[:,0]>U[:,0].min()-.01)&(lo[:,0]<U[:,0].max()+.01)&(hi[:,1]>U[:,1].min()-.01)&(lo[:,1]<U[:,1].max()+.01); t=t[o]; I=I[o]
            if not len(t): continue
            p,q,r=t[:,0],t[:,1],t[:,2]; d=(q[:,b]-r[:,b])*(p[:,a]-r[:,a])+(r[:,a]-q[:,a])*(p[:,b]-r[:,b]); d=np.where(np.abs(d)<1e-10,1e-10,d)
            for i in range(len(U)):
                u=((q[:,b]-r[:,b])*(U[i,0]-r[:,a])+(r[:,a]-q[:,a])*(U[i,1]-r[:,b]))/d; v=((r[:,b]-p[:,b])*(U[i,0]-r[:,a])+(p[:,a]-r[:,a])*(U[i,1]-r[:,b]))/d; h=np.flatnonzero((u>=-1e-4)&(v>=-1e-4)&(u+v<=1+1e-4))
                if len(h):
                    w=(u[h]*p[h,k]+v[h]*q[h,k]+(1-u[h]-v[h])*r[h,k])*sg; j=h[np.argmax(w)]
                    if w.max()>D[i]: D[i]=w.max(); n=u[j]*N[I[j,0]]+v[j]*N[I[j,1]]+(1-u[j]-v[j])*N[I[j,2]]; NN[i]=n/(np.linalg.norm(n)+1e-9)
    X=np.zeros((len(U),3)); X[:,a]=U[:,0]; X[:,b]=U[:,1]; X[:,k]=D*sg; return X,NN,D>-5
def hat(A,mat,pts,eksen='x',en=.0035,d=.0012,adim=.03,ayna=True,mats=('paint',),kapali=False,sic=.12):
    """yüzeye yapışan ince çizgi (kapı, kaput, bagaj aralığı)"""
    pts=[tuple(p) for p in pts]+([tuple(pts[0])] if kapali else []); U=[pts[0]]
    for p,q in zip(pts[:-1],pts[1:]): n=max(1,int(np.hypot(q[0]-p[0],q[1]-p[1])/adim)); U+=[(p[0]+(q[0]-p[0])*i/n,p[1]+(q[1]-p[1])*i/n) for i in range(1,n+1)]
    X,N,o=dok(A,eksen,U,mats); T=np.gradient(X,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9; B=np.cross(N,T); B/=np.linalg.norm(B,axis=1,keepdims=True)+1e-9; n=len(X); P=np.concatenate([X+B*en+N*d,X-B*en+N*d]); I=[]
    for i in range(n-1):
        if o[i] and o[i+1] and np.linalg.norm(X[i+1]-X[i])<sic: I+=[i,n+i,i+1,i+1,n+i,n+i+1]
    if not I: return
    I=np.array(I).reshape(-1,3); g=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); f=(g*np.concatenate([N,N])[I[:,0]]).sum(1)<0; I[f]=I[f][:,::-1]; A.ek(mat,P,np.concatenate([N,N]),I.reshape(-1),ayna)
def cerceve(A,w=.020,mat='black',d=.0022,mats=('paint',)):
    """cam kenarına siyah fitil: camın dış sınırı boyunca dışa taşan şerit"""
    for P,N,I in list(A.p.get(('Body','glass'),[])):
        T=np.asarray(I).reshape(-1,3); _,g=np.unique(np.round(P/3e-4).astype(np.int64),axis=0,return_inverse=True); g=g.reshape(-1); G=g[T]; E={}
        for t in range(len(T)):
            for k in range(3): a,b=G[t,k],G[t,(k+1)%3]; E.setdefault((min(a,b),max(a,b)),[]).append((T[t,k],T[t,(k+1)%3],T[t,(k+2)%3]))
        k_={}
        for e,l in E.items():
            if len(l)!=1: continue
            a,b,c=l[0]; ed=P[b]-P[a]; L=np.linalg.norm(ed); n=np.cross(ed,P[c]-P[a]); 
            if L<1e-5 or np.linalg.norm(n)<1e-10: continue
            n/=np.linalg.norm(n); u=np.cross(ed/L,n); k_.setdefault(g[a],[]).append((u,n,P[a])); k_.setdefault(g[b],[]).append((u,n,P[b])); E[e]=[(a,b,c,1)]
        V={}
        for q,l in k_.items():
            u=sum(x[0] for x in l); u/=np.linalg.norm(u)+1e-9; cs=max(.45,np.mean([u@x[0] for x in l])); n=sum(x[1] for x in l); n/=np.linalg.norm(n); V[q]=(l[0][2],u/cs,n)
        # fitil gövdenin üstüne oturur: dış ve iç kenar boyaya izdüşürülür
        yer={}
        for q,(p,u,n) in V.items():
            ks='xyz'[int(np.argmax(np.abs(n)))]; ks='-z' if ks=='z' and n[2]<0 else ks
            if abs(p[0])>.84: continue
            k={'x':0,'y':1,'z':2,'-z':2}[ks]; ij={'x':(2,1),'y':(0,2),'z':(0,1),'-z':(0,1)}[ks]; yer.setdefault((ks,np.sign(n[k]) if ks=='x' else 1),[]).append((q,p,u,n))
        S={}
        for (ks,sg),l in yer.items():
            ij={'x':(2,1),'y':(0,2),'z':(0,1),'-z':(0,1)}[ks]
            for w_ in (-.003,w):
                X,NX,o=dok(A,ks,[(p+u*w_)[list(ij)] for _,p,u,_ in l],mats)
                if ks=='x': X[:,0]*=sg; NX[:,0]*=sg
                for (q,p,u,n),x,nx,v in zip(l,X,NX,o):
                    h=(x-p)@n if v else -1; S.setdefault(q,[]).append((x+nx*d,nx) if v and -.01<h<.07 else (p+u*w_+n*d,n))
        V={q:v for q,v in V.items() if q in S}
        QP=[];QN=[];QI=[]
        for e,l in E.items():
            if len(l)==1 and len(l[0])==4 and e[0] in V and e[1] in V:
                a,b=g[l[0][0]],g[l[0][1]]; s=len(QP)
                for q in (a,b): QP+=[S[q][0][0],S[q][1][0]]; QN+=[S[q][0][1],S[q][1][1]]
                QI+=[s,s+1,s+2,s+2,s+1,s+3]
        if not QI: continue
        QP=np.array(QP);QN=np.array(QN);QI=np.array(QI).reshape(-1,3); f=(np.cross(QP[QI[:,1]]-QP[QI[:,0]],QP[QI[:,2]]-QP[QI[:,0]])*QN[QI[:,0]]).sum(1); r=f<0; QI[r]=QI[r][:,::-1]; A.ek(mat,QP,QN,QI.reshape(-1),False)
def govde(A): return np.concatenate([P for (g,m),l in A.p.items() if g=='Body' and m=='paint' for P,_,_ in l])
def kaya(A,c,T):
    import ek89; I=_i(); r=T['teker']; zf,zr=T['zf_'],T['zr_']
    V=govde(A); z1=V[:,2].max()
    ek89.at(A,[(-.12,.12,.70,1.05,z1-.35,z1+.2)],('paint','chrome','black','trim','plate'),.24)      # amblemler
    ek89.at(A,[(-.95,.95,.38,.72,z1-.45,z1+.2)],('paint',)); ek89.at(A,[(-1,1,.2,.95,-3,3)],('under',))   # boyalı tampon
    ek89.at(A,[(-.3,.6,.5,1.5,-3.,z1-3.9)],('black','chrome'))   # kaynak modelin yedek teker kapağı: kendi yedek tekerimiz gelir
    pahla(A,('paint',),.016)
    V=np.concatenate([P for P,_,_ in A.p[('Body','clear')]]); q=V[V[:,0]>0]; m=(q.min(0)+q.max(0))/2; R=(q[:,1].max()-q[:,1].min())/2; A.p.pop(('Body','clear')); I.lamba(A,m[0],m[1],q[:,2].max()-.035,R*1.04)
    ek89.at(A,[(-.50,.50,.70,1.02,z1-.3,z1+.2)],('chrome','black'))      # kaynak ızgara çıtaları ve amblem yuvası
    gz=z1-.085; ym=m[1]+.002; A.kut('black',(0,ym,gz-.03),(.47,.155,.03),.01,ayna=False); A.kut('mesh',(0,ym,gz+.004),(.445,.135,.002),.001,ayna=False)
    for i in range(12): A.kut('black',(.018+i*.037,ym,gz+.012),(.0035,.130,.010),.0015)
    for y_ in (-.090,-.030,.030,.090): A.kut('satin',(0,ym+y_,gz+.030),(.440,.0085,.016),.005,ayna=False)
    A.kut('trim',(0,ym+.142,gz+.030),(.462,.012,.030),.006,ayna=False); A.kut('trim',(0,ym-.140,gz+.030),(.462,.012,.030),.006,ayna=False); A.kut('trim',(.455,ym,gz+.030),(.012,.150,.030),.006)
    for t in (-.11,0,.11): A.kut('amber',(t,ym+.142,gz+.062),(.026,.007,.003),.002,ayna=False)
    X,_,_=dok(A,'y',[(m[0]-.02,m[2]-.17),(m[0]-.02,m[2]-.10),(m[0]-.02,m[2]-.24)]); y=float(X[:,1].max()); A.kut('black',(m[0]-.02,y+.010,m[2]-.17),(.070,.022,.085),.016); A.kut('amber',(m[0]-.02,y+.016,m[2]-.094),(.054,.013,.014),.006)
    # yan krom şerit siyah koruma çıtası olur
    L=A.p[('Body','chrome')]; Y=[]
    for P,N,I_ in L:
        F=np.asarray(I_).reshape(-1,3); q=np.abs(P[F][:,:,0]).min(1)>.76; q&=P[F][:,:,1].max(1)<1.05
        if q.any(): A.ek('trim',*[x for x in (lambda i,p,n:(p,n,i))(*glt.compact(F[q].reshape(-1),P,N))],False)
        if (~q).any(): i,p,n=glt.compact(F[~q].reshape(-1),P,N); Y.append((p,n,i))
    A.p[('Body','chrome')]=Y
    # kapı, kaput ve bagaj aralıkları
    kap=lambda *p: hat(A,'liner',p,'x',.0042)
    kap((.745,1.24),(.745,.52),(.700,.475),(-.255,.475),(-.285,.52),(-.285,1.80)); kap((-.285,.475),(-.62,.475),(-.80,.62),(-.98,.82),(-1.085,1.02),(-1.085,1.80))
    hat(A,'liner',[(.60,1.02+.0),(.60,.60),(-.60,.60)] and [(.56,1.98),(.56,.80)],'y',.004)
    hat(A,'liner',[(-.70,1.78),(-.70,.62),(.70,.62),(.70,1.78)],'-z',.0045,ayna=False)
    cerceve(A,.024)
    for z in (zf,zr): I.kemer(A,z,r,r*1.13,r*1.40,.80,1.035,a0=-6,a1=186)
    ek89.tampon(A,z1-.03,.50,.92,True,'accent',.72)
    A.sil('black',(1.00,.40,.92),(1.00,.40,-.86),.040,n=14); [A.sil('black',(.86,.44,z),(1.00,.40,z),.024,n=8) for z in (.7,-.6)]
    zz=float(np.percentile(govde(A)[:,2],.3)); arka.yedek(A,1.02,zz-.235,r*.93); arka.plaka(A,.60,I.PLAKA['kaya'],x=-.0,z=zz-.02)
    I.sepet(A,-1.75,.10,.62,n=7)
    ic_mekan(A,yer=.72,on=.12,arka_=-.78,x=.36,bel=1.22,on_z=.52,gen=.70)

POLIS='158 160 162 164 167 170 173 176 179 181 184 186 189 192 194 196 199 374 375 297 306 308 340 349 351 262 264 266 268 270 272 274 276 278 280 282 284 286 288 290 292 294 97 134 143 390 79 377 99999 245 260'.split()
def ironclad(kl):
    """IRONCLAD 6X6: dört kapılı kamyonetin arka aks dilimi bir kez daha eklenir; kabin, iç mekân ve kasa tek modelden gelir"""
    import ithal,ek89; I0=ithal; g=glt.G(ithal.KOK+'/rap2/Raptor2/scene.gltf'); mn=[str(m.get('name')) for m in g.j['materials']]; at=set('Object_'+k for k in POLIS); K={}
    ic=lambda P: np.abs(P[:,0]).max()<.93 and P[:,2].min()>-1.4 and P[:,2].max()<1.45
    def kat(nm,k,P):
        if 'PAINT_1_' in k: return 'paint'
        if k=='glass.006': return 'glass' if P[:,1].max()>1. else 'clear'
        if k=='b55.004': return 'interior' if nm in('Object_53','Object_315','Object_95','Object_141') else 'trim'
        if k in('dinghyblack.012','teker.014','11BLACK.001','blackish.003','vehicle_generic_smallspecmap','bw00a.002'): return 'trim'
        if k=='carpet.003': return 'seat'
        if k in('leathers','leathersw.003','plastics_topdash.001','vehicle_generic_carbon.001','goma.002'): return 'interior' if ic(P) else 'trim'
        if k=='crome.011': return 'satin'
        if k in('vehiclelights.010',): return 'drl' if P[:,2].mean()>0 else 'lens'
        if k=='vehiclelights128.001' or k=='deng.001': return 'tail'
        if k=='lasluces.001' or k=='vehicle_generic_smallspecmap.001': return 'lens'
        if k in('script_rt_dials_cavalcade.001','665.001'): return 'screen'
        if k=='chrome': return 'chrome'
        if k=='red.001': return 'under' if P[:,2].mean()>1 else 'accent'
        return None
    s=np.array([.955,.93,.90]); B=Arac(); ar=1.1265/s[2]; zr=-1.925; h=ar/2; za=zr-h; zb=zr+h; yk=-.145
    for nm,mi,P,N,U,I,_,_ in g.parts():
        k=mn[mi]
        if nm in at or 'tyrewall' in k or 'discbrake' in k: continue
        P=P*[-1,1,-1]; N=N*[-1,1,-1]; q=P[I]; m=kat(nm,k,q)
        if m is None: continue
        if m=='glass': 
            pass
        K.setdefault(m,[]).append((P,N,I,nm))
    but=dict(paint=46000,trim=30000,interior=5000,seat=6000,satin=3500,tail=1600,lens=1600,drl=900,glass=3000)
    for m,l in K.items():
        top=sum(len(i)//3 for *_,i,_ in l); oran=min(1.,but.get(m,3000)/top)
        for P,N,I,nm in l:
            I,P,N=glt.compact(I,P,N); P,N,I=I0.kaynak(P,N,I)
            if len(I)<3: continue
            if oran<1 and len(I)//3>60: I2=glt.simplify(P,I,max(24,int(len(I)//3*oran)),maxe=.010 if m=='paint' else .03); I,P,N=glt.compact(I2,P,N)
            I=np.asarray(I)
            for on in (1,0):   # ön parça: z>za; arka kopya: z<zb, bir aks geriye
                q=P*[1,1,1 if on else -1]; n=N*[1,1,1 if on else -1]; J=I if on else I.reshape(-1,3)[:,::-1].reshape(-1); z_=za if on else -zb
                if q[J][:,2].max()<=z_: continue
                p,n,J=I0.kes(q,n,J,z_) if q[J][:,2].min()<z_ else (q,n,J.reshape(-1,3))
                if not len(J): continue
                if not on: p=p*[1,1,-1]-[0,0,ar]; n=n*[1,1,-1]; J=J[:,::-1]
                J,p,n=glt.compact(J.reshape(-1),p,n); p=(p-[0,yk,1.82])*s+[0,.515,0]; n=n/s; n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
                ig=m in('interior','seat','screen','accent'); B.ek(m,p,n,J,False,'Interior' if ig else 'Body')
    orta=(1.82-(zr-ar)); aks=orta*s[2]; dz=aks/2; B.tasi((0,0,dz))
    return B,dict(aks=aks,teker=.455,zf_=dz,zr_=-dz)
def ironclad_yaz(kl):
    B,T=ironclad(kl); B.alt=B.dolu=None; V=govde(B); print('iron',T,V.min(0).round(2),V.max(0).round(2)); B.eye=(.38,1.62,.35); B.ex=[(.75,.45,-2.9)]
    if 'iron_son' in globals(): iron_son(B,T)
    B.p={k:[(np.asarray(P)-[0,.20,0],N,I) for P,N,I in l] for k,l in B.p.items()}; B.eye=(.38,1.42,.35); B.ex=[(.75,.25,-2.9)]   # çamurluk boşluğu kapansın diye gövde alçalır
    n=B.yaz(f'{kl}/ironclad.glb'); print('ucgen',n,'mb',round(os.path.getsize(f'{kl}/ironclad.glb')/1e6,2),'L',round(T['aks']/2.71,4))
def isik_bari(A,y,z,x,n=8,h=.030):
    """tavan önünde ince LED bar: siyah kasa, göz göz mercek"""
    A.kut('black',(0,y,z-.02),(x+.02,h+.012,.035),.012,ayna=False)
    for i in range(n): q=(i-(n-1)/2)*2*x/n; A.kut('chrome',(q,y,z+.016),(x/n*.92,h,.003),.002,ayna=False); A.kut('led',(q,y,z+.0185),(x/n*.72,h*.62,.003),.002,ayna=False)
    for s in (-1,1): A.kut('black',(s*(x+.005),y-.04,z-.03),(.012,.045,.03),.004,ayna=False)
def iron_son(A,T):
    import ek89; I=_i(); zf=govde(A)[:,2].max()
    ek89.at(A,[(-.62,.62,.98,1.14,zf-.32,zf+.1)],('paint',),.33); ek89.at(A,[(-.62,.62,1.005,1.135,zf-.32,zf+.1)],('trim',),.33)          # öndeki yazı
    ek89.at(A,[(-.85,.85,.98,1.19,-3.6,-3.30)],('paint','trim','satin'),.42); ek89.at(A,[(-.6,.7,1.17,1.26,-3.5,-3.2)],('trim',),.3); ek89.at(A,[(-1.1,-.7,1.3,2.5,1.5,2.2)],('trim','paint'),2.)   # arkadaki yazılar, anten
    # ızgara: orta çubuk ve boydan boya ışık çizgisi; üç küçük işaret ışığı
    X=np.linspace(0,.545,9); z=lambda x: zf-.040-.24*np.clip(np.abs(x)-.18,0,1)**1.55
    for a,b in zip(X[:-1],X[1:]):
        M=don('y',np.arctan2(-(z(b)-z(a)),b-a)); c=(a+b)/2; e=(b-a)/2+.004; A.kut('black',(c,1.070,(z(a)+z(b))/2-.010),(e,.046,.022),.010,M=M); A.kut('drl',(c,1.086,(z(a)+z(b))/2+.0135),(e,.0065,.003),.002,M=M); A.kut('satin',(c,1.045,(z(a)+z(b))/2+.0125),(e,.004,.003),.0015,M=M)
    for x in (-.22,-.012,.20): A.kut('amber',(x,1.223,zf-.045),(.030,.008,.006),.003,ayna=False)
    # tampon köşeleri: siyah yuva ve dikdörtgen sis farları
    A.kut('black',(.775,.735,zf-.36),(.16,.085,.05),.01,M=don('y',.42))
    for t in (-.060,.060): c=np.array([.775,.735,zf-.30])+don('y',.42)@np.array([t,0,0]); A.kut('chrome',tuple(c),(.052,.044,.012),.008,M=don('y',.42)); A.kut('led',tuple(c+don('y',.42)@np.array([0,0,.012])),(.038,.030,.004),.004,M=don('y',.42))
    # arka kapak: siyah şerit, ince stop çizgisi, plaka
    K=__import__('yama').Ortu(A,I.yuz,.72,1.01,1.20,-1,pay=.004,maks=2,yum=2); K.serit('black',[(0,1.115),(.70,1.115)],.060,.000,.012); K.serit('tail',[(0,1.115),(.69,1.115)],.0085,.010,.006)
    arka.plaka(A,.665,I.PLAKA.get('ironclad','34 FS 855'),z=float(govde(A)[:,2].min())+.02)
    # tavan ışık barı ve kasa üstü çelik kemer
    zt=[z for z in np.linspace(1.2,.2,21) if I.tavan(A,.35,z)>1.78]; zt=max(zt); isik_bari(A,I.tavan(A,.35,zt-.05)+.062,zt-.02,.52,8)
    yb=1.36
    for s,(z0,z1) in enumerate(((-.98,-1.02),)):
        for a,b in (((.80,yb,z0-.30),(.70,1.80,z0+.10)),((.70,1.80,z0+.10),(0,1.82,z0+.10)),((.80,yb,z0-1.05),(.70,1.78,z0+.06)),((.80,yb,z0+.02),(.72,1.70,z0+.08))): A.sil('black',a,b,.032,n=14)
    for x in (.20,.46): A.kut('black',(x,1.885,-.90),(.085,.045,.03),.012); A.kut('led',(x,1.885,-.868),(.070,.032,.003),.003)
    A.sil('trim',(0,1.44,-1.72),(0,1.62,-1.72),T['teker']*.96,n=40,ayna=False); A.sil('satin',(0,1.60,-1.72),(0,1.632,-1.72),T['teker']*.60,n=30,ayna=False); A.sil('black',(0,1.61,-1.72),(0,1.640,-1.72),T['teker']*.44,n=30,ayna=False)
    for i in range(6): a=i*np.pi/3; A.kut('satin',(np.cos(a)*.15,1.642,-1.72+np.sin(a)*.15),(.085,.010,.020),.006,M=don('y',-a),ayna=False)
def ayir(A,kay,hed,sec,grup='Body'):
    """kay malzemesindeki üçgenlerden sec(P,N,F)->bool olanları hed malzemesine geçirir"""
    Y=[]
    for P,N,I in A.p.get(('Body',kay),[]):
        F=np.asarray(I).reshape(-1,3); o=sec(P,N,F)
        if o.any(): i,p,n=glt.compact(F[o].reshape(-1),P,N); A.ek(hed,p,n,i,False,grup)
        if (~o).any(): i,p,n=glt.compact(F[~o].reshape(-1),P,N); Y.append((p,n,i))
    A.p[('Body',kay)]=Y
def _birles(n,E):
    l=np.arange(n)
    while True:
        m=np.minimum(l[E[:,0]],l[E[:,1]]); y=l.copy(); np.minimum.at(y,l[E[:,0]],m); np.minimum.at(y,l[E[:,1]],m); y=np.minimum(y,y[l])
        while (y[y]!=y).any(): y=y[y]
        if (y==l).all(): return l
        l=y
def yamalar(P,F,aci=32):
    """keskin kenarlarla ayrılan düzgün yüzey parçaları"""
    _,g=np.unique(np.round(P/3e-4).astype(np.int64),axis=0,return_inverse=True); g=g.reshape(-1)[F]; f=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); al=np.linalg.norm(f,axis=1); f=f/(al[:,None]+1e-15)
    e=np.concatenate([np.sort(g[:,[k,(k+1)%3]],1) for k in range(3)]); t=np.tile(np.arange(len(F)),3); o=np.lexsort((e[:,1],e[:,0])); e,t=e[o],t[o]; k=np.flatnonzero((e[1:]==e[:-1]).all(1)); E=np.c_[t[k],t[k+1]]; E=E[(f[E[:,0]]*f[E[:,1]]).sum(1)>np.cos(np.radians(aci))]; return _birles(len(F),E) if len(E) else np.arange(len(F)),al/2
def kuytu(A,esik=.24,amax=1.6,kay='paint',hed='black',ek=None,aci=32,saydam=('glass','clear')):
    """dışarıdan zor görünen boyalı iç yüzeyler (hava kanalı, ızgara arkası) siyah olur; sınır keskin kenarlardan geçer"""
    import sahne; S=sahne.Scene(); mid=S.mat(dict(col=[.5,.5,.5,1],rough=.9,metal=0.,two=True))
    for (g,m),l in A.p.items():
        if m in saydam or g.startswith('Wing'): continue
        for P,N,I in l: S.add(P,N,np.zeros((len(P),2)),I,mid)
    def sec(P,N,F):
        c=P[F].mean(1); n=N[F].mean(1); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9; a=S.bake(c+n*.006,n,spp=64,mode='ao',amax=amax)[:,0]; y,al=yamalar(P,F,aci); al=al+1e-9; T=np.bincount(y,al,minlength=len(F)); a=(np.bincount(y,a*al,minlength=len(F))/np.maximum(T,1e-9))[y]; o=a<esik
        return o&ek(c,n) if ek else o
    ayir(A,kay,hed,sec)
def cam_alti(A,mat='interior',pay=.03,sinir=None):
    """camın altında kalan boyalı yüzeyler iç mekân rengine döner"""
    def sec(P,N,F):
        c=P[F].mean(1); X,_,o=dok(A,'y',c[:,[0,2]],('glass',)); r=o&(X[:,1]>c[:,1]+pay); return r&sinir(c) if sinir else r
    ayir(A,'paint',mat,sec,'Interior')
def oy(A,mat,cok,sart):
    """üstten bakışta (x,z) dışbükey çokgenin içindeki yüzeyi düzgün kenarla keser (iki yanda); sart(merkezler) hangi yüzeylere dokunulacağını söyler"""
    q=np.asarray(cok,float); al=np.roll(q,-1,0)-q; yon=np.sign((al[:,0]*np.roll(al,-1,0)[:,1]-al[:,1]*np.roll(al,-1,0)[:,0]).sum()); cik=[]
    for P,N,I in A.p.pop(('Body',mat)):
        T=np.asarray(I).reshape(-1,3); c=P[T].mean(1); f=sart(c); 
        if (~f).any(): J,p,n=glt.compact(T[~f].reshape(-1),P,N); cik.append((p,n,J))
        for sg in (1,-1):
            t=T[f&(np.sign(c[:,0])==sg)]
            if not len(t): continue
            J,p,n=glt.compact(t.reshape(-1),P,N); p=p*[sg,1,1]; n=n*[sg,1,1]; J=np.asarray(J).reshape(-1,3)
            for k in range(len(q)):
                e=al[k]/np.linalg.norm(al[k]); m=np.array([e[1],-e[0]])*yon      # dışarı bakan dikme (x,z)
                R=np.array([[e[0],0,e[1]],[0,1,0],[m[0],0,m[1]]]); d=m@q[k]
                if not len(J): break
                a=_i().kes(p@R.T,n@R.T,J,d); 
                if len(a[2]): J2,p2,n2=glt.compact(np.asarray(a[2]).reshape(-1),a[0]@R*[sg,1,1],a[1]@R*[sg,1,1]); cik.append((p2,n2,J2))
                F=np.array([1,1,-1.]); b=_i().kes((p@R.T)*F,(n@R.T)*F,J[:,::-1],-d); p,n,J=(b[0]*F)@R,(b[1]*F)@R,np.asarray(b[2]).reshape(-1,3)[:,::-1]
    A.p[('Body',mat)]=cik
def kapat(A,cok,mat='black',ust=.003,cok_=.030,adim=.012,dilim=.062,mats=('paint','black')):
    """üstten bakışta (x,z) çokgeninin içini yan yana kanatlı panelle kapatır; kenar yüksekliği çevredeki yüzeyden gelir (iki yanda)"""
    from sdf import poli,yuvar
    q=yuvar(cok,.03,4); X=np.arange(q[:,0].min()-adim,q[:,0].max()+2*adim,adim); Z=np.arange(q[:,1].min()-adim,q[:,1].max()+2*adim,adim); gx,gz=np.meshgrid(X,Z,indexing='ij'); d=poli(gx.ravel(),gz.ravel(),q).reshape(gx.shape); ic=d<0
    m=np.stack([q,np.roll(q,-1,0)],1); B=np.concatenate([m[:,0]+(m[:,1]-m[:,0])*t for t in np.linspace(0,1,4)[:-1]]); S,_,o=dok(A,'y',B,mats); B=B[o]; y=S[o,1]; o=np.abs(y-np.median(y))<.16; B=B[o]; y=y[o]; w=1/(((gx[...,None]-B[:,0])**2+(gz[...,None]-B[:,1])**2)+2e-5)**1.5; h=(w*y).sum(-1)/w.sum(-1)
    g=np.clip(-d/.030,0,1); g=g*g*(3-2*g); f=(gz-Z[0])/dilim; h=h+ust-g*(cok_*(f-np.floor(f))+.006); P=np.stack([gx,h,gz],-1); n0,n1=gx.shape; I=[]; k=lambda i,j:i*n1+j
    for i in range(n0-1):
        for j in range(n1-1):
            if (d[i:i+2,j:j+2]<adim*.75).all(): I+=[k(i,j),k(i,j+1),k(i+1,j),k(i+1,j),k(i,j+1),k(i+1,j+1)]
    P=P.reshape(-1,3); I=np.array(I); c,p=glt.compact(I,P)[:2]; p,n,c=_i().puruzsuz(p,c,34); f=np.cross(p[c.reshape(-1,3)[:,1]]-p[c.reshape(-1,3)[:,0]],p[c.reshape(-1,3)[:,2]]-p[c.reshape(-1,3)[:,0]])[:,1].sum()
    if f<0: c=c.reshape(-1,3)[:,::-1].reshape(-1); n=-n
    A.ek(mat,p,n,c,True)
def fr1(A,T):
    Y=[]          # camın kaputa inen ucu dolu siyah panel
    for P,N,I in A.p.pop(('Body','glass')):
        for sg in (1,-1):
            p,n,J=_i().kes(P*[1,1,sg],N*[1,1,sg],np.asarray(I).reshape(-1,3)[:,::sg],sg*1.28); p=p*[1,1,sg]; n=n*[1,1,sg]; J=np.asarray(J)[:,::sg]
            if len(J): J,p,n=glt.compact(J.reshape(-1),p,n); A.ek('black' if sg>0 else 'glass',p,n,J,False)
    cam_alti(A,sinir=lambda c:(c[:,2]>-1.2)&(np.abs(c[:,0])<.72)); kuytu(A,.46,ek=lambda c,n:(np.abs(c[:,2])<2.6))
    ayir(A,'paint','interior',lambda P,N,F: (np.abs(P[F].mean(1)[:,0])<.60)&(P[F].mean(1)[:,1]<.80)&(P[F].mean(1)[:,1]>.25)&(np.abs(P[F].mean(1)[:,2])<.85),'Interior')
    kn=[(.700,1.085),(.752,1.12),(.788,1.24),(.788,1.42),(.752,1.51),(.680,1.545),(.560,1.545),(.560,1.085)]   # çamurluk içindeki tırtıklı boşluk düzgün kesilir, altına siyah kanatlı panel konur
    kapat(A,[(.73,1.02),(.80,1.20),(.80,1.46),(.74,1.58),(.56,1.60),(.56,1.02)],ust=-.045); oy(A,'paint',kn,lambda c:(c[:,1]>.42)&(np.abs(c[:,0])>.45)&(np.abs(c[:,0])<.95)&(c[:,2]>.9)&(c[:,2]<1.8))
    ic_mekan(A,yer=.06,on=-.10,x=.31,bel=.60,on_z=.56,gen=.50,cift=False,renk='seat')
