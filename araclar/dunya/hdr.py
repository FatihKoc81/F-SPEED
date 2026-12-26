import numpy as np
def oku(p):
    d=open(p,'rb').read(); i=d.index(b'\n\n')+2; j=d.index(b'\n',i); a=d[i:j].split(); H,W=int(a[1]),int(a[3]); p=j+1; o=np.zeros((H,W,4),np.uint8); b=np.frombuffer(d,np.uint8)
    for y in range(H):
        assert b[p]==2 and b[p+1]==2; p+=4
        for c in range(4):
            x=0
            while x<W:
                n=int(b[p]); p+=1
                if n>128: n-=128; o[y,x:x+n,c]=b[p]; p+=1
                else: o[y,x:x+n,c]=b[p:p+n]; p+=n
                x+=n
    e=o[...,3].astype(np.int32); return (o[...,:3].astype(np.float32)+.5)*np.ldexp(1.,e-136)[...,None]*(e>0)[...,None]
def aces(c): c=c*.6; return np.clip((c*(2.51*c+.03))/(c*(2.43*c+.59)+.14),0,1)
def srgb(c): c=np.clip(c,0,1); return np.where(c<.0031308,c*12.92,1.055*c**(1/2.4)-.055)
