#!/usr/bin/env python3
"""Uygulama simgesi sahibin logosundan (sahip 2026-11-29: "Logo bu olsun", assets/fspeed_logo_source.png).
Uyarlanabilir simgede başlatıcı kenarları kırptığı için logo güvenli alana (orta %70) yerleştirilir, arka planı logonun
bulanık hâli doldurur. Tek renkli (temalı) simge: logonun parlak kısımlarından beyaz siluet.
Çalıştır: python3 tools/owner_logo.py"""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageOps

A = os.path.join(os.path.dirname(__file__), "..", "assets")
src = Image.open(os.path.join(A, "fspeed_logo_source.png")).convert("RGBA")
w, h = src.size
s = min(w, h)
src = src.crop(((w - s) // 2, (h - s) // 2, (w - s) // 2 + s, (h - s) // 2 + s))

def rounded(im, r):
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, im.width - 1, im.height - 1], radius=r, fill=255)
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.paste(im, (0, 0), m)
    return out

# Ana simge (512): logonun tamamı, yuvarlatılmış köşe
rounded(src.resize((512, 512), Image.LANCZOS), 96).save(os.path.join(A, "fspeed_icon.png"))
# Uyarlanabilir: arka plan = bulanık ve koyulaştırılmış logo; ön plan = logo, güvenli alanda
bg = src.resize((432, 432), Image.LANCZOS).filter(ImageFilter.GaussianBlur(18))
bg = Image.blend(bg, Image.new("RGBA", bg.size, (0, 0, 0, 255)), 0.35)
bg.save(os.path.join(A, "fspeed_adaptive_background.png"))
inner = rounded(src.resize((302, 302), Image.LANCZOS), 40)
fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
fg.paste(inner, (65, 65), inner)
fg.save(os.path.join(A, "fspeed_adaptive_foreground.png"))
# Tek renk: parlak bölgeler (yazı ve şeritler) beyaz
g = ImageOps.grayscale(src.resize((302, 302), Image.LANCZOS)).point(lambda v: 255 if v > 150 else 0)
mono = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
mono.paste(Image.new("RGBA", (302, 302), (255, 255, 255, 255)), (65, 65), g)
mono.save(os.path.join(A, "fspeed_adaptive_monochrome.png"))
print("simgeler yazıldı")
