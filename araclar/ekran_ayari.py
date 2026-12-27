#!/usr/bin/env python3
"""python3 ekran_ayari.py gir.apk cik.apk [deger] : ikili AndroidManifest.xml'deki android:configChanges değerini değiştirir.

Godot 4.3 şablonu yazı boyutu, dil, yazı kalınlığı, renk kipi gibi ayarları listelemez (0x1ff0). Bunlardan biri oyun açıkken
(ya da ilk açılışta geç oturunca) değişirse Android etkinliği yeniden kurar, Godot yerel katmanı aynı süreçte ikinci kez
başlatmaya kalkar ve uygulama kapanır. Hepsini "ben hallederim" diye işaretlemek yeniden kurulmayı önler.
APK sonra yeniden hizalanıp imzalanmalıdır (Godot dışa aktarımı şablon üstünde bunu kendisi yapar)."""
import struct, sys, zipfile
OZ = 0x0101001F  # android:configChanges
YENI = 0xD000FFFF  # bütün bilinen değişiklikler (mcc..grammaticalGender, fontWeightAdjustment, fontScale, assetsPaths)

def yama(d, deger):
    d = bytearray(d); kap = {}; o = 8; idx = None; n = 0
    while o < len(d):
        tur, bas, boy = struct.unpack_from('<HHI', d, o)
        if tur == 0x0180:
            ids = struct.unpack_from('<%dI' % ((boy - bas) // 4), d, o + bas); idx = ids.index(OZ) if OZ in ids else None
        elif tur == 0x0102 and idx is not None:
            a0, asz, ac = struct.unpack_from('<HHH', d, o + bas + 8)
            for k in range(ac):
                p = o + bas + a0 + k * asz
                if struct.unpack_from('<I', d, p + 4)[0] == idx:
                    eski = struct.unpack_from('<I', d, p + 16)[0]; struct.pack_into('<I', d, p + 16, deger); n += 1; print('configChanges 0x%x -> 0x%x' % (eski, deger))
        o += boy
    if not n: sys.exit('configChanges bulunamadı')
    return bytes(d)

def main(gir, cik, deger=YENI):
    with zipfile.ZipFile(gir) as z, zipfile.ZipFile(cik, 'w') as y:
        for i in z.infolist():
            v = z.read(i)
            y.writestr(i, yama(v, deger) if i.filename == 'AndroidManifest.xml' else v, compress_type=i.compress_type)

if __name__ == '__main__': main(sys.argv[1], sys.argv[2], int(sys.argv[3], 0) if len(sys.argv) > 3 else YENI)
