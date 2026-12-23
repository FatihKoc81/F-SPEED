#!/usr/bin/env python3
"""Port the d96f468 background changes into recovered F-SPEED Test 8.5.3 scripts.

The original release APK is the input, not the older main branch; all unrelated
APK entries are retained byte-for-byte. Recovered source is not the lost original
source tree. No signing material is handled by this script.
"""
import hashlib, pathlib, re, struct, sys, zipfile, json
from pathlib import Path

ROOT = Path(sys.argv[1])
PATCHED = {"env_picker.gd", "career_map.gd", "main_menu.gd", "game_state.gd"}

def once(s, pattern, replacement):
    s, n = re.subn(pattern, replacement, s, count=0, flags=re.M)
    if n != 1:
        raise ValueError(f"Expected one source hunk, found {n}: {pattern}")
    return s

def line(s, lhs, rhs):
    return once(s, r'^([ \t]*)'+re.escape(lhs)+r'\s*=\s*[^\n]+$', lambda m: m[1]+lhs+' = '+rhs)

def remove_line(s, lhs):
    return once(s, r'^[ \t]*'+re.escape(lhs)+r'\s*=\s*[^\n]+\n', '')

def source(name):
    return ROOT / "scripts" / name

def replace_photo(s, old):
    p=r'^([ \t]*)backdrop\.texture\s*=\s*load\(\s*"res://assets/ui/backdrops/'+re.escape(old)+r'"\s*\)\s*$'
    return once(s,p,lambda m:
      m[1]+'var backdrop_photo := Image.new()\n'+
      m[1]+'if backdrop_photo.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/ui/backdrops/race.jpg")) == OK:\n'+
      m[1]+'\tbackdrop.texture = ImageTexture.create_from_image(backdrop_photo)')
def patch_scripts():
    for name in PATCHED:
        assert source(name).is_file(), name
    p=source("career_map.gd"); s=p.read_text()
    s=replace_photo(s,"career.svg")
    s=line(s,"backdrop.stretch_mode","TextureRect.STRETCH_KEEP_ASPECT_COVERED")
    s=line(s,"backdrop.modulate","Color(0.55, 0.68, 0.88, 0.28)")
    p.write_text(s)
    p=source("env_picker.gd"); s=p.read_text()
    s=replace_photo(s,"race.svg")
    s=line(s,"backdrop.stretch_mode","TextureRect.STRETCH_KEEP_ASPECT_COVERED")
    s=line(s,"backdrop.modulate","Color.WHITE")
    s=once(s,r'^([ \t]*)move_child\(\s*backdrop\s*,\s*0\s*\)\s*$',lambda m:m[0]+'\n'+m[1]+
      ("\n"+m[1]).join(["var rule := ColorRect.new()","rule.color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.5)","rule.position = Vector2(60, 140)","rule.size = Vector2(1800, 2)","rule.mouse_filter = Control.MOUSE_FILTER_IGNORE","add_child(rule)"]))
    s=once(s,r'^([ \t]*)add_child\(\s*_sum\s*\)\s*$',lambda m:m[1]+'_outline(_sum)\n'+m[0])
    s=once(s,r'(^func _section\([^\n]*\):?[^\n]*\n[\s\S]*?)(^[ \t]*)add_child\(\s*l\s*\)\s*$',lambda m:m[1]+m[2]+'_outline(l)\n'+m[2]+'add_child(l)')
    s=once(s,r'^func _tile\(', 'func _outline(l: Label) -> void:\n\tl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.02, 0.9))\n\tl.add_theme_constant_override("outline_size", 10)\n\nfunc _tile(')
    # Remove the former _draw grid and line, keeping its opaque base.
    s=once(s,r'(^func _draw\([^\n]*\n[ \t]+draw_rect\([^\n]*\n)[ \t]+draw_set_transform\([^\n]*\n[ \t]+for gx in[^\n]*\n[ \t]+draw_line\([^\n]*\n[ \t]+draw_rect\([^\n]*\n[ \t]+draw_set_transform\([^\n]*',lambda m:m[1].rstrip())
    p.write_text(s)
    p=source("main_menu.gd"); s=p.read_text()
    for name,old,alpha in [("_settings_bg","environment.svg","0.30")]:
        s=once(s,r'^([ \t]*var\s+'+name+r')(?:\s*:\s*TextureRect)?\s*$',lambda m:m[1]+': ColorRect')
        s=once(s,r'^([ \t]*)'+name+r'\s*=\s*TextureRect\.new\(\s*\)\s*$',lambda m:m[1]+name+' = ColorRect.new()')
        s=once(s,r'^([ \t]*)'+name+r'\.texture\s*=\s*load\(\s*"res://assets/ui/backdrops/'+re.escape(old)+r'"\s*\)\s*$',lambda m:m[1]+name+'.color = Color(0.02, 0.03, 0.06, '+alpha+')')
        for prop in ("expand_mode","stretch_mode","modulate"):
            s=remove_line(s,name+"."+prop)
    p.write_text(s)
    # Exact 8.5.3 already renders the new 3D garage without the old drawing.
    # Fail rather than silently changing a different garage if references are found.
    assert not any("ui/backdrops/garage.svg" in q.read_text(errors="replace") for q in ROOT.rglob("*") if q.is_file() and q.suffix in {".gd",".tscn",".tres"}), "Garage drawing reference remains"
    print("8.5.3 garage: no drawing backdrop referenced; preserve the 3D garage unchanged.")
    p=source("game_state.gd"); s=p.read_text()
    s=once(s,r'(const\s+VERSION_CODE\s*(?::?=|:\s*int\s*=)\s*)84\b',lambda m:m[1]+"85")
    s=once(s,r'(const\s+VERSION_NAME\s*(?::?=|:\s*String\s*=)\s*)"8\.5\.3"',lambda m:m[1]+'"8.5.4"')
    p.write_text(s)
    print("All requested 8.5.4 source hunks applied exactly once.")

