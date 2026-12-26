"""Kart ağaç ağları: yakın (LOD0) ve uzak (çapraz kart). agac.glb üretir. Malzemeler: yaprak, cam, kabuk, uzak"""
import sys,json; sys.path.insert(0,'/home/user/w/mod')
import numpy as np,kart as K,hdr
from yapi import *; from PIL import Image; from agac import C,yaz
def blob_agac(tohum,h,govde,bloklar,kart_b,n_kart,kartlar):
    """bloklar: [(merkez, yarıçap xyz)]"""
    r=np.random.default_rng(tohum); G=Ag(1e9); mer=np.mean([b[0] for b in bloklar],0); R=max(np.linalg.norm(np.array(b[0])-mer)+max(b[1]) for b in bloklar)
    if govde>0:
        q=[np.array([0,-.4,0]),np.array([r.normal()*.15,h*.22,r.normal()*.15]),np.array([r.normal()*.3,h*.45,r.normal()*.3])]; rr=[govde*1.35,govde*.85,govde*.6]
        for i in range(2): G.ek('kabuk',*silindir(q[i],q[i+1],rr[i],rr[i+1],8,2,.4),C=(.55 if i else .8,.7,0,1),grup=0)
        for b in bloklar: c=np.array(b[0]); G.ek('kabuk',*silindir(q[1]+(q[2]-q[1])*r.random(),q[2]+(c-q[2])*.85,govde*.42,govde*.12,5,1,.4),C=(.4,.7,0,1),grup=0)
    for b in bloklar:
        c=np.array(b[0],float); s=np.array(b[1],float); n=max(4,int(n_kart*np.prod(s)**(2/3)/np.mean([np.prod(x[1])**(2/3) for x in bloklar])))
        for k in range(n):
            y=1-2*(k+.5)/n; a=k*2.399963+r.random()*.8; d=np.array([np.sqrt(max(0,1-y*y))*np.cos(a),y,np.sqrt(max(0,1-y*y))*np.sin(a)]); d=d+r.normal(size=3)*.18; d/=np.linalg.norm(d)
            if d[1]<-.55: d[1]*=.5; d/=np.linalg.norm(d)
            kb=kart_b*(.85+.35*r.random())*np.cbrt(np.prod(s)/np.mean([np.prod(x[1]) for x in bloklar])); p=c+d*s*.62
            up=d+np.array([0,.35,0])+r.normal(size=3)*.25; up/=np.linalg.norm(up)
            if r.random()<.62: nz=np.cross(up,r.normal(size=3))
            else: nz=d+r.normal(size=3)*.45; up=np.cross(nz,np.cross((0,1,0),nz)+1e-3)
            x=np.cross(up,nz); x/=np.linalg.norm(x); up=np.cross(nz,x); up/=np.linalg.norm(up)+1e-9
            if up[1]<0 and r.random()<.7: up=-up
            q=[p-x*kb/2-up*kb*.42,p+x*kb/2-up*kb*.42,p+x*kb/2+up*kb*.58,p-x*kb/2+up*kb*.58]; ki=kartlar[r.integers(len(kartlar))]; u0=(ki%4)/4;v0=(ki//4)/2; ay=r.random()<.5; ul,ur=(u0+.25,u0) if ay else (u0,u0+.25)
            P=np.array(q); U=[(ul,v0+.5),(ur,v0+.5),(ur,v0),(ul,v0)]; N=(P-mer)/R*.75+(P-c)/s.max()*.45+np.array([0,.25,0]); N/=np.linalg.norm(N,axis=1,keepdims=True)
            der=np.clip(np.linalg.norm((P-mer)/R,axis=1),0,1); ao=np.clip(.30+.55*der**1.5+.28*(P[:,1]-mer[1])/R,.22,1.); G.ek('yaprak',P,N,U,[0,1,2,0,2,3],C=np.stack([ao,np.full(4,.75+.5*r.random()),np.clip((P[:,1])/h,0,1),np.ones(4)],1),grup=0)
    return G
def cam_agac(ad):
    b=[x for x in json.load(open(C+'cam.json')) if x[0]==ad]; G=Ag(1e9); yan=[x for x in b if x[1]=='yan']; kat=[x for x in b if x[1]=='kat']; H=yan[0][8]; S=2048.
    for a,_,k,x,y,w,h,Rw,_h in yan:
        an=k*np.pi/3; X=np.array([np.cos(an),0,-np.sin(an)]); nb=5
        for j in range(nb):
            y0,y1=H*j/nb,H*(j+1)/nb; P=np.array([-X*Rw+[0,y0,0],X*Rw+[0,y0,0],X*Rw+[0,y1,0],-X*Rw+[0,y1,0]]); U=[(x/S,(y+h*(1-j/nb))/S),((x+w)/S,(y+h*(1-j/nb))/S),((x+w)/S,(y+h*(1-(j+1)/nb))/S),(x/S,(y+h*(1-(j+1)/nb))/S)]
            N=P*[.8/Rw,0,.8/Rw]+np.stack([np.zeros(4),.25+.35*P[:,1]/H,np.zeros(4)],1); N/=np.linalg.norm(N,axis=1,keepdims=True); G.ek('cam',P,N,U,[0,1,2,0,2,3],C=np.stack([np.clip(.45+.55*P[:,1]/H,0,1),np.ones(4),P[:,1]/H,np.ones(4)],1),grup=0)
    for a,_,k,x,y,w,h,r,yk in kat:
        for t in range(2):
            r2=r*(1-.12*t); P=[]; 
            c=np.array([0,yk+.6+t*1.3,0]); an=t*1.1; q=[(-1,-1),(1,-1),(1,1),(-1,1)]; P=np.array([c]+[c+[r2*(p*np.cos(an)-z*np.sin(an)),-.9*r2/3,r2*(p*np.sin(an)+z*np.cos(an))] for p,z in q]); U=[((x+256)/S,(y+256)/S)]+[((x+256+p*256)/S,(y+256+z*256)/S) for p,z in q]
            N=np.array([[0,1,0]]+[[p*.5,.75,z*.5] for p,z in q],float); N/=np.linalg.norm(N,axis=1,keepdims=True); G.ek('cam',P,N,U,[0,2,1,0,3,2,0,4,3,0,1,4],C=np.stack([np.clip([.5]+[.55+.4*yk/H]*4,0,1),np.ones(5),np.full(5,yk/H),np.ones(5)],1),grup=0)
    return G
TUR={ # ad: (yapıcı, kart yarı en, yükseklik)
 'mese':lambda:blob_agac(1,12,.34,[((0,8.2,0),(3.4,2.6,3.4)),((2.9,6.4,.6),(2.6,2.1,2.5)),((-2.7,6.8,-.8),(2.7,2.2,2.6)),((.4,6.2,2.9),(2.5,2.,2.5)),((-.6,6.3,-3.),(2.6,2.1,2.5)),((.3,10.4,.2),(2.3,1.8,2.3))],3.5,17,[0,1,2,3]),
 'kayin':lambda:blob_agac(2,15,.30,[((0,6.2,0),(2.5,2.4,2.5)),((.8,8.8,.5),(2.7,2.5,2.6)),((-.9,9.4,-.6),(2.6,2.5,2.6)),((.2,11.9,.1),(2.2,2.3,2.2)),((0,13.8,0),(1.4,1.6,1.4))],3.2,17,[4,5,6,7]),
 'ihlamur':lambda:blob_agac(3,8.5,.22,[((0,5.2,0),(2.6,2.2,2.6)),((1.4,4.2,1.0),(1.9,1.6,1.9)),((-1.5,4.4,-.8),(1.9,1.7,1.9)),((0,7.0,0),(1.7,1.5,1.7))],2.7,16,[0,2,5,7]),
 'cali':lambda:blob_agac(4,2.4,0,[((0,1.0,0),(1.5,1.1,1.4)),((1.2,.8,.5),(1.1,.9,1.1)),((-1.1,.7,-.4),(1.2,.8,1.1))],1.9,9,[1,3,4,6]),
 'cam_a':lambda:cam_agac('fir_tree_01_a'),'cam_b':lambda:cam_agac('fir_tree_01_b')}
def uzaklar(M):
    """uzak kart atlası 2048x1024: 6 tür × 2 bakış (üstte), renk albedo*AO"""
    ty=Image.open(C+'yaprak.png'); tc=Image.open(C+'cam.png'); kb=Image.open('/home/user/cc0/ambientcg-materials-bark/Bark012/1K-JPG/Bark012_1K-JPG_Color.jpg'); tex=[ty,tc,kb]; tid=dict(yaprak=0,cam=1,kabuk=2); A=np.zeros((1024,2048,4),np.float32); bil={}
    for j,(ad,G) in enumerate(M.items()):
        V=np.concatenate([v[1] for v in G.al()]); R=np.abs(V[:,[0,2]]).max()*1.02; H=V[:,1].max()*1.01; w,h=341,512
        for b in range(2):
            an=b*np.pi/2+.3; Mz=K.baz((np.sin(an),0,np.cos(an))); tr=[]
            for (_,m),P,N,U,I,Cc in G.al():
                T=I.reshape(-1,3); p=P@Mz.T; p[:,0]=(p[:,0]/R*.5+.5)*w; p[:,1]=(1-p[:,1]/H)*h; tr.append((p[T].astype(np.float32),(N@Mz.T)[T].astype(np.float32),U[T].astype(np.float32),Cc[T][...,0].astype(np.float32),tid[m],(1,1,1)))
            im=K.ras(tr,tex,w,h,3); X=j*w; Y=b*h; A[Y:Y+h,X:X+w,:3]=im[...,:3]*(im[...,6:7]*.85+.15); A[Y:Y+h,X:X+w,3]=im[...,7]
        bil[ad]=(j,R,H)
    yaz(A[...,:3],A[...,3],'uzak.png'); return bil
def uzak_ag(j,R,H):
    G=Ag(1e9)
    for b in range(2):
        an=b*np.pi/2+.3; X=np.array([np.cos(an),0,-np.sin(an)]); u0,u1=j*341/2048,(j+1)*341/2048; v0,v1=b*.5,(b+1)*.5; P=np.array([-X*R,X*R,X*R+[0,H,0],-X*R+[0,H,0]]); N=np.array([-X*.6+[0,.5,0],X*.6+[0,.5,0],X*.5+[0,.8,0],-X*.5+[0,.8,0]]); N/=np.linalg.norm(N,axis=1,keepdims=True); G.ek('uzak',P,N,[(u0,v1),(u1,v1),(u1,v0),(u0,v0)],[0,1,2,0,2,3],C=(1,1,0,1),grup=0)
    return G
if __name__=='__main__':
    M={k:f() for k,f in TUR.items()}; bil=uzaklar(M); json.dump(bil,open(C+'uzak.json','w')); print({k:sum(len(v[4])//3 for v in G.al()) for k,G in M.items()},bil)
    import pickle; pickle.dump((M,bil),open(C+'model.pkl','wb'))
