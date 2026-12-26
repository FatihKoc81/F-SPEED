# Dışa aktarılan paketi (zip) APK parmak iziyle karşılaştırır: kullanım denetle.py paket.zip dogrulama/9.1.0.json
import sys,json,zipfile,hashlib,tempfile,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import gdc
z=zipfile.ZipFile(sys.argv[1]); ref=json.load(open(sys.argv[2])); got={}
ad=lambda k: k.split('-',1)[1] if '/exported/' in k else k
for n in z.namelist():
    b=z.read(n)
    if n.endswith('.gdc'):
        with tempfile.NamedTemporaryFile(delete=False) as t: t.write(b)
        v,ids,cs,l,c,tk=gdc.load(t.name); os.unlink(t.name)
        h=hashlib.sha256(repr([(a,x) for a,x,_ in tk]).encode()).hexdigest()
    else: h=hashlib.sha256(b).hexdigest()
    got[n]=h
def grup(k):
    e=k.rsplit('.',1)[-1]; return e
ok={};bad=[];miss=[]
for k,h in ref.items():
    if k in got:
        if got[k]==h: ok[grup(k)]=ok.get(grup(k),0)+1
        else: bad.append(k)
    else: miss.append(k)
print('AYNI',ok); print('FARKLI',len(bad)); [print('  ',x) for x in sorted(bad)]; print('EKSİK',len(miss)); [print('  ',x) for x in sorted(miss)]
print('FAZLA',[x for x in got if x not in ref and not x.endswith(('.remap',))][:40])
