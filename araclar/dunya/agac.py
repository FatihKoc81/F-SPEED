"""Ağaç üretici: gerçek ağaç taramalarından dal kartı atlası + kart ağaçlar + uzak kart atlası. Çıktı: /home/user/w/uret/agac/"""
import sys,os; sys.path.insert(0,'/home/user/w/mod')
import kart as K,hdr,glt,numpy as np
from PIL import Image,ImageFilter
C='/home/user/w/uret/agac/'; os.makedirs(C,exist_ok=True)
def renk(r,kaz=1.,ton=(1,1,1),hedef=None):
    """aydınlık küçük farkı renge göm, siyah zeminli yaprak dokularını ayıkla"""
    c=r[...,:3]*np.array(ton)*kaz; c=c*(.62+.38*np.clip(r[...,5:6],0,1)); return c
def tasir(c,a,n=24):
    """saydam yerlere komşu rengi yay (kenarda koyu saçak olmasın)"""
    w=(a>.35).astype(np.float32)[...,None]; q=c*w
    out=q.copy(); ww=w.copy(); s=1
    while s<=n:
        for ax in (0,1):
            for d in (-s,s): out+=np.roll(q,d,ax)*.5; ww+=np.roll(w,d,ax)*.5
        q=out/np.maximum(ww,1e-6); m=(ww>1e-6).astype(np.float32); q=np.where(w>0,c,q)*m; w=np.maximum(w,m*(1 if s>1 else 1)); out=q*w; ww=w.copy(); s*=2
    return q
def yaz(c,a,ad):
    x=np.concatenate([hdr.srgb(tasir(c,a)),a[...,None]],-1); Image.fromarray((np.clip(x,0,1)*255+.5).astype(np.uint8)).save(C+ad)
def yaprak_atlasi():
    rng=np.random.default_rng(5); R=[]
    def dis(ad,r,n,kaz,ton,s):
        src,_=K.kaynak(ad); lf=[x for x in src if 'leaves' in x[4]][0][0].mean(1); lo,hi=lf.min(0),lf.max(0); ce=(lo+hi)/2; ce[1]=lo[1]+(hi[1]-lo[1])*.35; rg=np.random.default_rng(s); out=[]
        for i in range(60):
            d=lf[rg.integers(len(lf),size=300)]; o=(d-ce)/((hi-lo)/2); k=d[np.argmax(np.linalg.norm(o,axis=1)+rg.random(300)*.8)]; y=k-ce; l=np.linalg.norm(y); y/=l; c=k-y*r*.75
            t=np.cross(y,rg.normal(size=3)); im=K.kart(ad,c,r,t,ust=y,px=512,SS=2,yalniz=None); a=im[...,7]; yy,xx=np.mgrid[0:512,0:512]; q=np.hypot(xx-256,yy-256)/256
            # kenara değen kesik dalları yumuşat; doluluk puanı
            f=np.clip((1.0-q)/.10,0,1); f=np.where(yy>330,1,f)*1.; im[...,7]=a*np.clip(f*1.6,0,1); d1=(im[...,7]>.5).mean(); out.append((abs(d1-.46),i,im))
        out.sort(key=lambda x:x[0]); 
        for _,_,im in out[:n]: im[...,:3]=renk(im,kaz,ton); R.append(im)
    dis('tree_small_02',.62,4,.80,(1.12,.92,.62),1); dis('island_tree_01',.85,4,1.02,(.80,1.0,.95),2)
    A=np.zeros((1024,2048,8),np.float32)
    for i,im in enumerate(R): A[(i//4)*512:(i//4+1)*512,(i%4)*512:(i%4+1)*512]=im
    yaz(A[...,:3],A[...,7],'yaprak.png'); np.save('/tmp/yaprak.npy',A)
def cam_atlasi():
    A=np.zeros((2048,2048,4),np.float32); x=0; bil=[]
    for ad,w,h in (('fir_tree_01_a',356,1024),('fir_tree_01_b',326,1024)):
        src,tex=K.kaynak('fir_tree_01',ad); V=np.concatenate([s[0].reshape(-1,3)[::17] for s in src]); lo,hi=V.min(0),V.max(0); gov=[s for s in src if 'trunk' in s[4]][0][0].reshape(-1,3); c=np.array([np.median(gov[:,0]),0,np.median(gov[:,2])]); H=hi[1]+.15; R=max(np.abs(V[:,[0,2]]-c[[0,2]]).max(0))*1.02; Rw=H*w/h/2
        for k in range(3):
            an=k*np.pi/3; M=K.baz((np.sin(an),0,np.cos(an))); tr=[]
            for P,N,U,t,mn in src:
                p=(P-c)@M.T; p[...,0]=(p[...,0]/Rw*.5+.5)*w; p[...,1]=(1-p[...,1]/H)*h; q=(p[...,0].max(1)>0)&(p[...,0].min(1)<w); tr.append((p[q].astype(np.float32),(N[q]@M.T).astype(np.float32),U[q],np.ones((q.sum(),3),np.float32),t,(1,1,1)))
            im=K.ras(tr,tex,w,h,2); A[:h,x:x+w,:3]=renk(im,1.15,(.62,.80,.62)); A[:h,x:x+w,3]=im[...,7]; bil.append((ad,'yan',k,x,0,w,h,float(Rw),float(H))); x+=w
        # katlar: yukarıdan bakış, 4 dilim
        ys=np.linspace(H*.30,H*.93,5)
        for k in range(4):
            tr=[]; r=.1
            for P,N,U,t,mn in src:
                ym=P[...,1].mean(1); q=(ym>ys[k])&(ym<=ys[k]+1.3); r=max(r,np.percentile(np.abs(P[q][...,[0,2]]-c[[0,2]]).max((1,2)),99.5) if q.any() else 0)
            for P,N,U,t,mn in src:
                ym=P[...,1].mean(1); q=(ym>ys[k])&(ym<=ys[k]+1.3); p=P[q]-c; p=np.stack([(p[...,0]/r*.5+.5)*512,(p[...,2]/r*.5+.5)*512,p[...,1]],-1); n=N[q][...,[0,2,1]]; tr.append((p.astype(np.float32),n.astype(np.float32),U[q],np.ones((q.sum(),3),np.float32),t,(1,1,1)))
            im=K.ras(tr,tex,512,512,2); X=k*512; Y=1024+(0 if ad[-1]=='a' else 512); A[Y:Y+512,X:X+512,:3]=renk(im,1.15,(.62,.80,.62)); A[Y:Y+512,X:X+512,3]=im[...,7]; bil.append((ad,'kat',k,X,Y,512,512,float(r),float(ys[k])))
        K._K.clear()
    yaz(A[...,:3],A[...,3],'cam.png'); import json; json.dump(bil,open(C+'cam.json','w'))
if __name__=='__main__':
    {'y':yaprak_atlasi,'c':cam_atlasi}[sys.argv[1]]()
