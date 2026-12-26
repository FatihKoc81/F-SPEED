"""Yerel ön izleme: python3 bakis.py koru cikti.jpg idx[,yan,yuk,bakış] ..."""
import sys,json,base64,pickle; sys.path.insert(0,'/home/user/w/mod')
import numpy as np,sahne,glt,hdr
from PIL import Image
D='/home/claude/f-speed/godot/assets/dunya/'; AG='/home/user/w/uret/agac/'
def ac(j,k,b=3): a=np.frombuffer(base64.b64decode(j[k]),np.float32); return a.reshape(-1,b) if b>1 else a
def main(ad,cik,yer,size=(960,440),spp=20):
    j=json.load(open(D+ad+'.json')); P=ac(j,'P');T=ac(j,'T');R=ac(j,'R');A=ac(j,'agac',6); g=glt.G(D+ad+'.glb'); parts=g.parts(); mn=[m['name'] for m in g.mats()]; ims=[]
    M,bil=pickle.load(open(AG+'model.pkl','rb')); I=lambda f: Image.open(f).convert('RGBA')
    tx=dict(yaprak=I(AG+'yaprak.png'),cam=I(AG+'cam.png'),uzak=I(AG+'uzak.png'),asfalt=I(D+'asfalt.jpg'),cim=I(D+'cim.jpg'),pano=I(D+'pano.jpg'),seyirci=I(D+'seyirci.png'),lastik=I(D+'lastik.jpg'))
    for q in yer:
        z=[float(x) for x in q.split(',')]; i=int(z[0])%len(P); yan=z[1] if len(z)>1 else 0; yuk=z[2] if len(z)>2 else 1.9; don=np.radians(z[3]) if len(z)>3 else 0; e=P[i]+R[i]*yan+[0,yuk,0]; f=T[(i+4)%len(P)]*np.cos(don)+R[i]*np.sin(don)
        S=sahne.Scene(); S.sky=((.22,.40,.85),(.75,.85,1.0),(.15,.17,.12)); gu=np.array(j['gunes']);gu/=np.linalg.norm(gu); S.sun(-gu,(4.2,3.9,3.5),.01)
        m=dict(yol=S.mat(dict(col=[3.2,3.4,3.7,1],rough=.7,metal=0,alb=tx['asfalt'])),kenar=S.mat(dict(col=[.9,1,.8,1],rough=1,metal=0,alb=tx['cim'])),arazi=S.mat(dict(col=[.8,.9,.7,1],rough=1,metal=0,alb=tx['cim'])),bordur=S.mat(dict(col=[.6,.1,.1,1],rough=.6,metal=0)),pano=S.mat(dict(col=[1,1,1,1],rough=.5,metal=0,alb=tx['pano'])),seyirci=S.mat(dict(col=[1,1,1,1],rough=1,metal=0,alb=tx['seyirci'],mode='MASK',two=True)),lastik=S.mat(dict(col=[.8,.3,.3,1],rough=.8,metal=0,alb=tx['lastik'])),celik=S.mat(dict(col=[.45,.46,.48,1],rough=.45,metal=.6,two=True)),beton=S.mat(dict(col=[.5,.5,.48,1],rough=.9,metal=0)),cam_bina=S.mat(dict(col=[.03,.04,.05,1],rough=.08,metal=0)),renk=S.mat(dict(col=[.4,.41,.42,1],rough=.5,metal=0)),bayrak=S.mat(dict(col=[.6,.05,.05,1],rough=.8,metal=0,two=True)),yaprak=S.mat(dict(col=[1,1,1,1],rough=.9,metal=0,alb=tx['yaprak'],mode='MASK',two=True)),cam=S.mat(dict(col=[1,1,1,1],rough=.9,metal=0,alb=tx['cam'],mode='MASK',two=True)),kabuk=S.mat(dict(col=[.12,.09,.06,1],rough=1,metal=0)),uzak=S.mat(dict(col=[1,1,1,1],rough=1,metal=0,alb=tx['uzak'],mode='MASK',two=True)))
        for nm,mi,PP,N,U,II,_,_ in parts:
            k=mn[mi]
            if k in ('iz','tel','uzak'): continue
            if ad=='daglar' and k in('arazi','kenar'): k='kuru'
            if ad in ('merkez','liman') and k in('arazi','kenar'): k='zem'
            if k not in m: m[k]=S.mat(dict(col=[.8,.7,.5,1] if k=='kuru' else [1,1,1,1],rough=1,metal=0,alb=I(D+({'kuru':'kuru.jpg','levha':'levha.jpg','sac':'konteyner.jpg','konteyner':'konteyner.jpg','apron':'asfalt.jpg'}.get(k) or (k+'.jpg' if k[:5]=='cephe' else 'kaldirim.jpg'))))) if k not in ('su','cambina') else S.mat(dict(col=[.03,.12,.16,1] if k=='su' else [.05,.07,.09,1],rough=.08,metal=.3))
            c=PP.mean(0); d=c-e
            if np.linalg.norm(d)>900 or (np.dot(d,f)<-150): continue
            S.add(PP,N,U/(4 if k in('yol',) else 2.5) if k in ('yol','kenar','arazi') else U,II,m[k])
        d=A[:,:3]-e; dist=np.linalg.norm(d,axis=1); on=(d@f)>-10; yk=np.where(on&(dist<140))[0]; uz=np.where(on&(dist>=140)&(dist<900))[0]; ad_=list(M)
        from agacmodel import uzak_ag
        for grp,kume in ((0,yk),(1,uz)):
            for t in range(6):
                s=kume[A[kume,5]==t]
                if not len(s): continue
                for (_,mt),PP,N,U,II,C in (M[ad_[t]] if not grp else uzak_ag(*bil[ad_[t]])).al():
                    c_,s_=np.cos(A[s,3])[:,None],np.sin(A[s,3])[:,None]; X=np.stack([(PP[None,:,0]*c_+PP[None,:,2]*s_)*A[s,4:5]+A[s,0:1],PP[None,:,1]*A[s,4:5]+A[s,1:2],(-PP[None,:,0]*s_+PP[None,:,2]*c_)*A[s,4:5]+A[s,2:3]],-1); n=len(PP); S.add(X.reshape(-1,3),np.tile(N,(len(s),1)),np.tile(U,(len(s),1)),(II[None]+np.arange(len(s))[:,None]*n).reshape(-1),m[mt])
        ims.append(S.render(e,e+f*10+np.array([0,-.6,0]),fov=48,size=size,spp=spp,bounces=2,exposure=1.15))
    W=Image.new('RGB',(size[0]*2,size[1]*((len(ims)+1)//2)))
    for k,im in enumerate(ims): W.paste(im,((k%2)*size[0],(k//2)*size[1]))
    W.save(cik)
if __name__=='__main__': main(sys.argv[1],sys.argv[2],sys.argv[3:])
