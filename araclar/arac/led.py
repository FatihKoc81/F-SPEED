"""Hazır dört gövde (MERIDIAN, VANGUARD, STORMLINE, AERION): far kapağı saydam olur, içindeki lambalar görünür; ince LED gündüz çizgisi eklenir.
python3 led.py <model.glb> ...   (dosyanın üstüne; normal.py ve ao.py'den önce)"""
import sys, os, numpy as np, glt
from ek90 import hat
# [(x,y) önden görünüş yolu], yarı genişlik
LED={'meridian':[([(.425,.598),(.52,.603),(.655,.618),(.755,.640),(.832,.700),(.838,.742)],.0050)],
 'vanguard':[([(.475,.592),(.56,.590),(.66,.598),(.735,.610),(.790,.640),(.812,.685),(.800,.728)],.0052)],
 'stormline':[([(.535,.478),(.60,.480),(.66,.492),(.705,.497),(.742,.493),(.768,.478),(.776,.455),(.766,.420),(.745,.380)],.0050)],
 'aerion':[]}
class Y:
    def __init__(s): s.p={}
    def ek(s,mat,P,N,I,ayna=True,grup='Body'):
        P=np.asarray(P,float);N=np.asarray(N,float);I=np.asarray(I).reshape(-1)
        if ayna: m=np.array([-1,1,1]); n=len(P); P,N,I=np.concatenate([P,P*m]),np.concatenate([N,N*m]),np.concatenate([I,I.reshape(-1,3)[:,::-1].reshape(-1)+n])
        s.p.setdefault((grup,mat),[]).append((P,N,I))
def yaz(yol):
    ad=os.path.basename(yol)[:-4]; g=glt.G(yol); ms=g.mats(); mn=[m['name'] for m in ms]; w=glt.W(); G={}; A=Y()
    for nm,mi,P,N,U,I,_,_ in g.parts():
        T=np.asarray(I).reshape(-1,3); k=mn[mi]
        if k=='glass':
            c=P[T].mean(1); f=(c[:,2]>1.2)&(c[:,1]<.9)&(np.abs(c[:,0])>.25)
            for m,q in (('clear',T[f]),('glass',T[~f])):
                if len(q): G.setdefault(nm,[]).append((m,P,N,U,q))
            if f.any(): A.p.setdefault(('Body','clear'),[]).append((P,N,T[f]))
        else: G.setdefault(nm,[]).append((k,P,N,U,T)); A.p.setdefault(('Body',k),[]).append((P,N,T))
    for pts,en in LED[ad]: hat(A,'drl',pts,'z',en,.0022,.018,True,('clear',),sic=.09)
    for P,N,I in A.p.get(('Body','drl'),[]): G.setdefault('Body',[]).append(('drl',P,N,np.zeros((len(P),2)),I.reshape(-1,3)))
    j=w.j; mid={}
    def mat(k):
        if k not in mid: mid[k]=len(j['materials']); j['materials'].append(dict(name=k,pbrMetallicRoughness=dict(baseColorFactor=[.5,.5,.5,1.])))
        return mid[k]
    for nm,l in G.items():
        pr=[]
        for k,P,N,U,T in l: I,p,n,u=glt.compact(T,np.asarray(P,float),np.asarray(N,float),np.asarray(U,float)); pr.append(w.prim(p,n,u,I,mat(k)))
        j['meshes'].append(dict(name=nm,primitives=pr)); j['nodes'].append(dict(name=nm,mesh=len(j['meshes'])-1)); j['scenes'][0]['nodes'].append(len(j['nodes'])-1)
    w.save(yol); return {k:sum(len(x[4]) for v in G.values() for x in v if x[0]==k) for k in mid}
if __name__=='__main__':
    for f in sys.argv[1:]: print(f,yaz(f))
