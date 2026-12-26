import sys,numpy as np
sys.path.insert(0,'/home/user/w/mod')
import sahne,glt
def studio(sc,lo,hi):
    c=(lo+hi)/2; 
    sahne.ground(sc,lo[1],size=30*max(hi-lo)/5,col=(.18,.18,.2),rough=.5)
def shot(path,out,yaw=35,pitch=12,size=(960,540),spp=24,scale=None):
    sc=sahne.Scene(); sc.glb(path); lo,hi=sc.box(); studio(sc,lo,hi); s=max(hi-lo); c=(lo+hi)/2
    sc.sky=((.55,.6,.7),(.75,.75,.78),(.3,.3,.32)); sc.sun((-.4,-.8,-.45),(2.2,2.1,2.0),.15)
    y=np.radians(yaw);p=np.radians(pitch); e=c+s*1.55*np.array([np.sin(y)*np.cos(p),np.sin(p),np.cos(y)*np.cos(p)])
    im=sc.render(e,c,fov=36,size=size,spp=spp); im.save(out); return lo,hi
if __name__=='__main__':
    g=glt.G(sys.argv[1]); t=0
    for n,m,P,N,U,I,_,_ in g.parts(): t+=len(I)//3
    print(sys.argv[1],'tri',t,shot(sys.argv[1],sys.argv[2],float(sys.argv[3]) if len(sys.argv)>3 else 35))
