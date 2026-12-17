"""Geliştirici aracı: araç kartları için ıslak gece sokağı arka planı (assets/ui/card_street.png).
python3 godot/tools/make_card_street.py  (PIL + numpy)"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import os, random

W, H = 640, 360
HZ = 0.56  # ufuk çizgisi (yükseklik oranı)
rnd = random.Random(717)
out = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "card_street.png")

y = np.linspace(0, 1, H)[:, None]
x = np.linspace(0, 1, W)[None, :]
img = np.zeros((H, W, 3))
# Gökyüzü: üstte koyu lacivert, ufukta mor-mavi, sağ altta hafif turuncu ışık kirliliği
t = np.clip(y / HZ, 0, 1)
top = np.array([0.02, 0.03, 0.09]); hor = np.array([0.13, 0.12, 0.30])
sky = top * (1 - t[..., None] ** 1.6) + hor * (t[..., None] ** 1.6)
glow = np.exp(-((x - 0.82) ** 2) / 0.05 - ((y - HZ) ** 2) / 0.01)[..., None] * np.array([0.55, 0.22, 0.12])
img = sky + glow
img = np.broadcast_to(img, (H, W, 3)).copy()
base = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))

# Uzak binalar (silüet) ve pencere ışıkları
city = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(city)
hy = int(H * HZ)
xx = -10
while xx < W:
    bw = rnd.randint(22, 60); bh = rnd.randint(30, 140)
    shade = rnd.randint(10, 22)
    d.rectangle([xx, hy - bh, xx + bw, hy], fill=(shade, shade + 3, shade + 14, 255))
    for wy in range(hy - bh + 6, hy - 4, 7):
        for wx in range(xx + 4, xx + bw - 4, 6):
            if rnd.random() < 0.28:
                c = rnd.choice([(255, 196, 120), (190, 215, 255), (255, 170, 90)])
                d.rectangle([wx, wy, wx + 2, wy + 3], fill=c + (rnd.randint(120, 230),))
    xx += bw + rnd.randint(-6, 4)
base.paste(city, (0, 0), city)

# Bokeh: bulanık şehir ışıkları (sokak lambaları, tabelalar)
bok = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(bok)
for _ in range(70):
    bx = rnd.randint(0, W); by = rnd.randint(int(hy - 90), int(hy + 6)); r = rnd.randint(3, 11)
    c = rnd.choice([(255, 180, 90), (255, 120, 60), (120, 170, 255), (255, 230, 170), (255, 60, 90)])
    d.ellipse([bx - r, by - r, bx + r, by + r], fill=c + (rnd.randint(60, 150),))
bok = bok.filter(ImageFilter.GaussianBlur(3.5))
base.paste(bok, (0, 0), bok)

# Islak asfalt: ufkun altı koyu; üstteki ışıkların dikey uzamış yansıması
arr = np.asarray(base).astype(float) / 255.0
ground_rows = H - hy
refl = arr[hy - 1 :: -1][:ground_rows]  # ayna
refl = np.asarray(Image.fromarray((refl * 255).astype(np.uint8)).resize((W, ground_rows // 3 + 1)).resize((W, ground_rows))).astype(float) / 255.0
refl = np.asarray(Image.fromarray((refl * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2))).astype(float) / 255.0
g = np.linspace(0, 1, ground_rows)[:, None, None]
asphalt = np.array([0.018, 0.022, 0.035])
gnd = asphalt + refl * (0.55 * (1 - g) + 0.12)
# Sokak çizgisi yansıması / ıslak parlaklık şeritleri
stripe = np.exp(-((np.linspace(0, 1, W)[None, :, None] - 0.5) ** 2) / 0.08) * 0.04
gnd = gnd + stripe * np.array([0.6, 0.7, 1.0])
arr[hy:] = gnd
# Kenar karartma (vinyet)
vx = (np.linspace(-1, 1, W)[None, :]) ** 2
vy = (np.linspace(-1, 1, H)[:, None]) ** 2
vig = 1 - 0.45 * np.clip(vx * 0.8 + vy * 0.6, 0, 1)
arr = arr * vig[..., None]
Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8)).save(out, optimize=True)
print("ok", out)
