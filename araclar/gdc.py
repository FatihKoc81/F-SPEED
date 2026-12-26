#!/usr/bin/env python3
# Godot .gdc (ikili jeton) -> .gd kaynak geri çevirici. 4.3 (100) ve 4.5+ (101) biçimleri.
import ctypes,struct,sys,os
Z=ctypes.CDLL('libzstd.so.1'); Z.ZSTD_decompress.restype=ctypes.c_size_t
Z.ZSTD_decompress.argtypes=[ctypes.c_void_p,ctypes.c_size_t,ctypes.c_char_p,ctypes.c_size_t]
def unz(d,n):
    o=ctypes.create_string_buffer(n); r=Z.ZSTD_decompress(o,n,d,len(d)); assert r==n,(r,n); return o.raw
T0="""Empty Annotation Identifier Literal < <= > >= == != and or not && || ! & | ~ ^ << >> + - * ** / % = += -= *= **= /= %= <<= >>= &= |= ^= if elif else for while break continue pass return match when as assert await breakpoint class class_name const enum extends func in is namespace preload self signal static super trait var void yield [ ] { } ( ) , ; . ..""".split()
T1=""": $ -> _ Newline Indent Dedent PI TAU INF NAN VCS ` ? Error EOF""".split()
KW=set("and or not if elif else for while break continue pass return match when as assert await breakpoint class class_name const enum extends func in is namespace preload self signal static super trait var void yield".split())
BIN=set("< <= > >= == != and or && || & | ^ << >> * ** / % = += -= *= **= /= %= <<= >>= &= |= ^= as in is ->".split())
class V:
    def __init__(s,b): s.b=b; s.p=0
    def u(s,f):
        r=struct.unpack_from('<'+f,s.b,s.p); s.p+=struct.calcsize('<'+f); return r[0] if len(r)==1 else r
    def st(s):
        n=s.u('I'); r=s.b[s.p:s.p+n].decode(); s.p+=(n+3)&~3; return r
    def var(s):
        h=s.u('I'); t=h&0xff; f=h>>16&1
        if t==0: return ('nil',None)
        if t==1: return ('bool',bool(s.u('I')))
        if t==2: return ('int',s.u('q') if f else s.u('i'))
        if t==3: return ('float',s.u('d') if f else s.u('f'))
        if t==4: return ('str',s.st())
        if t==21: return ('sname',s.st())
        if t==22:
            n=s.u('I'); assert n&0x80000000; nc=n&0x7fffffff; sc=s.u('I'); fl=s.u('I')
            a=[s.st() for _ in range(nc)]; b=[s.st() for _ in range(sc)]
            return ('npath',('/' if fl&1 else '')+'/'.join(a)+''.join(':'+x for x in b))
        raise Exception(f'var {t} at {s.p}')
def load(path):
    d=open(path,'rb').read(); assert d[:4]==b'GDSC'; ver,n=struct.unpack_from('<II',d,4)
    c=unz(d[12:],n) if n else d[12:]
    v=V(c); T=T0+(['...'] if ver>=101 else [])+T1
    if ver==100: ic,cc,lc,_,tc=v.u('5I')
    else: ic,cc,lc,tc=v.u('4I')
    ids=[]
    for _ in range(ic):
        n=v.u('I'); ids.append(bytes(x^0xb6 for x in c[v.p:v.p+4*n]).decode('utf-32-le')); v.p+=4*n
    cs=[v.var() for _ in range(cc)]
    lines=dict(v.u('II') for _ in range(lc)); cols=dict(v.u('II') for _ in range(lc))
    toks=[]
    for i in range(tc):
        if c[v.p]&0x80:
            x=v.u('I'); ln=v.u('I'); t=x&0x7f; ix=x>>8
        else: t=c[v.p]; v.p+=1; ln=v.u('I'); ix=None
        t=T[t]
        val=None
        if t in('Identifier','Annotation'): val=ids[ix]
        elif t=='Literal': val=cs[ix]
        toks.append((t,val,ln))
    assert v.p==len(c),(v.p,len(c))
    return ver,ids,cs,lines,cols,toks
def esc(s):
    o=''
    for ch in s:
        if ch=='\\': o+='\\\\'
        elif ch=='"': o+='\\"'
        elif ch=='\n': o+='\\n'
        elif ch=='\t': o+='\\t'
        elif ch=='\r': o+='\\r'
        elif ord(ch)<32: o+='\\u%04x'%ord(ch)
        else: o+=ch
    return '"'+o+'"'
def lit(v):
    k,x=v
    if k=='nil': return 'null'
    if k=='bool': return 'true' if x else 'false'
    if k=='int': return str(x)
    if k=='float':
        r=repr(x)
        return r
    if k=='str': return esc(x)
    if k=='sname': return '&'+esc(x)
    if k=='npath': return '^'+esc(x)
def text(t,v):
    if t=='Identifier': return v
    if t=='Annotation': return v if v.startswith('@') else '@'+v
    if t=='Literal': return lit(v)
    return t
def decompile(path,tab=4):
    ver,ids,cs,lines,cols,toks=load(path)
    if any((c-1)%4 for c in cols.values()): tab=1
    out=[]; cur=''; ln=1; prev=None; pp=None; depth=[]
    ops=set(BIN)|{',',':','(','[','{','return','if','elif','while','not','~','!','+','-','->','=','assert','await','else','match','when','and','or','in',';'}
    unary=False
    if toks and toks[0][2]>1: out+=['']*(toks[0][2]-1); ln=toks[0][2]
    for i,(t,v,l) in enumerate(toks):
        s=text(t,v)
        if l>ln or (i in lines):
            if i not in lines and i>0: cur+=' \\'
            out.append(cur); out+=['']*(l-ln-1); ln=l
            c=cols.get(i,1)-1; cur='\t'*(c//tab)+' '*(c%tab)
            sp=False; start=True
        else: start=(i==0); sp=True
        pt=prev[0] if prev else None
        un=False
        if t in('-','+','~','!') or t=='not':
            un = start or pt is None or pt in ops or pt in BIN
        if not start:
            if t in(',',')',']','.',';','}') and not(t=='}'and False): sp=False
            if t==':': sp=False
            if pt in('(','[','.','~','!','$','{'): sp=False
            if t=='(' : sp = pt in ops or pt in BIN or pt in('return','in',)
            if t=='(' and pt in('Identifier','preload','super','func','assert',')',']','Annotation','Literal'): sp=False
            if t=='[' : sp = not(pt in('Identifier','Literal',')',']','self','}')) and pt not in('(','[','{','.')
            if pt in('(','[','{','.'): sp=False
            if unary: sp = (pt=='not')
            if t=='=' and pt==':': sp=False    # :=
            if pt==':' and t!='=' and depth and depth[-1]=='[' : sp=True
            if t==':' and i+1<len(toks) and toks[i+1][0]=='=' and toks[i+1][2]==l: sp=True
            if t=='...' : sp=pt==','
            if pt=='...': sp=False
            if pt=='.' : sp=False
            if t=='.' : sp=False
        cur+=(' ' if sp and not start else '')+s
        if t in '([{': depth.append(t)
        if t in ')]}' and depth: depth.pop()
        ln=l+(0); prev=(t,v); unary=un
        # çok satırlı metin sabiti
    out.append(cur)
    return '\n'.join(x.rstrip() for x in out)+'\n'
if __name__=='__main__':
    for p in sys.argv[2:]:
        s=decompile(p); o=os.path.join(sys.argv[1],os.path.basename(p)[:-1]); os.makedirs(sys.argv[1],exist_ok=True)
        open(o,'w').write(s)