def strings_pool(data, pos):
    _,hdr,size,count,styles,flags,start,_ = struct.unpack_from("<HHIIIIII", data, pos)
    utf8=bool(flags&0x100)
    out=[]
    def count8(off):
        n=data[off]; off+=1
        if n&128: n=((n&127)<<8)|data[off];off+=1
        return n,off
    for off in struct.unpack_from("<"+"I"*count,data,pos+hdr):
        off+=pos+start
        if utf8:
            _,off=count8(off)
            n,off=count8(off)
            raw=bytes(data[off:off+n]);out.append((raw.decode('utf-8'),off,n,True))
        else:
            n=struct.unpack_from("<H",data,off)[0];off+=2
            if n&0x8000:
                n=((n&0x7fff)<<16)|struct.unpack_from("<H",data,off)[0];off+=2
            raw=bytes(data[off:off+n*2]);out.append((raw.decode('utf-16le'),off,n*2,False))
    return out

def patch_manifest(b):
    data=bytearray(b);p=8;pool=[];changed=0;name_hit=0
    while p<len(data):
        typ,hdr,sz=struct.unpack_from("<HHI",data,p)
        if sz<8 or p+sz>len(data):raise ValueError("Invalid Android manifest chunk")
        if typ==1:
            pool=strings_pool(data,p)
            for text,off,n,utf8 in pool:
                if text=="8.5.3":
                    repl="8.5.4".encode("utf-8" if utf8 else "utf-16le")
                    assert len(repl)==n
                    data[off:off+n]=repl; name_hit+=1
        elif typ==0x102:
            ext=p+hdr
            ns,name,astart,asize,acount=struct.unpack_from("<iiHHH",data,ext)
            if 0<=name<len(pool) and pool[name][0]=="manifest":
                for i in range(acount):
                    a=ext+astart+i*asize
                    _,aname,raw,vs,r0,dtype,value=struct.unpack_from("<iiiHBBI",data,a)
                    label=pool[aname][0] if 0<=aname<len(pool) else ""
                    if label=="versionCode":
                        assert dtype==0x10 and value==84
                        struct.pack_into("<I",data,a+16,85);changed+=1
        p+=sz
    assert changed==1 and name_hit==1, (changed,name_hit)
    return bytes(data)

def zip_patch(old, output, compiled, photo):
    old, output, compiled, photo=map(Path,(old,output,compiled,photo))
    mapping={"assets/scripts/"+n.replace(".gd",".gdc"):(compiled/n.replace(".gd",".gdc")).read_bytes() for n in PATCHED}
    image=photo.read_bytes()
    expected_jpg_blob="17131d76abc60cfa90e5bb178c9854fddb76ee1f"
    assert hashlib.sha1(b"blob "+str(len(image)).encode()+b"\0"+image).hexdigest()==expected_jpg_blob
    keep_count=0
    def old_sig(n):
        n=n.upper()
        return n.startswith("META-INF/") and (n.endswith((".SF",".RSA",".DSA",".EC")) or n=="META-INF/MANIFEST.MF")
    with zipfile.ZipFile(old) as a,zipfile.ZipFile(output,"w") as z:
        assert set(mapping)<=set(a.namelist())
        for i in a.infolist():
            if old_sig(i.filename):
                continue
            raw=a.read(i)
            if i.filename=="AndroidManifest.xml":
                raw=patch_manifest(raw)
            elif i.filename in mapping:
                assert raw!=mapping[i.filename]
                raw=mapping[i.filename]
            else:
                keep_count+=1
            z.writestr(i,raw,compress_type=i.compress_type)
        z.writestr("assets/assets/ui/backdrops/race.jpg",image,compress_type=zipfile.ZIP_STORED)
    with zipfile.ZipFile(old) as a,zipfile.ZipFile(output) as z:
        new=set(z.namelist())-set(a.namelist())
        assert new=={"assets/assets/ui/backdrops/race.jpg"},new
        changed={n for n in set(a.namelist()) & set(z.namelist()) if a.read(n)!=z.read(n)}
        assert changed==set(mapping)|{"AndroidManifest.xml"},changed
        assert not (set(a.namelist())-set(z.namelist())-{n for n in a.namelist() if old_sig(n)})
        print(json.dumps({"unchanged_original_entries":keep_count,"changed_entries":sorted(changed),"added_entries":sorted(new)},indent=2))
if len(sys.argv)==2: patch_scripts()
elif len(sys.argv)==6: zip_patch(*sys.argv[2:])
else: raise SystemExit("Usage: recovery_patcher.py RECOVERED_DIR [ORIGINAL_APK OUTPUT_APK COMPILED_DIR RACE_JPG]")
