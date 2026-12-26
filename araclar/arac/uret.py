"""Oyunun araç gövdelerini üretir: python3 uret.py <ad> <klasör>. Aks ve teker yüksekliği oyunun düzenine taşınır
(ön aks 1,38 L, arka -1,33 L, teker merkezi gövdede y=0,30); cars.gd için ölçüleri yazar."""
import sys,json
import suv,binek,hiper,elektrik,arka
from suv import np
dis=dict(trailforge=1.035,ironclad=1.115,goliath=1.115)
def uret(ad,kl):
    f=next(getattr(m,ad) for m in (elektrik,hiper,binek,suv) if hasattr(m,ad)); A,T=f(); arka.uygula(ad,A,T); L=T['aks']/2.71; A.tasi((0,.30-T['teker'],T.get('kay',.025*L))); n=A.yaz(f'{kl}/{ad}.glb')
    hw=dis.get(ad,T['w']+(T['genis'][0] if T.get('genis') else 0)); print(json.dumps(dict(ad=ad,L=round(L,4),W=round((hw-.145)/.93,3),ws=round(T['teker']/.35,3),boy=round(T['zf']-T['zr'],2),ucgen=n)))
if __name__=='__main__':
    for a in sys.argv[1].split(','): uret(a,sys.argv[2])
