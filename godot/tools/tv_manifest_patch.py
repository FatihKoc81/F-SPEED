#!/usr/bin/env python3
"""Godot 4.3 Android dışa aktarımı Vulkan 1.1'i zorunlu (uses-feature required=true) yazar; Vulkan'ı olmayan Google TV'ler
(ör. TCL) APK'yı "uyumlu değil" diye reddeder. Proje OpenGL'e düşebildiği için (rendering/gl_compatibility/fallback_to_gles)
bu özellik zorunlu olmamalı. Bu araç APK içindeki ikili AndroidManifest.xml'de vulkan uses-feature'larının required
değerini false yapar. Ardından APK yeniden hizalanıp imzalanmalıdır (build_android.sh yapar).

Kullanım: tv_manifest_patch.py girdi.apk çıktı.apk
"""
import struct
import sys
import zipfile


def read_strings(data, off):
    # ResStringPool_header: type(2) hsize(2) size(4) count(4) styleCount(4) flags(4) stringsStart(4) stylesStart(4)
    _t, hsize, _size, count, _sc, flags, sstart, _st = struct.unpack_from("<HHIIIIII", data, off)
    utf8 = bool(flags & 0x100)
    offsets = struct.unpack_from("<%dI" % count, data, off + hsize)
    base = off + sstart
    out = []
    for o in offsets:
        p = base + o
        if utf8:
            n = data[p]; p += 1
            if n & 0x80:
                p += 1
            n = data[p]; p += 1
            if n & 0x80:
                n = ((n & 0x7F) << 8) | data[p]; p += 1
            out.append(data[p:p + n].decode("utf-8", "replace"))
        else:
            n = struct.unpack_from("<H", data, p)[0]; p += 2
            if n & 0x8000:
                n = ((n & 0x7FFF) << 16) | struct.unpack_from("<H", data, p)[0]; p += 2
            out.append(data[p:p + n * 2].decode("utf-16-le", "replace"))
    return out


def encode_pool(strings, utf8):
    """Dize havuzunu (stilsiz) yeniden kodlar."""
    blobs = []
    for st in strings:
        if utf8:
            b = st.encode("utf-8")
            def ln(n):
                return bytes([n]) if n < 0x80 else bytes([0x80 | (n >> 8), n & 0xFF])
            blobs.append(ln(len(st)) + ln(len(b)) + b + b"\x00")
        else:
            u = st.encode("utf-16-le")
            n = len(u) // 2
            pre = struct.pack("<H", n) if n < 0x8000 else struct.pack("<HH", 0x8000 | (n >> 16), n & 0xFFFF)
            blobs.append(pre + u + b"\x00\x00")
    offs, pos = [], 0
    for b in blobs:
        offs.append(pos)
        pos += len(b)
    body = b"".join(blobs)
    body += b"\x00" * ((4 - len(body) % 4) % 4)
    hsize = 28
    sstart = hsize + 4 * len(strings)
    size = sstart + len(body)
    head = struct.pack("<HHIIIIII", 0x0001, hsize, size, len(strings), 0, 0x100 if utf8 else 0, sstart, 0)
    return head + struct.pack("<%dI" % len(strings), *offs) + body


def add_leanback(manifest: bytes) -> bytes:
    """Ana etkinliğin tek DEFAULT kategorisini LEANBACK_LAUNCHER yapar: uygulama Android TV ana ekranında da görünür
    (MAIN + LAUNCHER kalır, telefonda aynı). Godot'un gradle'sız dışa aktarımı bu kategoriyi eklemiyor."""
    data = bytes(manifest)
    off = 8
    while off < len(data):
        ctype, hsize, csize = struct.unpack_from("<HHI", data, off)
        if ctype == 0x0001:
            _t, _h, _s, count, styles, flags, _ss, _st = struct.unpack_from("<HHIIIIII", data, off)
            strings = read_strings(data, off)
            old = "android.intent.category.DEFAULT"
            new = "android.intent.category.LEANBACK_LAUNCHER"
            if styles or old not in strings or new in strings:
                return data
            strings[strings.index(old)] = new
            pool = encode_pool(strings, bool(flags & 0x100))
            out = bytearray(data[:off] + pool + data[off + csize:])
            struct.pack_into("<I", out, 4, len(out))
            return bytes(out)
        off += csize
    return data


def patch(manifest: bytes) -> tuple[bytes, int]:
    data = bytearray(manifest)
    strings = []
    off = 8
    changed = 0
    while off < len(data):
        ctype, hsize, csize = struct.unpack_from("<HHI", data, off)
        if ctype == 0x0001:
            strings = read_strings(data, off)
        elif ctype == 0x0102:  # START_ELEMENT
            ext = off + hsize
            _ns, name, astart, asize, acount = struct.unpack_from("<iiHHH", data, ext)
            if 0 <= name < len(strings) and strings[name] == "uses-feature":
                attrs = []
                for i in range(acount):
                    a = ext + astart + i * asize
                    _ans, aname, raw, _vs, _r0, dtype, value = struct.unpack_from("<iiiHBBI", data, a)
                    attrs.append((a, strings[aname] if 0 <= aname < len(strings) else "", raw, dtype, value))
                feat = next((strings[raw] for (_a, n, raw, _d, _v) in attrs if n == "name" and 0 <= raw < len(strings)), "")
                if feat.startswith("android.hardware.vulkan"):
                    for (a, n, raw, dtype, value) in attrs:
                        if n != "required":
                            continue
                        if dtype == 0x12 and value != 0:                   # bool true → false
                            struct.pack_into("<i", data, a + 8, -1)
                            struct.pack_into("<I", data, a + 16, 0)
                            changed += 1
                        elif dtype == 0x03 and 0 <= raw < len(strings) and strings[raw] == "true" and "false" in strings:
                            f = strings.index("false")                    # dize "true" → "false"
                            struct.pack_into("<i", data, a + 8, f)
                            struct.pack_into("<I", data, a + 16, f)
                            changed += 1
        off += csize
    return bytes(data), changed


def main():
    src, dst = sys.argv[1], sys.argv[2]
    with zipfile.ZipFile(src) as zin, zipfile.ZipFile(dst, "w") as zout:
        total = 0
        for item in zin.infolist():
            if item.filename.startswith("META-INF/"):
                continue  # eski imza; yeniden imzalanacak
            buf = zin.read(item.filename)
            if item.filename == "AndroidManifest.xml":
                buf, total = patch(buf)
                buf = add_leanback(buf)
            zout.writestr(item, buf, compress_type=item.compress_type)
    print("vulkan required=false yapılan özellik:", total)
    if total == 0:
        sys.exit("Vulkan uses-feature bulunamadı/değişmedi")


if __name__ == "__main__":
    main()
