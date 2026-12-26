import struct,sys,os,re,glob,io
from PIL import Image
def read(p):
    d=open(p,'rb').read(); assert d[:4]==b'GST2',d[:4]
    ver,w,h,flags,mip=struct.unpack_from('<IIIIi',d,4); fmt,iw,ih,nm,f=struct.unpack_from('<IHHII',d,36)
    return d,w,h,flags,fmt,iw,ih,nm,f
def first(p):
    d,w,h,flags,fmt,iw,ih,nm,f=read(p)
    if fmt in(1,2):
        n=struct.unpack_from('<I',d,52)[0]; b=d[56:56+n]; return Image.open(io.BytesIO(b)),b,(w,h,iw,ih,fmt,f,nm)
    return None,d[52:],(w,h,iw,ih,fmt,f,nm)
if __name__=='__main__':
    root,out=sys.argv[1:3]
    for imp in sorted(glob.glob(root+'/**/*.import',recursive=True)):
        t=open(imp).read(); m=re.search(r'path="res://(.*?)"',t); rel=os.path.relpath(imp,root)[:-7]
        src=os.path.join(root,m.group(1))
        if not src.endswith('.ctex'): print('ATLA',rel,m.group(1)); continue
        im,b,info=first(src); print(rel,info,im and im.format)
        o=os.path.join(out,rel); os.makedirs(os.path.dirname(o),exist_ok=True)
        if im is None: print('  HAM'); continue
        im.load()
        e=rel.rsplit('.',1)[1]
        if e=='webp': open(o,'wb').write(b)
        elif e=='png': im.save(o)
        elif e=='jpg': im.convert('RGB').save(o,quality=96,subsampling=0)
        elif e=='svg': im.save(o+'.png')
