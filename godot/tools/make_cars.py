"""F-SPEED 7.0 araç modelleri (geliştirici aracı, dışa aktarılmaz).

Blender (bpy modülü) ile gerçek dünyadaki otomobil tiplerinin oranlarına (uzunluk, genişlik, yükseklik, aks mesafesi,
çıkıntılar, cam çizgisi, jant boyu) göre 32 aracın gövdesini üretir ve assets/cars/<id>.glb yazar.
Araçlar gerçek modellerin genel biçimini andırır ama adları, logoları, armaları F-SPEED'e özgüdür (marka/logo yok).

Kullanım:  python -I tools/make_cars.py [id ...]        (bpy kurulu Python 3.11; çıktı godot/assets/cars/)
Önizleme:  PREVIEW_DIR=/tmp/prev python -I tools/make_cars.py id   (Cycles ile görüntüler, GLB yazılmaz)

Koordinatlar Godot araç çerçevesinde (x sol, y yukarı, z ileri; metre) yazılır, Blender'a G() ile çevrilir.
Tekerlek merkezi y = 0.335; zemin y = 0.335 - r. Ön aks z = 1.38 L, arka z = -1.33 L (L = aks mesafesi / 2.71);
iz x = 0.93 W / 0.95 W (car.gd ile aynı). Gövde ölçüleri metre (gerçek araç ölçüleri).
Camlar, farlar, stoplar, ızgaralar gövdeye ışın atışıyla oturtulan ince parçalardır (decal).
"""
import math
import os
import sys

import bpy  # önce bpy: bmesh / mathutils yolunu ekler
import bmesh
from mathutils import Vector, geometry

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "cars")
YC = 0.335


def G(x, y, z):
    """Godot (x, y, z) → Blender (x, -z, y)."""
    return (x, -z, y)


def lerp(a, b, t):
    return a + (b - a) * t


def sstep(e0, e1, x):
    if e0 == e1:
        return 1.0 if x >= e1 else 0.0
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ yumuşak eğri (Fritsch–Carlson, taşmasız)
class Curve:
    def __init__(self, keys):
        k = sorted(keys)
        kk = [k[0]]
        for a, b in k[1:]:
            if a - kk[-1][0] > 1e-4:
                kk.append((a, b))
        k = kk
        self.x = [a for a, _ in k]
        self.y = [b for _, b in k]
        n = len(k)
        if n == 1:
            self.m = [0.0]
            return
        d = [(self.y[i + 1] - self.y[i]) / (self.x[i + 1] - self.x[i]) for i in range(n - 1)]
        m = [0.0] * n
        m[0] = d[0]
        m[-1] = d[-1]
        for i in range(1, n - 1):
            if d[i - 1] * d[i] <= 0:
                m[i] = 0.0
            else:
                w1 = 2 * (self.x[i + 1] - self.x[i]) + (self.x[i] - self.x[i - 1])
                w2 = (self.x[i + 1] - self.x[i]) + 2 * (self.x[i] - self.x[i - 1])
                m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
        self.m = m

    def __call__(self, t):
        x, y, m = self.x, self.y, self.m
        if len(x) == 1 or t <= x[0]:
            return y[0]
        if t >= x[-1]:
            return y[-1]
        i = 0
        while x[i + 1] < t:
            i += 1
        h = x[i + 1] - x[i]
        s = (t - x[i]) / h
        h00 = 2 * s ** 3 - 3 * s ** 2 + 1
        h10 = s ** 3 - 2 * s ** 2 + s
        h01 = -2 * s ** 3 + 3 * s ** 2
        h11 = s ** 3 - s ** 2
        return h00 * y[i] + h10 * h * m[i] + h01 * y[i + 1] + h11 * h * m[i + 1]


# ------------------------------------------------------------------ araç listesi
# Ölçüler metre. kind: mid (orta motor), rr (arkadan motor), fr (önden motorlu coupe/GT), sedan, hatch, wagon,
# suv, box (köşeli arazi aracı), pickup. Kabin: cowl (ön aks ile ön cam tabanı arası), ws (ön camın yatay boyu),
# roof (tavan), back (arka cam), rgap (verilirse arka cam alt kenarı ile arka uç arası; tavan buradan bulunur),
# deck/tail (bagaj / kuyruk yüksekliği), belt (bel çizgisi), fh/rh (ön/arka çamurluk kabarıklığı).
# head: round, slim, blade, rect, ev, angry, quad; grille: truck, bar, split, shield, trap, horseshoe, mesh, closed;
# tail_s: bar, round2, round1, ring, slim, tri, block, c; dlo: coupe, sedan, hatch, mid, suv, box, pickup, slit, wagon.
DEF = dict(
    g=0.12, fchin=0.10, rkick=0.13, nround=0.07, hcrown=0.0, rdrop=0.05, beltkick=0.03, fh=0.025, rh=0.03,
    sh=0.10, tumble=0.12, rw=0.70, crown=0.035, nosew=0.80, tailw=0.86, waist=0.02, hipw=0.0, rec=0.02, box=0.0,
    doors=2, wing=0, ex=[0.15, 0.06], exy=None, fins=0, skirt=False, side_vent=False, scoop=False, vents=False,
    plate=True, splitter=False, rails=False, spare=False, lightbar=False, cladding=False,
    color_roof=False, louvres=False, fin=False, headh=0.10, intakes=True, chrome_dlo=False,
    rad=0.045, roof=1.0,
)

CARS = {
    # ---- D: küçük / sıcak hatchback / roadster
    "piccolo": dict(kind="hatch", wb=2.30, fo=0.66, ro=0.66, width=1.64, height=1.48, r=0.30,
                    g=0.13, nose=0.70, hood=0.90, cowl=0.30, ws=0.72, rgap=0.10, back=0.22, deck=1.18, tail=1.16,
                    belt=0.98, fh=0.0, rh=0.0, sh=0.08, rw=0.78, nosew=0.84, tailw=0.90, rdrop=0.02, tumble=0.10,
                    head="round", grille="shield", tail_s="block", dlo="hatch", ex=[0.14, 0.04], exy=0.0,
                    wing=1, rad=0.05),
    "auren": dict(kind="hatch", wb=2.63, fo=0.86, ro=0.80, width=1.79, height=1.45, r=0.32,
                  g=0.12, nose=0.68, hood=0.89, cowl=0.30, ws=0.86, rgap=0.12, back=0.30, deck=1.12, tail=1.08,
                  belt=0.95, fh=0.0, rh=0.01, sh=0.10, rw=0.74, nosew=0.80, tailw=0.88, tumble=0.12,
                  head="slim", grille="bar", tail_s="block", dlo="hatch", doors=4, ex=[0.36, 0.045], wing=1),
    "roadster": dict(kind="fr", wb=2.31, fo=0.72, ro=0.89, width=1.73, height=1.23, r=0.30,
                     g=0.12, nose=0.60, hood=0.80, cowl=1.05, ws=0.62, roof=0.62, back=0.30, deck=0.86, tail=0.82,
                     belt=0.83, fh=0.035, rh=0.04, sh=0.09, rw=0.66, nosew=0.76, tailw=0.84, rdrop=0.06, tumble=0.10,
                     head="slim", grille="mesh", tail_s="round1", dlo="coupe", ex=[0.12, 0.045], wing=0),
    "hxr": dict(kind="hatch", wb=2.74, fo=0.95, ro=0.90, width=1.89, height=1.41, r=0.33,
                g=0.12, nose=0.66, hood=0.86, cowl=0.35, ws=0.95, rgap=0.15, back=0.75, deck=1.02, tail=0.98,
                belt=0.94, fh=0.02, rh=0.02, sh=0.10, rw=0.70, nosew=0.80, tailw=0.86, tumble=0.12,
                head="angry", grille="mesh", tail_s="c", dlo="hatch", doors=4, ex=[0.0, 0.05, 3], exy=0.22,
                wing=2, skirt=True, splitter=True, vents=True, fins=2),
    "quadra": dict(kind="sedan", wb=2.82, fo=0.86, ro=0.96, width=1.87, height=1.43, r=0.34,
                   g=0.12, nose=0.66, hood=0.88, cowl=0.52, ws=0.92, roof=0.95, back=0.55, deck=1.02, tail=1.0,
                   belt=0.95, fh=0.02, rh=0.03, sh=0.10, rw=0.70, tumble=0.12, nosew=0.78, tailw=0.86,
                   head="angry", grille="shield", tail_s="slim", dlo="sedan", doors=4, ex=[0.5, 0.05, 2], wing=1,
                   fins=3),
    # ---- C
    "rally": dict(kind="sedan", wb=2.65, fo=0.92, ro=1.03, width=1.80, height=1.47, r=0.33,
                  g=0.14, nose=0.70, hood=0.91, cowl=0.42, ws=0.95, roof=1.00, back=0.50, deck=1.06, tail=1.04,
                  belt=0.98, fh=0.02, rh=0.02, sh=0.11, rw=0.72, tumble=0.12, nosew=0.80, tailw=0.88,
                  head="angry", grille="trap", tail_s="c", dlo="sedan", doors=4, ex=[0.36, 0.05, 2], wing=2,
                  scoop=True),
    "zeta": dict(kind="fr", wb=2.55, fo=0.86, ro=0.97, width=1.85, height=1.31, r=0.34,
                 g=0.12, nose=0.64, hood=0.84, cowl=0.95, ws=0.80, roof=0.45, back=0.95, deck=0.94, tail=0.92,
                 belt=0.88, fh=0.035, rh=0.05, sh=0.10, rw=0.64, rdrop=0.07, tumble=0.12, nosew=0.80, tailw=0.84,
                 head="slim", grille="bar", tail_s="slim", dlo="coupe", ex=[0.42, 0.05], wing=1, fins=2),
    "sora": dict(kind="fr", wb=2.47, fo=0.88, ro=1.03, width=1.85, height=1.29, r=0.34,
                 g=0.12, nose=0.62, hood=0.84, cowl=1.05, ws=0.78, roof=0.40, back=0.92, deck=0.96, tail=0.95,
                 belt=0.88, fh=0.05, rh=0.07, sh=0.11, rw=0.62, rdrop=0.06, tumble=0.13, nosew=0.76, tailw=0.84,
                 head="slim", grille="mesh", tail_s="slim", dlo="coupe", ex=[0.30, 0.055], wing=1, fins=3,
                 splitter=True, crown=0.05),
    "raven": dict(kind="fr", wb=2.81, fo=0.98, ro=0.99, width=1.90, height=1.35, r=0.35,
                  g=0.12, nose=0.70, hood=0.92, cowl=0.85, ws=0.92, roof=0.70, back=0.62, deck=1.02, tail=1.0,
                  belt=1.0, fh=0.02, rh=0.03, sh=0.12, rw=0.62, rdrop=0.04, tumble=0.14, nosew=0.84, tailw=0.88,
                  head="slim", grille="bar", tail_s="slim", dlo="slit", ex=[0.48, 0.05, 2], wing=1, vents=True),
    "falcon": dict(kind="rr", wb=2.45, fo=0.88, ro=1.19, width=1.85, height=1.30, r=0.345,
                   g=0.11, nose=0.62, hood=0.80, cowl=0.95, ws=0.80, roof=0.48, back=1.15, deck=0.94, tail=0.90,
                   belt=0.85, fh=0.075, rh=0.07, sh=0.12, rw=0.64, rdrop=0.06, tumble=0.12, nosew=0.70, tailw=0.84,
                   head="round", grille="mesh", tail_s="bar", dlo="coupe", ex=[0.22, 0.05, 2], wing=1,
                   louvres=True, nround=0.09),
    "eclipse": dict(kind="fr", wb=2.72, fo=0.95, ro=1.14, width=1.92, height=1.40, r=0.35,
                    g=0.12, nose=0.74, hood=0.95, cowl=0.92, ws=0.88, roof=0.55, back=1.00, deck=1.04, tail=1.0,
                    belt=0.99, fh=0.02, rh=0.04, sh=0.12, rw=0.64, rdrop=0.05, tumble=0.13, nosew=0.84, tailw=0.88,
                    head="angry", grille="bar", tail_s="tri", dlo="coupe", ex=[0.62, 0.055, 2], wing=1, vents=True),
    # ---- B
    "outlaw": dict(kind="sedan", wb=2.95, fo=1.03, ro=1.05, width=1.92, height=1.45, r=0.35,
                   g=0.12, nose=0.80, hood=0.96, cowl=1.0, ws=0.88, roof=0.85, back=0.55, deck=1.05, tail=1.02,
                   belt=1.03, fh=0.0, rh=0.02, sh=0.12, rw=0.66, rdrop=0.04, tumble=0.14, nosew=0.92, tailw=0.94,
                   head="quad", grille="bar", tail_s="bar", dlo="coupe", ex=[0.62, 0.06, 2], wing=1, box=0.45,
                   hcrown=0.03, scoop=True),
    "sovereign": dict(kind="sedan", wb=2.86, fo=0.86, ro=1.07, width=1.90, height=1.43, r=0.35,
                      g=0.12, nose=0.68, hood=0.88, cowl=0.68, ws=0.90, roof=0.98, back=0.50, deck=1.03, tail=1.01,
                      belt=0.96, fh=0.02, rh=0.03, sh=0.11, rw=0.70, tumble=0.12, nosew=0.80, tailw=0.88,
                      head="angry", grille="split", tail_s="slim", dlo="sedan", doors=4, ex=[0.36, 0.05, 2],
                      wing=1, hcrown=0.02),
    "gtx": dict(kind="fr", wb=2.78, fo=0.96, ro=0.97, width=1.90, height=1.37, r=0.35,
                g=0.12, nose=0.68, hood=0.90, cowl=0.82, ws=0.92, roof=0.62, back=0.92, deck=1.04, tail=1.03,
                belt=0.97, fh=0.025, rh=0.03, sh=0.12, rw=0.66, rdrop=0.05, tumble=0.13, nosew=0.80, tailw=0.90,
                head="angry", grille="trap", tail_s="round2", dlo="coupe", ex=[0.42, 0.055, 2], wing=1, box=0.3,
                vents=True, fins=4),
    "tourer": dict(kind="wagon", wb=2.93, fo=0.95, ro=1.11, width=1.95, height=1.46, r=0.36,
                   g=0.12, nose=0.70, hood=0.90, cowl=0.55, ws=0.95, rgap=0.12, back=0.32, deck=1.20, tail=1.12,
                   belt=0.98, fh=0.03, rh=0.03, sh=0.11, rw=0.70, rdrop=0.09, tumble=0.12, nosew=0.80, tailw=0.86,
                   head="slim", grille="trap", tail_s="bar", dlo="wagon", doors=4, ex=[0.55, 0.06, 2], wing=1,
                   rails=True, fins=4),
    "imperial": dict(kind="fr", wb=2.81, fo=0.92, ro=1.01, width=1.95, height=1.28, r=0.355,
                     g=0.11, nose=0.62, hood=0.84, cowl=1.15, ws=0.82, roof=0.50, back=0.95, deck=0.94, tail=0.92,
                     belt=0.88, fh=0.04, rh=0.06, sh=0.11, rw=0.62, rdrop=0.06, tumble=0.13, nosew=0.76, tailw=0.82,
                     head="slim", grille="trap", tail_s="c", dlo="coupe", ex=[0.45, 0.05, 2], wing=1, side_vent=True),
    "noctis": dict(kind="fr", wb=2.63, fo=0.98, ro=0.93, width=1.94, height=1.29, r=0.36,
                   g=0.11, nose=0.64, hood=0.85, cowl=1.12, ws=0.82, roof=0.38, back=1.05, deck=0.95, tail=0.93,
                   belt=0.89, fh=0.04, rh=0.07, sh=0.11, rw=0.62, rdrop=0.07, tumble=0.14, nosew=0.78, tailw=0.84,
                   head="slim", grille="truck", tail_s="slim", dlo="coupe", ex=[0.48, 0.055, 2], wing=1,
                   side_vent=True, vents=True, fins=3),
    # ---- A
    "fort": dict(kind="box", wb=2.89, fo=0.85, ro=1.13, width=1.93, height=1.97, r=0.39,
                 g=0.24, nose=1.10, hood=1.18, cowl=0.55, ws=0.55, rgap=0.05, back=0.05, deck=1.88, tail=1.86,
                 belt=1.28, fh=0.03, rh=0.02, sh=0.05, rw=0.88, rdrop=0.0, tumble=0.06, nosew=0.95, tailw=0.97,
                 crown=0.02, head="round", grille="truck", tail_s="block", dlo="box", doors=4, box=1.0,
                 ex=[0.82, 0.05, 2, "side"], wing=0, spare=True, fchin=0.16, rkick=0.12, rec=0.0,
                 waist=0.0, rad=0.06),
    "summit": dict(kind="suv", wb=3.00, fo=0.98, ro=1.07, width=2.05, height=1.87, r=0.40,
                   g=0.22, nose=1.00, hood=1.12, cowl=0.55, ws=0.80, rgap=0.10, back=0.20, deck=1.70, tail=1.60,
                   belt=1.22, fh=0.0, rh=0.0, sh=0.06, rw=0.84, rdrop=0.06, tumble=0.08, nosew=0.90, tailw=0.92,
                   crown=0.025, head="slim", grille="mesh", tail_s="slim", dlo="suv", doors=4, box=0.75,
                   ex=[0.6, 0.05, 2], wing=0, fchin=0.18, color_roof=True, chrome_dlo=True),
    "terra": dict(kind="suv", wb=2.85, fo=0.98, ro=1.15, width=1.98, height=1.93, r=0.40,
                  g=0.23, nose=1.04, hood=1.14, cowl=0.50, ws=0.72, rgap=0.08, back=0.12, deck=1.80, tail=1.72,
                  belt=1.24, fh=0.01, rh=0.0, sh=0.07, rw=0.84, rdrop=0.03, tumble=0.08, nosew=0.92, tailw=0.94,
                  crown=0.025, head="rect", grille="truck", tail_s="block", dlo="suv", doors=4, box=0.85,
                  ex=[0.7, 0.05], wing=0, rails=True, fchin=0.2, cladding=True, rad=0.06),
    "desert": dict(kind="pickup", wb=3.69, fo=1.0, ro=1.20, width=2.20, height=1.99, r=0.44,
                   g=0.30, nose=1.20, hood=1.30, cowl=0.70, ws=0.70, roof=1.25, back=0.10, deck=1.42, tail=1.40,
                   belt=1.40, fh=0.0, rh=0.0, sh=0.07, rw=0.84, rdrop=0.02, tumble=0.08, nosew=0.94, tailw=0.97,
                   crown=0.03, head="rect", grille="truck", tail_s="block", dlo="pickup", doors=4, box=0.9,
                   ex=[0.75, 0.05, 2, "side"], wing=0, lightbar=True, cladding=True, fchin=0.18, rad=0.08),
    "aero": dict(kind="sedan", wb=2.96, fo=0.95, ro=1.06, width=1.96, height=1.45, r=0.36,
                 g=0.12, nose=0.68, hood=0.86, cowl=0.70, ws=1.02, roof=0.80, back=1.10, deck=1.04, tail=1.02,
                 belt=0.95, fh=0.03, rh=0.03, sh=0.10, rw=0.68, rdrop=0.05, tumble=0.12, nosew=0.78, tailw=0.86,
                 head="ev", grille="closed", tail_s="slim", dlo="sedan", doors=4, ex=None, wing=0),
    "phantom": dict(kind="sedan", wb=2.90, fo=0.95, ro=1.11, width=1.97, height=1.38, r=0.36,
                    g=0.12, nose=0.62, hood=0.82, cowl=0.80, ws=0.98, roof=0.72, back=1.05, deck=1.0, tail=0.98,
                    belt=0.92, fh=0.06, rh=0.06, sh=0.10, rw=0.64, rdrop=0.06, tumble=0.13, nosew=0.74, tailw=0.84,
                    head="quad", grille="closed", tail_s="bar", dlo="sedan", doors=4, ex=None, wing=1, fins=3),
    "toro": dict(kind="suv", wb=3.00, fo=1.02, ro=1.09, width=2.02, height=1.64, r=0.40,
                 g=0.17, nose=0.86, hood=1.02, cowl=0.60, ws=0.95, rgap=0.25, back=0.65, deck=1.36, tail=1.30,
                 belt=1.10, fh=0.03, rh=0.05, sh=0.10, rw=0.72, rdrop=0.10, tumble=0.12, nosew=0.84, tailw=0.88,
                 head="blade", grille="mesh", tail_s="c", dlo="suv", doors=4, box=0.4, ex=[0.5, 0.06, 2],
                 wing=1, cladding=True, fins=4),
    # ---- S
    "r10": dict(kind="mid", wb=2.65, fo=0.98, ro=0.80, width=1.94, height=1.24, r=0.35,
                g=0.10, nose=0.60, hood=0.76, cowl=0.40, ws=0.95, roof=0.40, back=0.95, deck=0.98, tail=0.96,
                belt=0.84, fh=0.04, rh=0.06, sh=0.11, rw=0.62, rdrop=0.06, tumble=0.14, nosew=0.78, tailw=0.88,
                head="slim", grille="trap", tail_s="slim", dlo="mid", side_vent=True, ex=[0.52, 0.055, 2],
                wing=1, fins=5, skirt=True, louvres=True),
    "zr8": dict(kind="mid", wb=2.72, fo=1.05, ro=0.86, width=1.93, height=1.23, r=0.35,
                g=0.10, nose=0.58, hood=0.74, cowl=0.30, ws=0.95, roof=0.40, back=1.10, deck=0.99, tail=0.98,
                belt=0.84, fh=0.04, rh=0.07, sh=0.12, rw=0.60, rdrop=0.06, tumble=0.14, nosew=0.76, tailw=0.90,
                head="angry", grille="mesh", tail_s="slim", dlo="mid", side_vent=True, ex=[0.12, 0.05, 4],
                exy=0.2, wing=1, fins=4, skirt=True, box=0.3),
    "rossa": dict(kind="mid", wb=2.65, fo=1.05, ro=0.91, width=1.98, height=1.21, r=0.35,
                  g=0.10, nose=0.58, hood=0.74, cowl=0.35, ws=0.95, roof=0.38, back=1.10, deck=0.96, tail=0.94,
                  belt=0.82, fh=0.05, rh=0.08, sh=0.12, rw=0.60, rdrop=0.06, tumble=0.15, nosew=0.74, tailw=0.88,
                  head="slim", grille="mesh", tail_s="round2", dlo="mid", side_vent=True, ex=[0.28, 0.05, 3],
                  exy=0.2, wing=1, fins=5, splitter=True),
    "vortex": dict(kind="mid", wb=2.71, fo=1.08, ro=0.97, width=2.00, height=1.11, r=0.355,
                   g=0.09, nose=0.54, hood=0.70, cowl=0.30, ws=0.92, roof=0.40, back=1.25, deck=0.94, tail=0.92,
                   belt=0.78, fh=0.06, rh=0.10, sh=0.12, rw=0.56, rdrop=0.06, tumble=0.17, nosew=0.70, tailw=0.84,
                   head="blade", grille="mesh", tail_s="ring", dlo="mid", side_vent=True, ex=[0.0, 0.06, 2],
                   exy=0.32, wing=2, fins=6, splitter=True, vents=True, skirt=True),
    "velocity": dict(kind="mid", wb=2.67, fo=1.03, ro=0.84, width=1.93, height=1.20, r=0.35,
                     g=0.10, nose=0.56, hood=0.72, cowl=0.32, ws=0.98, roof=0.42, back=1.10, deck=0.96, tail=0.95,
                     belt=0.80, fh=0.05, rh=0.07, sh=0.11, rw=0.58, rdrop=0.05, tumble=0.16, nosew=0.72, tailw=0.86,
                     head="blade", grille="mesh", tail_s="slim", dlo="mid", side_vent=True, ex=[0.16, 0.055, 2],
                     exy=0.22, wing=1, fins=5, splitter=True, skirt=True),
    "venom": dict(kind="mid", wb=2.70, fo=1.10, ro=1.00, width=2.03, height=1.14, r=0.36,
                  g=0.10, nose=0.52, hood=0.70, cowl=0.25, ws=1.15, roof=0.35, back=1.25, deck=0.95, tail=0.93,
                  belt=0.78, fh=0.04, rh=0.08, sh=0.10, rw=0.56, rdrop=0.07, tumble=0.17, nosew=0.70, tailw=0.90,
                  head="blade", grille="mesh", tail_s="c", dlo="mid", side_vent=True, ex=[0.0, 0.065, 3],
                  exy=0.25, wing=1, fins=6, splitter=True, vents=True, louvres=True, box=0.6),
    # ---- X
    "aurelion": dict(kind="mid", wb=2.71, fo=1.00, ro=0.83, width=2.04, height=1.21, r=0.36,
                     g=0.11, nose=0.60, hood=0.76, cowl=0.40, ws=1.00, roof=0.45, back=0.95, deck=0.98, tail=0.96,
                     belt=0.82, fh=0.05, rh=0.08, sh=0.11, rw=0.58, rdrop=0.05, tumble=0.16, nosew=0.70, tailw=0.88,
                     head="quad", grille="horseshoe", tail_s="bar", dlo="mid", side_vent=True,
                     ex=[0.0, 0.05, 4], exy=0.22, wing=1, fins=5, fin=True, skirt=True),
    "titanium": dict(kind="mid", wb=2.75, fo=1.03, ro=0.97, width=1.99, height=1.21, r=0.36,
                     g=0.10, nose=0.56, hood=0.73, cowl=0.35, ws=1.00, roof=0.42, back=1.15, deck=0.96, tail=0.94,
                     belt=0.80, fh=0.05, rh=0.08, sh=0.11, rw=0.58, rdrop=0.06, tumble=0.16, nosew=0.72, tailw=0.88,
                     head="ev", grille="closed", tail_s="bar", dlo="mid", side_vent=True, ex=None, wing=1,
                     fins=6, splitter=True, skirt=True),
}


def spec(cid):
    c = dict(DEF)
    c.update(CARS[cid])
    if c["kind"] in ("hatch", "sedan", "wagon"):
        c["nose"] += 0.06
        c["hood"] += 0.03
    L = c["wb"] / 2.71
    c["L"] = L
    c["zfa"], c["zra"] = 1.38 * L, -1.33 * L
    c["zF"] = c["zfa"] + c["fo"]
    c["zR"] = c["zra"] - c["ro"]
    c["zc"] = c["zfa"] - c["cowl"]
    c["zA"] = c["zc"] - c["ws"]
    if "rgap" in c:
        c["zD"] = c["zR"] + c["rgap"]
        c["zE"] = c["zD"] + c["back"]
        c["roof"] = c["zA"] - c["zE"]
    else:
        c["zE"] = c["zA"] - c["roof"]
        c["zD"] = max(c["zE"] - c["back"], c["zR"] + 0.04)
    c["hw"] = c["width"] / 2.0
    c["W"] = (c["hw"] - 0.145) / 0.93
    c["yg"] = YC - c["r"]
    c["xf"], c["xr"] = 0.93 * c["W"], 0.95 * c["W"]
    return c


# ------------------------------------------------------------------ kesit (yarı, x ≥ 0), zemin = 0
class Shape:
    def __init__(self, c):
        self.c = c
        zF, zR, zfa, zra = c["zF"], c["zR"], c["zfa"], c["zra"]
        zc, zA, zE, zD = c["zc"], c["zA"], c["zE"], c["zD"]
        H, hood, nose, deck, tail = c["height"], c["hood"], c["nose"], c["deck"], c["tail"]
        g = c["g"]
        hw = c["hw"]
        ws, back = c["ws"], max(c["back"], 0.04)
        kind = c["kind"]
        zn = zF - min(0.16, 0.08 + c["nround"])
        hk = [(zF, nose - c["nround"]), (zF - 0.05, nose - 0.02 * (1 - c["box"])), (zn, nose),
              (lerp(zn, zc, 0.5), nose + 0.6 * (hood - nose)), (zc, hood)]
        if kind == "pickup":
            dk = [(zD, deck), (zR + 0.03, tail), (zR, tail - 0.03)]
        elif zD - zR < 0.3:
            dk = [(zD, deck), (zR, tail - 0.04 - 0.04 * (1 - c["box"]))]
        else:
            dk = [(zD, deck), (lerp(zD, zR, 0.6), lerp(deck, tail, 0.5) + 0.005), (zR + 0.06, tail),
                  (zR, tail - 0.05)]
        self.srf = Curve(hk + dk)
        rf = H - c["rdrop"]
        gk = [(zc, hood), (zc - 0.5 * ws, hood + 0.5 * (H - hood) - 0.01), (zc - 0.86 * ws, H - 0.028),
              (zA, H - 0.006), (zA - 0.45 * c["roof"], H), (zE, rf)]
        if kind == "pickup":
            gk += [(zE - back * 0.4, rf - 0.04), (zD + 0.01, deck + 0.02)]
        elif kind in ("hatch", "suv", "box", "wagon") or zD - zR < 0.3:
            gk += [(zE - 0.3 * back, rf - 0.1 * (rf - deck)), (zD, deck)]
        else:
            gk += [(zE - 0.18 * back, rf - 0.04 * (1 - c["box"] * 0.5) - 0.1 * (rf - deck)),
                   (zE - 0.6 * back, deck + 0.38 * (rf - deck)), (zD, deck)]
        self.gh = Curve(gk)
        bl = [(zc, hood + 0.7 * c["fh"]), (max(zA, zc - 0.35 * ws), c["belt"]),
              (zE, c["belt"] + c["beltkick"])]
        if kind == "pickup":
            bl += [(zD, deck + 0.01)]
        elif zD - zR < 0.3:
            bl += [(zR + 0.05, c["belt"] + c["beltkick"] * 1.3)]
        else:
            bl += [(zD, deck + 0.7 * c["rh"])]
        self.belt = Curve(bl)
        nw, tw = c["nosew"], c["tailw"]
        b = c["box"]
        self.hw = Curve([(zF, hw * nw), (zF - 0.04, hw * lerp(nw + 0.07, nw + 0.02, b)),
                         (zF - 0.16, hw * (0.955 + 0.03 * b)), (zF - 0.4, hw * 0.99), (zfa, hw),
                         (lerp(zfa, zra, 0.45), hw - c["waist"]), (zra, hw + c["hipw"]),
                         (zR + 0.4, hw * 0.99 + c["hipw"] * 0.5), (zR + 0.14, hw * (0.955 + 0.03 * b)),
                         (zR + 0.04, hw * lerp(tw + 0.07, tw + 0.02, b)), (zR, hw * tw)])
        self.floor = Curve([(zF, g + c["fchin"]), (zF - 0.22, g + 0.02), (zfa - 0.3, g), (zra + 0.3, g),
                            (zR + 0.3, g + 0.02), (zR, g + c["rkick"])])

    def top(self, z):
        c = self.c
        t = self.gh(z) if c["zD"] <= z <= c["zc"] else self.srf(z)
        if c["hcrown"]:
            t += c["hcrown"] * sstep(c["zF"] - 0.1, c["zF"] - 0.6, z) * sstep(c["zc"] - 0.02, c["zc"] + 0.3, z)
        return t

    def cab(self, z):
        c = self.c
        if not (c["zD"] - 0.01 <= z <= c["zc"] + 0.01):
            return 0.0
        wf = sstep(c["zc"], c["zc"] - min(0.32 * c["ws"], 0.3), z)
        span = max(0.06, 0.35 * c["back"]) if c["kind"] != "pickup" else 0.04
        wr = 1.0 if c["zD"] - c["zR"] < 0.3 else sstep(c["zD"], c["zD"] + span, z)
        return wf * wr

    def hump(self, z):
        c = self.c
        return c["fh"] * math.exp(-((z - c["zfa"]) / 0.7) ** 2) + c["rh"] * math.exp(-((z - c["zra"]) / 0.75) ** 2)

    def ring(self, z):
        c = self.c
        hw = self.hw(z)
        cab = self.cab(z)
        if c["zD"] <= z <= c["zc"]:
            s = lerp(c["hood"], c["deck"], (c["zc"] - z) / max(0.01, c["zc"] - c["zD"]))
        else:
            s = self.srf(z)
        hu = self.hump(z)
        t = self.top(z)
        b = c["box"]
        fl = self.floor(z)
        yo = lerp(s + hu, self.belt(z), cab)
        r8 = (0.0, t)
        r7 = (lerp((0.6 + 0.25 * b) * hw, c["rw"] * hw, cab), lerp(s + 0.25 * hu, t - c["crown"], cab))
        r6 = (lerp(hw - 0.2 + 0.12 * b, hw - c["tumble"], cab), yo)
        r5 = (hw - lerp(0.075 - 0.05 * b, 0.04 - 0.02 * b, cab), yo - lerp(0.03 - 0.02 * b, 0.022, cab))
        r4 = (hw - 0.012, r5[1] - c["sh"])
        rec = c["rec"] * sstep(c["zfa"] - 0.3, c["zfa"] - 0.7, z) * sstep(c["zra"] + 0.3, c["zra"] + 0.8, z)
        r3 = (hw - 0.01 - rec, fl + 0.5 * (r4[1] - fl))
        r2 = (hw - 0.05 + 0.03 * b, fl + 0.06)
        r1 = (hw - 0.16 + 0.08 * b, fl)
        r0 = (0.0, fl)
        out = []
        for i, (x, y) in enumerate([r0, r1, r2, r3, r4, r5, r6, r7, r8]):
            if i >= 5 and out:
                x = min(x, out[-1][0] - 0.01) if i < 8 else 0.0
            if 2 <= i <= 6 and out:
                y = max(y, out[-1][1] + 0.004)
            if i == 8:
                y = max(y, out[-1][1] - 0.03)
            out.append((max(0.0, x), y))
        return out

    def side_x(self, z, y):
        ring = self.ring(z)
        for i in range(1, 8):
            (x0, y0), (x1, y1) = ring[i], ring[i + 1]
            if min(y0, y1) <= y <= max(y0, y1) and abs(y1 - y0) > 1e-6:
                return lerp(x0, x1, (y - y0) / (y1 - y0))
        return ring[3][0]


# ------------------------------------------------------------------ malzemeler
def new_mat(name, color, metal=0.0, rough=0.5, emit=None):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*color, 1.0)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1.0)
        b.inputs["Emission Strength"].default_value = 2.0
    return m


MATS = {}


def mats():
    MATS.update({
        "paint": new_mat("paint", (0.6, 0.05, 0.05), 0.5, 0.2),
        "glassd": new_mat("glassd", (0.012, 0.016, 0.02), 0.0, 0.04),
        "black": new_mat("black", (0.01, 0.01, 0.012), 0.2, 0.15),
        "trim": new_mat("trim", (0.02, 0.02, 0.022), 0.0, 0.55),
        "carbon": new_mat("carbon", (0.03, 0.032, 0.036), 0.4, 0.3),
        "mesh": new_mat("mesh", (0.01, 0.01, 0.01), 0.0, 0.6),
        "chrome": new_mat("chrome", (0.85, 0.86, 0.88), 1.0, 0.1),
        "housing": new_mat("housing", (0.02, 0.022, 0.026), 0.8, 0.12),
        "led": new_mat("led", (1, 1, 1), 0.0, 0.2, emit=(1, 1, 1)),
        "drl": new_mat("drl", (0.9, 0.95, 1), 0.0, 0.2, emit=(0.9, 0.95, 1)),
        "tail": new_mat("tail", (1, 0.05, 0.03), 0.0, 0.2, emit=(1, 0.05, 0.03)),
        "lens": new_mat("lens", (0.25, 0.01, 0.01), 0.3, 0.08),
        "amber": new_mat("amber", (0.9, 0.4, 0.02), 0.2, 0.15),
        "plate": new_mat("plate", (0.85, 0.86, 0.85), 0.0, 0.4),
        "plateb": new_mat("plateb", (0.03, 0.12, 0.6), 0.0, 0.4),
        "liner": new_mat("liner", (0.012, 0.012, 0.014), 0.0, 0.95),
        "under": new_mat("under", (0.02, 0.02, 0.022), 0.0, 0.8),
        "tonneau": new_mat("tonneau", (0.025, 0.025, 0.028), 0.0, 0.75),
        "interior": new_mat("interior", (0.035, 0.035, 0.04), 0.0, 0.7),
        "seat": new_mat("seat", (0.05, 0.045, 0.045), 0.0, 0.85),
        "accent": new_mat("accent", (0.7, 0.1, 0.05), 0.0, 0.5),
        "screen": new_mat("screen", (0.05, 0.1, 0.16), 0.0, 0.2, emit=(0.1, 0.25, 0.45)),
        "tyre": new_mat("tyre", (0.03, 0.03, 0.03), 0.0, 0.9),
    })


def link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def mesh_obj(name, verts, faces, mat_idx=None, mat_list=None, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    link(ob)
    if mat_list:
        for mn in mat_list:
            ob.data.materials.append(MATS[mn])
    if mat_idx is not None:
        for i, p in enumerate(me.polygons):
            p.material_index = mat_idx[i]
    for p in me.polygons:
        p.use_smooth = smooth
    return ob


def apply_mods(ob):
    bpy.context.view_layer.objects.active = ob
    for o in bpy.context.view_layer.objects:
        o.select_set(o == ob)
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)


def recalc_normals(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(ob.data)
    bm.free()


# ------------------------------------------------------------------ gövde kafesi
def stations(c):
    zF, zR = c["zF"], c["zR"]
    st = [zF, zF - 0.015, zF - 0.045, zF - 0.09, zF - 0.15, zF - 0.23, zF - 0.33]
    z = zF - 0.45
    while z > zR + 0.45:
        st.append(z)
        z -= 0.16
    st += [zR + 0.33, zR + 0.23, zR + 0.15, zR + 0.09, zR + 0.045, zR + 0.015, zR]
    for k in ("zc", "zA", "zE", "zD"):
        st.append(c[k])
    st.append(c["zc"] - 0.12)
    st.append(c["zA"] + 0.1)
    if c["kind"] == "pickup":
        st += [c["zD"] + 0.04, c["zD"] - 0.03, c["zD"] - 0.08]
    st = sorted(set(round(s, 4) for s in st if zR <= s <= zF), reverse=True)
    out = [st[0]]
    for s in st[1:]:
        if out[-1] - s > 0.012:
            out.append(s)
    out[-1] = zR
    return out


def build_body(c, sh):
    yg = c["yg"]
    sts = stations(c)
    NR = 9
    verts = []
    for z in sts:
        for (x, y) in sh.ring(z):
            verts.append(G(x, y + yg, z))
    ns = len(sts)
    faces, mi = [], []
    for si in range(ns - 1):
        zm = 0.5 * (sts[si] + sts[si + 1])
        for b in range(NR - 1):
            a0 = si * NR + b
            faces.append((a0, a0 + 1, a0 + NR + 1, a0 + NR))
            m = 0
            if b == 0:
                m = 1
            elif c["kind"] == "pickup" and b >= 6 and c["zR"] + 0.03 < zm < c["zD"] - 0.06:
                m = 2
            mi.append(m)
    faces.append(tuple(range(NR - 1, -1, -1)))
    mi.append(0)
    last = (ns - 1) * NR
    faces.append(tuple(last + i for i in range(NR)))
    mi.append(0)
    ob = mesh_obj("Body", verts, faces, mi, ["paint", "under", "tonneau"])
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    cl = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge")
    b = c["box"]
    for e in bm.edges:
        i0, i1 = e.verts[0].index, e.verts[1].index
        r0, r1 = i0 % NR, i1 % NR
        s0, s1 = i0 // NR, i1 // NR
        if r0 == r1 and s0 != s1:
            cab = sh.cab(sts[min(s0, s1)])
            if r0 == 4:
                e[cl] = min(1.0, 0.75 + 0.2 * b)
            elif r0 == 2:
                e[cl] = 0.5
            elif r0 == 6:
                e[cl] = min(1.0, lerp(0.45, 0.75, cab) + 0.2 * b)
            elif r0 == 5:
                e[cl] = min(1.0, 0.4 + 0.5 * b)
            elif r0 == 7:
                e[cl] = 0.25 + 0.6 * b * cab
            elif r0 == 1:
                e[cl] = 0.3
        elif s0 == s1 and (s0 == 0 or s0 == ns - 1):
            e[cl] = min(1.0, 0.5 + 0.45 * b)
        elif c["kind"] == "pickup" and s0 == s1 and abs(sts[s0] - c["zD"]) < 0.035 and min(r0, r1) >= 5:
            e[cl] = 0.9
    bm.to_mesh(me)
    bm.free()
    mir = ob.modifiers.new("mir", "MIRROR")
    mir.use_clip = True
    mir.use_mirror_merge = True
    mir.merge_threshold = 0.001
    sub = ob.modifiers.new("sub", "SUBSURF")
    sub.levels = 2
    sub.render_levels = 2
    apply_mods(ob)
    recalc_normals(ob)
    return ob


def cut_arches(body, c, sh):
    ra = c["r"] + c["rad"]
    cutters = []
    for zw, xw in ((c["zfa"], c["xf"]), (c["zra"], c["xr"])):
        for sd in (-1, 1):
            bpy.ops.mesh.primitive_cylinder_add(vertices=72, radius=ra, depth=0.9, location=G(sd * (xw + 0.3), YC, zw),
                                                rotation=(0, math.pi / 2, 0))
            cutters.append(bpy.context.active_object)
    for cu in cutters[1:]:
        bo = cutters[0].modifiers.new("u", "BOOLEAN")
        bo.operation = "UNION"
        bo.object = cu
    apply_mods(cutters[0])
    for cu in cutters[1:]:
        bpy.data.objects.remove(cu)
    bo = body.modifiers.new("arch", "BOOLEAN")
    bo.operation = "DIFFERENCE"
    bo.object = cutters[0]
    bo.solver = "EXACT"
    apply_mods(body)
    bpy.data.objects.remove(cutters[0])
    parts = []
    for zw, xw in ((c["zfa"], c["xf"]), (c["zra"], c["xr"])):
        for sd in (-1, 1):
            verts, faces = [], []
            n = 28
            x0, x1 = xw - 0.17, c["hw"] + 0.01
            for i in range(n + 1):
                a = math.radians(-15 + 210 * i / n)
                y = YC + (ra + 0.01) * math.sin(a)
                z = zw + (ra + 0.01) * math.cos(a)
                xe = max(x0 + 0.03, min(x1, sh.side_x(z, y - c["yg"]) - 0.012))
                verts.append(G(sd * x0, y, z))
                verts.append(G(sd * xe, y, z))
            for i in range(n):
                faces.append((2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) if sd > 0 else (2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
            ci = len(verts)
            verts.append(G(sd * x0, YC, zw))
            for i in range(n):
                faces.append((ci, 2 * i + 2, 2 * i) if sd > 0 else (ci, 2 * i, 2 * i + 2))
            parts.append(mesh_obj("Liner", verts, faces, [0] * len(faces), ["liner"], smooth=False))
    return parts


# ------------------------------------------------------------------ yüzeye oturan parçalar (ışın izdüşümü)
TARGET = {}


def basis(d):
    d = Vector(d).normalized()
    up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((0, 0, 1))
    e1 = up.cross(d).normalized()
    e2 = d.cross(e1).normalized()
    return d, e1, e2


def _inside(u, v, poly):
    ins = False
    n = len(poly)
    for i in range(n):
        (x0, y0), (x1, y1) = poly[i], poly[(i + 1) % n]
        if (y0 > v) != (y1 > v):
            if u < x0 + (v - y0) * (x1 - x0) / (y1 - y0):
                ins = not ins
    return ins


def decal(name, pts, mat, d, offset=0.004, depth=0.0):
    """pts: Godot koordinatlarında yaklaşık yüzey noktaları (sıralı dış hat). d: izdüşüm yönü (Godot).
    Hat d'ye dik düzlemde üçgenlenir (iç ızgara noktalarıyla), her nokta d yönünde gövdeye ışınla oturtulur."""
    target = TARGET["body"]
    dv, e1, e2 = basis(d)
    P = [Vector(p) for p in pts]
    p2 = [(p.dot(e1), p.dot(e2)) for p in P]
    dep = [p.dot(dv) for p in P]
    dmin, dmax = min(dep) - 0.35, max(dep) + 0.35
    us = [a for a, _ in p2]
    vs = [b for _, b in p2]
    size = min(max(us) - min(us), max(vs) - min(vs))
    per = sum(math.dist(p2[i], p2[(i + 1) % len(p2)]) for i in range(len(p2)))
    sp = max(0.012, min(0.07, size / 4.0, per / 24.0))
    dense = []
    for i in range(len(p2)):
        a, b = p2[i], p2[(i + 1) % len(p2)]
        k = max(1, int(math.dist(a, b) / sp))
        for j in range(k):
            t = j / k
            dense.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    if len(dense) < 3:
        return None
    n = len(dense)
    pts2 = list(dense)
    u = min(us) + sp * 0.5
    while u < max(us):
        v = min(vs) + sp * 0.5
        while v < max(vs):
            if _inside(u, v, dense) and min(math.dist((u, v), q) for q in dense) > 0.45 * sp:
                pts2.append((u, v))
            v += sp
        u += sp
    vc = [Vector(q) for q in pts2]
    edges = [(i, (i + 1) % n) for i in range(n)]
    res = geometry.delaunay_2d_cdt(vc, edges, [list(range(n))], 1, 1e-6)
    ov, of = res[0], res[2]
    if not of:
        return None
    verts = [G(*(e1 * q.x + e2 * q.y)) for q in ov]
    ob = mesh_obj(name, verts, [list(f) for f in of], [0] * len(of), [mat], smooth=True)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    dirb = Vector(G(dv.x, dv.y, dv.z))
    inv = target.matrix_world.inverted()
    miss = []
    for vv in bm.verts:
        start = vv.co - dirb * 8.0
        ok, loc, nrm, _ = target.ray_cast(inv @ start, dirb, distance=16.0)
        if ok:
            wl = target.matrix_world @ loc
            gd = Vector((wl.x, wl.z, -wl.y)).dot(dv)
            if dmin <= gd <= dmax:
                vv.co = wl + nrm.normalized() * offset
                continue
        miss.append(vv)
    if miss:
        bmesh.ops.delete(bm, geom=miss, context="VERTS")
    if not bm.faces:
        bm.free()
        bpy.data.objects.remove(ob)
        return None
    bm.normal_update()
    tot = Vector((0, 0, 0))
    for f in bm.faces:
        tot += f.normal * f.calc_area()
    if tot.dot(-dirb) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    bm.to_mesh(ob.data)
    bm.free()
    for p in ob.data.polygons:
        p.use_smooth = True
    if depth > 0:
        so = ob.modifiers.new("so", "SOLIDIFY")
        so.thickness = depth
        so.offset = 1.0
        apply_mods(ob)
    return ob


def tilt_dir(deg, front=True):
    """Önden (front) ya da arkadan bakan, yataydan deg derece aşağı eğik izdüşüm yönü."""
    t = math.radians(deg)
    return (0.0, -math.sin(t), -math.cos(t) if front else math.cos(t))


def side_pts(sh, poly, sd):
    yg = sh.c["yg"]
    return [(sd * sh.side_x(z, y), y + yg, z) for (z, y) in poly]


def mirror_x(pts):
    return [(-p[0], p[1], p[2]) for p in reversed(pts)]


def box(name, size, pos, mat, rot=(0, 0, 0), bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=G(*pos))
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = (size[0], size[2], size[1])
    ob.rotation_euler = (-rot[0], rot[1], rot[2])
    ob.data.materials.append(MATS[mat])
    if bevel > 0:
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        bv = ob.modifiers.new("bv", "BEVEL")
        bv.width = bevel
        bv.segments = 2
        apply_mods(ob)
    return ob


def cyl(name, r, h, pos, mat, axis="z", verts=24):
    rot = {"z": (math.pi / 2, 0, 0), "x": (0, math.pi / 2, 0), "y": (0, 0, 0)}[axis]
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=h, location=G(*pos), rotation=rot)
    ob = bpy.context.active_object
    ob.name = name
    ob.data.materials.append(MATS[mat])
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def circle(cx, cy, rx, ry, n=20, a0=0.0, a1=360.0):
    cnt = n if a1 - a0 >= 360 else n + 1
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(cnt)]


def ring2(cx, cy, r_out, r_in, a0, a1, n=20, sy=1.0):
    """İki yay arasındaki şerit (dış yay ileri, iç yay geri)."""
    return circle(cx, cy, r_out, r_out * sy, n, a0, a1) + list(reversed(circle(cx, cy, r_in, r_in * sy, n, a0, a1)))


def rrect(x0, y0, x1, y1, r, n=4):
    """Köşeleri yuvarlatılmış dikdörtgen."""
    r = max(0.0005, min(r, (x1 - x0) / 2 - 1e-4, (y1 - y0) / 2 - 1e-4))
    pts = []
    for (cx, cy, a) in ((x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180), (x1 - r, y0 + r, 270)):
        for i in range(n + 1):
            t = math.radians(a + 90 * i / n)
            pts.append((cx + r * math.cos(t), cy + r * math.sin(t)))
    return pts


# ------------------------------------------------------------------ camlar
def windows(c, sh, parts):
    yg = c["yg"]
    zc, zA, zE, zD, zR = c["zc"], c["zA"], c["zE"], c["zD"], c["zR"]
    kind, dlo = c["kind"], c["dlo"]
    ws = c["ws"]
    hgt, hood = c["height"], c["hood"]
    ang = math.degrees(math.atan2(hgt - hood, ws))
    # ön cam
    zb, zt = zc - 0.03, zA + 0.035
    xb = min(sh.ring(zb)[6][0] - 0.02, 0.86 * c["hw"] - 0.04 + 0.08 * c["box"])
    xt = sh.ring(zt)[7][0] - 0.035
    p = [(xb, sh.top(zb) + yg, zb), (xt, sh.top(zt) + yg, zt), (-xt, sh.top(zt) + yg, zt), (-xb, sh.top(zb) + yg, zb)]
    parts.append(decal("Windshield", p, "glassd", tilt_dir(90 - ang + 4), 0.006))
    # arka cam
    if kind == "pickup":
        zz = zE - 0.02
        yb, ytp = c["belt"] + 0.06, hgt - 0.12
        xw = sh.ring(zz)[7][0] - 0.12
        parts.append(decal("RearGlass", [(xw, ytp + yg, zz), (-xw, ytp + yg, zz), (-xw, yb + yg, zz), (xw, yb + yg, zz)],
                           "glassd", (0, 0, 1), 0.006))
    elif kind in ("hatch", "suv", "box", "wagon"):
        rs = (hgt - c["rdrop"] - c["deck"]) / max(0.05, zE - zD)
        rang = math.degrees(math.atan(rs))
        yb1 = c["belt"] + c["beltkick"] + 0.05
        xw0 = sh.ring(zE + 0.05)[7][0] - 0.05
        ytop = sh.top(zE - 0.02) - 0.04
        zb1 = zD + 0.03 + 0.6 * (zE - zD) * max(0.0, min(1.0, (yb1 - c["deck"]) / max(0.05, hgt - c["deck"])))
        pts = [(xw0, ytop + yg, zE), (-xw0, ytop + yg, zE), (-xw0 * 0.97, yb1 + yg, zb1), (xw0 * 0.97, yb1 + yg, zb1)]
        parts.append(decal("RearGlass", pts, "glassd", tilt_dir(max(5.0, 90 - rang), False), 0.006))
    else:
        rs = (hgt - c["rdrop"] - c["deck"]) / max(0.05, zE - zD)
        rang = math.degrees(math.atan(rs))
        z0 = zE - 0.03
        z1 = zD + (0.05 if zD - zR > 0.3 else 0.12)
        if dlo == "mid":
            z1 = zE - 0.45 * c["back"]
        xw0 = sh.ring(z0)[7][0] - 0.04
        xw1 = min(sh.ring(z1)[6][0] - 0.05, xw0 * 0.95)
        pts = [(xw0, sh.top(z0) + yg, z0), (-xw0, sh.top(z0) + yg, z0), (-xw1, sh.top(z1) + yg, z1),
               (xw1, sh.top(z1) + yg, z1)]
        parts.append(decal("RearGlass", pts, "glassd", tilt_dir(90 - rang + 2, False), 0.006))
        if c.get("louvres"):
            for k in range(5):
                zz = z1 - 0.06 - k * 0.07
                if zz < zR + 0.2:
                    break
                xw = 0.42 * c["hw"]
                q = [(xw, sh.top(zz) + yg, zz), (-xw, sh.top(zz) + yg, zz), (-xw, sh.top(zz - 0.035) + yg, zz - 0.035),
                     (xw, sh.top(zz - 0.035) + yg, zz - 0.035)]
                parts.append(decal("Louvre", q, "mesh", (0, -1, 0), 0.004))
    # yan camlar
    belt = sh.belt

    def top7(z):
        return sh.ring(z)[7][1] - 0.03

    zws_top = zA - 0.03
    za0 = zc - 0.34 * ws
    if kind == "box":
        za0 = zc - 0.12
        zws_top = zc - 0.12
    if kind in ("suv", "pickup"):
        za0 = zc - 0.22 * ws
    if dlo == "hatch":
        zr_top, zr_bot = zE + 0.18, zE + 0.45
    elif dlo in ("wagon", "suv"):
        zr_top, zr_bot = zE + 0.30, zE + 0.30
    elif dlo == "pickup":
        zr_top, zr_bot = zE + 0.08, zE + 0.08
    elif dlo == "mid":
        zr_top, zr_bot = zE, zE + 0.5
    elif dlo == "sedan":
        zr_top, zr_bot = zE - 0.05, zE + 0.06
    elif dlo == "slit":
        zr_top, zr_bot = zE + 0.2, zE + 0.35
    else:
        zr_top, zr_bot = zE - 0.08, zE + 0.3
    slit = 0.05 if dlo == "slit" else 0.0
    lift = 0.07 if dlo == "slit" else 0.0

    def dlo_poly(zf_top, zf_bot, zb_top, zb_bot, top_cut=0.0, bot_lift=0.0):
        pts = []
        n = 10
        for i in range(n + 1):
            z = lerp(zf_top, zb_top, i / n)
            pts.append((z, top7(z) - top_cut))
        for i in range(n + 1):
            z = lerp(zb_bot, zf_bot, i / n)
            pts.append((z, belt(z) + 0.012 + bot_lift))
        return pts

    polys = []
    if dlo == "box":
        zb1 = zc - 0.9
        zb2 = zb1 - 0.95
        polys.append(dlo_poly(zws_top, za0, zb1 + 0.05, zb1 + 0.05))
        polys.append(dlo_poly(zb1 - 0.05, zb1 - 0.05, zb2 + 0.05, zb2 + 0.05))
        polys.append(dlo_poly(zb2 - 0.07, zb2 - 0.07, zR + 0.16, zR + 0.16))
    elif c["doors"] == 4:
        zb_pil = lerp(zA, zE, 0.55 if dlo == "sedan" else 0.5)
        if dlo in ("wagon", "suv"):
            zb_pil = lerp(zA, zr_top, 0.5)
        polys.append(dlo_poly(zws_top, za0, zb_pil + 0.05, zb_pil + 0.05, slit, lift))
        polys.append(dlo_poly(zb_pil - 0.05, zb_pil - 0.05, zr_top, zr_bot, slit, lift))
        if dlo in ("wagon", "suv"):
            zq = max(zD + 0.1, zE - 0.1)
            polys.append(dlo_poly(zr_top - 0.07, zr_top - 0.07, zq, zq + 0.12))
    else:
        polys.append(dlo_poly(zws_top, za0, zr_top, zr_bot, slit, lift))
    for poly in polys:
        for sd in (1, -1):
            parts.append(decal("SideGlass", side_pts(sh, poly, sd), "glassd", (-sd, 0, 0), 0.006))
    if c.get("chrome_dlo"):
        for sd in (1, -1):
            z0, z1 = za0, zr_bot
            n = 12
            line = [(lerp(z0, z1, i / n), belt(lerp(z0, z1, i / n))) for i in range(n + 1)]
            pts = line + [(z, y - 0.02) for (z, y) in reversed(line)]
            parts.append(decal("BeltChrome", side_pts(sh, pts, sd), "chrome", (-sd, 0, 0), 0.004))
    if c.get("color_roof"):
        zz0, zz1 = zA - 0.05, zE + 0.05
        xw0, xw1 = sh.ring(zz0)[7][0] + 0.01, sh.ring(zz1)[7][0] + 0.01
        p = [(xw0, sh.top(zz0) + yg, zz0), (-xw0, sh.top(zz0) + yg, zz0), (-xw1, sh.top(zz1) + yg, zz1),
             (xw1, sh.top(zz1) + yg, zz1)]
        parts.append(decal("Roof", p, "black", (0, -1, 0), 0.003))


# ------------------------------------------------------------------ ön yüz
def front(c, sh, parts):
    yg = c["yg"]
    hw = c["hw"]
    zF = c["zF"]
    kind = c["kind"]
    head = c["head"]
    nose = c["nose"]
    fl = sh.floor(zF - 0.1)
    tall = kind in ("suv", "box", "pickup") or c["box"] > 0.7
    hy = nose - 0.02 if not tall else nose - 0.06
    hh = {"rect": 0.15, "round": 0.2 if tall else 0.15, "quad": 0.12}.get(head, c["headh"])
    xo = min(hw * c["nosew"] + 0.06 if not tall else hw * c["nosew"] - 0.06, hw - 0.07)
    xi = xo - {"round": 0.24 if tall else 0.22, "ev": 0.32, "rect": 0.34}.get(head, 0.36)
    fdir = tilt_dir(28 if not tall else 6)
    zz = zF - 0.05

    def P(poly, z=zz):
        return [(x, y + yg, z) for (x, y) in poly]

    def both(name, poly, mat, d, off=0.005):
        parts.append(decal(name, P(poly), mat, d, off))
        parts.append(decal(name, mirror_x(P(poly)), mat, d, off))

    yt, yb = hy, hy - hh
    if head == "round":
        if kind == "rr":
            # dik, oval far çamurluğun ucunda
            cx, cy, rr = c["xf"] + 0.02, nose, 0.105
            fd = tilt_dir(38)
            both("Head", circle(cx, cy, rr, rr * 0.85, 24), "housing", fd, 0.006)
            both("Drl", ring2(cx, cy, rr * 0.8, rr * 0.66, 15, 165, 20, 0.82), "drl", fd, 0.009)
            both("Led", circle(cx + 0.03, cy - 0.015, 0.026, 0.024, 12), "led", fd, 0.01)
            both("Led", circle(cx - 0.035, cy - 0.015, 0.026, 0.024, 12), "led", fd, 0.01)
        else:
            cx, cy = (xo + xi) / 2, (yt + yb) / 2
            rr = min((xo - xi) / 2, hh / 2) if not tall else hh / 2
            both("Head", circle(cx, cy, rr, rr, 24), "chrome" if tall else "housing", fdir, 0.005)
            both("Head", circle(cx, cy, rr * 0.84, rr * 0.84, 24), "housing", fdir, 0.007)
            both("Drl", ring2(cx, cy, rr * 0.74, rr * 0.6, 0, 359, 24), "drl", fdir, 0.009)
            both("Led", circle(cx, cy, rr * 0.36, rr * 0.36, 16), "led", fdir, 0.011)
            if kind == "box":
                for sd in (1, -1):
                    zi = c["zfa"] + 0.35
                    parts.append(box("Indicator", (0.12, 0.05, 0.12), (sd * (hw - 0.14), sh.top(zi) + yg + 0.025, zi),
                                     "amber", bevel=0.01))
    elif head == "quad":
        both("Head", rrect(xi, yb + 0.01, xo, yt, 0.03), "housing", fdir, 0.005)
        for k in range(2):
            cx = lerp(xi + 0.08, xo - 0.08, k)
            both("Led", circle(cx, (yt + yb) / 2 + 0.005, 0.05, 0.05, 18), "drl" if k == 0 else "led", fdir, 0.009)
    elif head == "rect":
        both("Head", rrect(xi, yb, xo, yt, 0.02), "housing", fdir, 0.005)
        both("Drl", [(xi + 0.02, yt - 0.02), (xo - 0.02, yt - 0.02), (xo - 0.02, yt - 0.04), (xi + 0.02, yt - 0.04)],
             "drl", fdir, 0.009)
        both("Drl", [(xo - 0.04, yt - 0.04), (xo - 0.02, yt - 0.04), (xo - 0.02, yb + 0.02), (xo - 0.04, yb + 0.02)],
             "drl", fdir, 0.009)
        for k in range(2):
            cx = lerp(xi + 0.08, xo - 0.12, k)
            both("Led", circle(cx, (yt + yb) / 2 - 0.01, 0.04, 0.04, 14), "led", fdir, 0.01)
    else:
        if head == "slim":
            hp = [(xi, yt - 0.4 * hh), (xo - 0.03, yt), (xo, yt - 0.2 * hh), (xo - 0.04, yb), (xi + 0.06, yb + 0.2 * hh)]
        elif head == "angry":
            hp = [(xi, yt - 0.2 * hh), (xo - 0.05, yt + 0.005), (xo, yt - 0.3 * hh), (xo - 0.06, yb - 0.01),
                  (xi + 0.12, yb + 0.15 * hh), (xi + 0.04, yt - 0.6 * hh)]
        elif head == "blade":
            hp = [(xi + 0.04, yt - 0.3 * hh), (xo, yt + 0.005), (xo - 0.02, yt - 0.3 * hh), (xo - 0.2, yb),
                  (xi + 0.06, yt - 0.6 * hh)]
        else:  # ev
            hp = [(xi, yt - 0.3 * hh), (xo - 0.04, yt), (xo, yt - 0.25 * hh), (xo - 0.06, yb + 0.2 * hh),
                  (xi + 0.08, yt - 0.6 * hh)]
        both("Head", hp, "housing", fdir, 0.005)
        ymax = max(p[1] for p in hp)
        if head == "blade":
            dr = [(xo - 0.02, yt - 0.006), (xo - 0.18, yt - 0.03), (xo - 0.12, yb + 0.02), (xo - 0.14, yb + 0.02),
                  (xo - 0.22, yt - 0.035), (xo - 0.02, yt - 0.017)]
            both("Drl", dr, "drl", fdir, 0.009)
        else:
            dr = [(xi + 0.03, yt - 0.037), (xo - 0.04, ymax - 0.008), (xo - 0.04, ymax - 0.02), (xi + 0.03, yt - 0.05)]
            both("Drl", dr, "drl", fdir, 0.009)
            if head != "ev":
                for k in range(2):
                    cx = lerp(xi + 0.12, xo - 0.08, k)
                    both("Led", rrect(cx - 0.03, yb + 0.03, cx + 0.03, yb + 0.055, 0.01), "led", fdir, 0.01)
    # ızgara, hava girişleri
    gr = c["grille"]
    ytop_g = nose - 0.06 if not tall else hy - 0.03
    yb0 = fl + 0.05
    fd = (0, 0, -1)
    if gr == "truck":
        gw = min(xi - 0.03, hw * 0.62) if tall else hw * 0.42
        yb1 = (fl + 0.3) if tall else fl + 0.14
        yt1 = ytop_g if tall else nose - 0.12
        parts.append(decal("Grille", P(rrect(-gw, yb1, gw, yt1, 0.03)), "chrome", fd, 0.004))
        parts.append(decal("Grille", P(rrect(-gw + 0.03, yb1 + 0.03, gw - 0.03, yt1 - 0.03, 0.02)), "mesh", fd, 0.006))
        nb = 3 if tall else 2
        for k in range(nb):
            yy = lerp(yb1 + 0.04, yt1 - 0.04, (k + 0.5) / nb)
            parts.append(decal("GrilleBar", P([(-gw + 0.03, yy + 0.012), (gw - 0.03, yy + 0.012), (gw - 0.03, yy - 0.012),
                                               (-gw + 0.03, yy - 0.012)]), "chrome" if tall else "black", fd, 0.008))
        if tall:
            parts.append(decal("Intake", P(rrect(-hw * 0.6, fl + 0.06, hw * 0.6, fl + 0.22, 0.03)), "mesh", fd, 0.004))
            parts.append(decal("Skid", P(rrect(-hw * 0.4, fl + 0.0, hw * 0.4, fl + 0.07, 0.02)), "chrome", fd, 0.005))
        else:
            parts.append(decal("Intake", P(rrect(-hw * 0.6, yb0, hw * 0.6, yb0 + 0.1, 0.03)), "mesh", fd, 0.004))
    elif gr == "bar":
        parts.append(decal("Grille", P(rrect(-xi + 0.03, nose - 0.2, xi - 0.03, nose - 0.08, 0.03)), "mesh", fd, 0.004))
        parts.append(decal("Intake", P(rrect(-hw * 0.55, yb0, hw * 0.55, yb0 + 0.12, 0.03)), "mesh", fd, 0.004))
    elif gr == "split":
        for sd in (1, -1):
            gp = [(sd * x, y) for (x, y) in rrect(0.03, nose - 0.21, 0.2, nose - 0.06, 0.045)]
            parts.append(decal("Grille", P(gp), "chrome", fd, 0.004))
            gi = [(sd * x, y) for (x, y) in rrect(0.045, nose - 0.195, 0.185, nose - 0.075, 0.035)]
            parts.append(decal("Grille", P(gi), "mesh", fd, 0.006))
        parts.append(decal("Intake", P(rrect(-hw * 0.62, yb0, hw * 0.62, yb0 + 0.15, 0.03)), "mesh", fd, 0.004))
    elif gr == "shield":
        gp = [(0, yb0 + 0.12), (0.09, nose - 0.17), (0.08, nose - 0.05), (-0.08, nose - 0.05), (-0.09, nose - 0.17)]
        parts.append(decal("Grille", P(gp), "chrome", fd, 0.004))
        parts.append(decal("Grille", P([(x * 0.8, y + 0.01) for (x, y) in gp]), "mesh", fd, 0.006))
        for sd in (1, -1):
            parts.append(decal("Intake", P([(sd * x, y) for (x, y) in rrect(0.14, yb0, hw * 0.62, yb0 + 0.14, 0.03)]),
                               "mesh", fd, 0.004))
    elif gr == "trap":
        k = hw / 0.95
        gp = [(-0.3 * k, nose - 0.08), (0.3 * k, nose - 0.08), (0.36 * k, yb0 + 0.04), (0.3 * k, yb0), (-0.3 * k, yb0),
              (-0.36 * k, yb0 + 0.04)]
        parts.append(decal("Frame", P([(x * 1.05, y + (0.012 if y > yb0 + 0.1 else -0.012)) for (x, y) in gp]),
                           "chrome" if kind != "mid" else "black", fd, 0.0025))
        parts.append(decal("Grille", P(gp), "mesh", fd, 0.005))
    elif gr == "horseshoe":
        gp = [(0.13 * math.cos(math.radians(a)), nose - 0.17 + 0.1 * math.sin(math.radians(a))) for a in range(0, 181, 15)]
        gp += [(-0.13, yb0 + 0.12), (-0.1, yb0 + 0.04), (0.1, yb0 + 0.04), (0.13, yb0 + 0.12)]
        parts.append(decal("Grille", P(gp), "chrome", fd, 0.004))
        parts.append(decal("Grille", P([(x * 0.85, y * 0.99 + 0.006) for (x, y) in gp]), "mesh", fd, 0.006))
        for sd in (1, -1):
            parts.append(decal("Intake", P([(sd * x, y) for (x, y) in rrect(0.2, yb0, hw * 0.8, yb0 + 0.16, 0.04)]),
                               "mesh", fd, 0.004))
    elif gr == "mesh":
        if tall:
            ip = rrect(-hw * 0.55, fl + 0.22, hw * 0.55, ytop_g - 0.02, 0.04)
        else:
            ip = [(-hw * 0.55, yb0 + 0.17), (hw * 0.55, yb0 + 0.17), (hw * 0.62, yb0 + 0.02), (hw * 0.56, yb0),
                  (-hw * 0.56, yb0), (-hw * 0.62, yb0 + 0.02)]
        parts.append(decal("Intake", P(ip), "mesh", fd, 0.004))
    elif gr == "closed":
        parts.append(decal("Intake", P(rrect(-hw * 0.5, yb0, hw * 0.5, yb0 + 0.09, 0.03)), "mesh", fd, 0.004))
    if kind in ("mid", "fr", "rr") and gr != "horseshoe" and c.get("intakes"):
        for sd in (1, -1):
            ip = [(hw * 0.68, yb0 + 0.16), (hw * 0.9, yb0 + 0.19), (hw * 0.92, yb0 + 0.02), (hw * 0.68, yb0 + 0.0)]
            parts.append(decal("SideIntake", P([(sd * x, y) for (x, y) in ip]), "mesh", fd, 0.004))
    if tall and kind != "box":
        for sd in (1, -1):
            parts.append(decal("Fog", P(rrect(sd * hw * 0.72 - 0.06, fl + 0.12, sd * hw * 0.72 + 0.06, fl + 0.16, 0.015)),
                               "led", fd, 0.006))
    if c.get("plate"):
        py = (fl + 0.18) if not tall else fl + 0.12
        if kind == "mid":
            py = yb0 + 0.05
        parts.append(decal("Plate", P(rrect(-0.26, py, 0.26, py + 0.11, 0.01)), "plate", fd, 0.009))
        parts.append(decal("PlateB", P(rrect(-0.255, py + 0.005, -0.215, py + 0.105, 0.005)), "plateb", fd, 0.011))
    if c.get("splitter"):
        parts.append(box("Splitter", (2 * hw * 0.86, 0.015, 0.2), (0, fl + yg - 0.01, zF - 0.12), "carbon", bevel=0.004))
    if c.get("vents"):
        for sd in (1, -1):
            zz0, zz1 = c["zfa"] + 0.15, c["zfa"] - 0.15
            x0, x1 = 0.22, 0.42
            pts = [(sd * x0, sh.top(zz0) + yg, zz0), (sd * x1, sh.top(zz0) + yg, zz0), (sd * x1, sh.top(zz1) + yg, zz1),
                   (sd * x0, sh.top(zz1) + yg, zz1)]
            parts.append(decal("Vent", pts, "mesh", (0, -1, 0), 0.004))
    if c.get("scoop"):
        zz2 = lerp(c["zfa"], c["zc"], 0.4)
        y = sh.top(zz2) + yg
        parts.append(box("Scoop", (0.5, 0.07, 0.42), (0, y + 0.02, zz2), "paint", bevel=0.025))
        parts.append(box("ScoopIn", (0.4, 0.045, 0.02), (0, y + 0.03, zz2 + 0.205), "mesh"))


# ------------------------------------------------------------------ yan
def side(c, sh, parts):
    yg = c["yg"]
    zfa, zra = c["zfa"], c["zra"]
    r = c["r"] + c["rad"]
    kind = c["kind"]
    belt = sh.belt
    for sd in (1, -1):
        d = (-sd, 0, 0)
        zf = c["zc"] - (0.08 if kind == "box" else 0.12)
        if c["doors"] == 4:
            zb = lerp(c["zA"], c["zE"], 0.52)
            seams = [zf, zb, (c["zE"] + 0.05) if kind == "pickup" else zb - 0.92]
        else:
            seams = [zf, zf - min(1.25, max(0.95, c["zc"] - c["zE"] - 0.1))]
        ybot = sh.floor(0.0) + 0.11
        for zs in seams:
            ytop = belt(zs) - 0.01
            poly = [(zs + 0.003, ybot), (zs - 0.003, ybot), (zs - 0.003 + 0.02, ytop), (zs + 0.003 + 0.02, ytop)]
            parts.append(decal("Seam", side_pts(sh, poly, sd), "black", d, 0.0018))
        hz = [seams[0] - 0.62] if c["doors"] == 2 else [seams[0] - 0.55, seams[1] - 0.55]
        for zh in hz:
            yh = belt(zh) - 0.07
            parts.append(decal("Handle", side_pts(sh, rrect(zh - 0.1, yh - 0.012, zh + 0.1, yh + 0.012, 0.01), sd),
                               "chrome" if kind != "mid" else "black", d, 0.0025))
        y0 = sh.floor(0.0) + 0.06
        if c.get("skirt"):
            parts.append(decal("Skirt", side_pts(sh, [(zfa - r - 0.05, y0 + 0.07), (zra + r + 0.05, y0 + 0.08),
                                                       (zra + r + 0.05, y0), (zfa - r - 0.05, y0)], sd), "carbon", d,
                               0.002, depth=0.02))
        if c.get("cladding"):
            for zw in (zfa, zra):
                arc = []
                for k in range(15):
                    a = math.radians(-8 + 196 * k / 14)
                    arc.append((zw + (r + 0.07) * math.cos(a), YC - yg + (r + 0.07) * math.sin(a)))
                for k in range(14, -1, -1):
                    a = math.radians(-8 + 196 * k / 14)
                    arc.append((zw + (r + 0.005) * math.cos(a), YC - yg + (r + 0.005) * math.sin(a)))
                parts.append(decal("Cladding", side_pts(sh, arc, sd), "trim", d, 0.005))
            parts.append(decal("LowClad", side_pts(sh, [(zfa - r, y0 + 0.16), (zra + r, y0 + 0.16), (zra + r, y0),
                                                        (zfa - r, y0)], sd), "trim", d, 0.0035))
        if c.get("side_vent"):
            if kind == "mid":
                zi = zra + r + 0.08
                yb = sh.floor(zi) + 0.28
                yt = belt(zi + 0.4) - 0.06
                ip = [(zi + 0.62, yt), (zi + 0.02, yt - 0.04), (zi, yb), (zi + 0.3, yb + 0.02)]
                if c["grille"] == "horseshoe":
                    ip = [(zi + 0.75, yt + 0.02), (zi + 0.6, yt + 0.02), (zi + 0.55, yb + 0.05), (zi + 0.7, yb + 0.02)]
                    scv = [(zi + 0.95, yt + 0.06), (zi + 0.8, yt + 0.08), (zi + 0.62, yt - 0.1), (zi + 0.62, yb + 0.02),
                           (zi + 0.8, yb - 0.04), (zi + 0.83, yb - 0.02), (zi + 0.68, yb + 0.04), (zi + 0.68, yt - 0.1),
                           (zi + 0.84, yt + 0.04), (zi + 0.95, yt + 0.03)]
                    parts.append(decal("SideC", side_pts(sh, scv, sd), "chrome", d, 0.003))
                parts.append(decal("SideScoop", side_pts(sh, ip, sd), "mesh", d, 0.003))
            else:
                zv = zfa - r - 0.08
                yv = belt(zv) - 0.14
                parts.append(decal("FenderVent", side_pts(sh, [(zv, yv + 0.06), (zv - 0.24, yv + 0.04),
                                                               (zv - 0.24, yv + 0.01), (zv, yv - 0.02)], sd),
                                   "mesh", d, 0.003))
        if kind != "mid":
            zs = zfa - r - 0.1
            ys = belt(zs) - 0.1
            parts.append(decal("SideMarker", side_pts(sh, rrect(zs - 0.05, ys - 0.01, zs, ys + 0.01, 0.008), sd),
                               "amber", d, 0.003))


# ------------------------------------------------------------------ arka yüz
def rear(c, sh, parts):
    yg = c["yg"]
    hw = c["hw"]
    zR = c["zR"]
    kind = c["kind"]
    st = c["tail_s"]
    tail = c["tail"]
    fl = sh.floor(zR + 0.1)
    rd = (0, 0, 1)
    zz = zR + 0.05
    tall = kind in ("suv", "box", "pickup")

    def P(poly):
        return [(x, y + yg, zz) for (x, y) in poly]

    def both(name, poly, mat, d=rd, off=0.005):
        parts.append(decal(name, P(poly), mat, d, off))
        parts.append(decal(name, mirror_x(P(poly)), mat, d, off))

    hwr = hw * c["tailw"]
    yl = tail - (0.09 if not tall else 0.22)
    if kind == "pickup":
        yl = tail - 0.12
    if kind == "box":
        yl = tail - 0.75
    xo = hwr + 0.02
    dt = tilt_dir(15, False)
    if st == "bar":
        both("TailLens", [(0.0, yl + 0.03), (xo, yl + 0.035), (xo, yl - 0.03), (0.0, yl - 0.025)], "lens", dt, 0.005)
        parts.append(decal("Tail", P([(-xo + 0.02, yl + 0.012), (xo - 0.02, yl + 0.012), (xo - 0.02, yl - 0.002),
                                      (-xo + 0.02, yl - 0.002)]), "tail", dt, 0.008))
        both("TailLed", rrect(xo - 0.32, yl - 0.022, xo - 0.04, yl + 0.024, 0.015), "tail", dt, 0.009)
    elif st in ("round2", "round1", "ring"):
        n = 2 if st == "round2" else 1
        rr = 0.07 if st != "ring" else 0.1
        for k in range(n):
            cx = xo - 0.1 - k * 0.19 - (0.02 if st == "ring" else 0.0)
            both("TailLens", circle(cx, yl - 0.01, rr, rr * 0.95, 20), "lens", rd, 0.005)
            if st == "ring":
                for a0 in (0, 180):
                    both("TailLed", ring2(cx, yl - 0.01, rr * 0.9, rr * 0.68, a0, a0 + 180, 24, 0.95), "tail", rd, 0.008)
            else:
                both("TailLed", ring2(cx, yl - 0.01, rr * 0.8, rr * 0.55, 0, 180, 20, 0.94), "tail", rd, 0.008)
                both("TailLed", circle(cx, yl - 0.01, rr * 0.3, rr * 0.3, 12), "tail", rd, 0.008)
    elif st == "tri":
        both("TailLens", rrect(xo - 0.34, yl - 0.09, xo - 0.02, yl + 0.03, 0.02), "lens", rd, 0.005)
        for k in range(3):
            cx = xo - 0.07 - k * 0.1
            both("TailLed", rrect(cx - 0.022, yl - 0.08, cx + 0.022, yl + 0.02, 0.008), "tail", rd, 0.008)
    elif st == "c":
        both("TailLens", [(xo - 0.32, yl + 0.03), (xo, yl + 0.035), (xo, yl - 0.08), (xo - 0.2, yl - 0.07),
                          (xo - 0.2, yl - 0.02), (xo - 0.32, yl - 0.015)], "lens", dt, 0.005)
        both("TailLed", [(xo - 0.3, yl + 0.02), (xo - 0.02, yl + 0.025), (xo - 0.02, yl - 0.07), (xo - 0.05, yl - 0.07),
                         (xo - 0.05, yl + 0.0), (xo - 0.3, yl + 0.005)], "tail", dt, 0.008)
    elif st == "block":
        h = 0.2 if not tall else 0.3
        if kind == "box":
            both("TailLens", rrect(xo - 0.14, yl - 0.05, xo - 0.01, yl + 0.3, 0.02), "lens", rd, 0.005)
            both("TailLed", rrect(xo - 0.12, yl + 0.18, xo - 0.03, yl + 0.27, 0.01), "tail", rd, 0.008)
            both("TailLed", rrect(xo - 0.12, yl - 0.03, xo - 0.03, yl + 0.04, 0.01), "amber", rd, 0.008)
        else:
            both("TailLens", rrect(xo - 0.3, yl - h + 0.05, xo - 0.01, yl + 0.04, 0.03), "lens", dt, 0.005)
            both("TailLed", rrect(xo - 0.27, yl - 0.015, xo - 0.04, yl + 0.015, 0.012), "tail", dt, 0.008)
            both("TailLed", rrect(xo - 0.14, yl - h + 0.08, xo - 0.04, yl - 0.04, 0.012), "tail", dt, 0.008)
    else:  # slim
        both("TailLens", [(xo - 0.42, yl + 0.02), (xo, yl + 0.035), (xo, yl - 0.04), (xo - 0.4, yl - 0.005)], "lens", dt,
             0.005)
        both("TailLed", [(xo - 0.4, yl + 0.01), (xo - 0.02, yl + 0.024), (xo - 0.02, yl + 0.008), (xo - 0.4, yl - 0.004)],
             "tail", dt, 0.008)
    py = fl + (0.3 if (tall or kind == "mid") else 0.22)
    if kind == "box":
        py = fl + 0.22
    if c.get("plate"):
        parts.append(decal("Plate", P(rrect(-0.26, py, 0.26, py + 0.11, 0.01)), "plate", rd, 0.009))
        parts.append(decal("PlateB", P(rrect(-0.255, py + 0.005, -0.215, py + 0.105, 0.005)), "plateb", rd, 0.011))
    dy1 = fl + (0.14 if not tall else 0.08)
    dif = [(-hwr * 0.8, dy1), (hwr * 0.8, dy1), (hwr * 0.85, fl - 0.02), (-hwr * 0.85, fl - 0.02)]
    parts.append(decal("Diffuser", P(dif), "mesh" if not tall else "trim", rd, 0.004))
    nf = c["fins"]
    for k in range(nf):
        fx = 0.0 if nf == 1 else -0.6 * hwr + k * 1.2 * hwr / (nf - 1)
        parts.append(box("Fin", (0.012, 0.11, 0.3), (fx, fl + yg + 0.035, zR + 0.12), "carbon"))
    empties = []
    ex = c["ex"]
    if ex:
        x0, er = ex[0], ex[1]
        n = ex[2] if len(ex) > 2 else 1
        sidex = len(ex) > 3
        ey = (c["exy"] if c["exy"] is not None else 0.07) + fl
        if n == 1:
            xs = [x0, -x0] if x0 > 0 else [0.0]
        elif n == 2:
            xs = [x0, x0 + 2.4 * er, -x0, -x0 - 2.4 * er] if x0 > 0.05 else [-1.3 * er, 1.3 * er]
        elif n == 3:
            xs = [-2.3 * er, 0.0, 2.3 * er] if x0 < 0.05 else [x0, -x0]
        else:
            xs = [-3.4 * er, -1.15 * er, 1.15 * er, 3.4 * er]
        for i, x in enumerate(xs):
            if sidex:
                parts.append(cyl("Exhaust", er, 0.2, (x, ey + yg, zR + 0.12), "chrome", "z", 18))
                empties.append(((x, ey + yg, zR - 0.05), "EX_%d" % i))
                continue
            parts.append(cyl("Exhaust", er, 0.22, (x, ey + yg, zR + 0.06), "chrome", "z", 20))
            parts.append(cyl("ExhaustIn", er * 0.78, 0.02, (x, ey + yg, zR - 0.052), "under", "z", 20))
            empties.append(((x, ey + yg, zR - 0.08), "EX_%d" % i))
    if not empties:
        empties.append(((0.0, fl + yg + 0.1, zR - 0.06), "EX_0"))
    return empties


# ------------------------------------------------------------------ aynalar, kanat, ekler
def mirrors(c, sh, parts):
    yg = c["yg"]
    zm = c["zc"] - 0.2 * c["ws"] - 0.05 if c["kind"] != "box" else c["zc"] - 0.1
    x6 = sh.ring(zm)[6][0]
    y6 = sh.belt(zm) + yg
    big = c["kind"] in ("suv", "box", "pickup")
    sc = 1.25 if big else 1.0
    for sd in (1, -1):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=10, radius=0.07 * sc,
                                             location=G(sd * (x6 + 0.17 * sc), y6 + 0.06 * sc, zm - 0.04))
        m = bpy.context.active_object
        m.name = "Mirror"
        m.scale = (1.45, 0.8, 0.62 if not big else 0.8)
        m.rotation_euler = (0.0, 0.0, sd * 0.2)
        m.data.materials.append(MATS["paint" if c["kind"] != "pickup" else "trim"])
        for p in m.data.polygons:
            p.use_smooth = True
        parts.append(m)
        parts.append(box("MirrorGlass", (0.15 * sc, 0.06 * sc, 0.006),
                         (sd * (x6 + 0.17 * sc), y6 + 0.06 * sc, zm - 0.04 - 0.056 * sc), "chrome"))
        parts.append(box("MirrorArm", (0.12 * sc, 0.025, 0.05), (sd * (x6 + 0.07 * sc), y6 + 0.02, zm - 0.02), "black",
                         rot=(0, 0, sd * -0.3)))


def extrude_profile(name, prof, half_span, pos, mat, angle=0.0):
    verts, faces = [], []
    n = len(prof)
    ca, sa = math.cos(angle), math.sin(angle)
    for sd in (-1, 1):
        for (u, v) in prof:
            uu, vv = u * ca - v * sa, u * sa + v * ca
            verts.append(G(sd * half_span + pos[0], pos[1] + vv, pos[2] + uu))
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    faces.append(tuple(range(n - 1, -1, -1)))
    faces.append(tuple(n + i for i in range(n)))
    ob = mesh_obj(name, verts, faces, [0] * len(faces), [mat], smooth=False)
    recalc_normals(ob)
    return ob


def join(objs, name):
    objs = [o for o in objs if o is not None]
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    ob = bpy.context.active_object
    ob.name = name
    ob.data.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return ob


def wing_obj(c, sh, kind_w):
    yg = c["yg"]
    hw = c["hw"]
    zR = c["zR"]
    objs = []
    hatchy = c["kind"] in ("hatch", "wagon", "suv", "box")
    if kind_w == 1:
        if hatchy:
            z = c["zE"] + 0.02
            y = sh.top(z) + yg - 0.005
            prof = [(0.0, 0.0), (-0.06, 0.008), (-0.13, 0.004), (-0.15, -0.012), (-0.08, -0.02), (0.0, -0.02)]
            objs.append(extrude_profile("Wing1", prof, sh.ring(z)[7][0] - 0.02, (0, y - 0.01, z + 0.04), "paint"))
        else:
            z = zR + 0.12
            y = max(sh.top(z), sh.ring(z)[5][1]) + yg - 0.005
            prof = [(0.0, 0.0), (-0.05, 0.02), (-0.12, 0.035), (-0.15, 0.03), (-0.12, 0.012), (-0.04, -0.008)]
            objs.append(extrude_profile("Wing1", prof, 0.82 * hw * c["tailw"], (0, y, z + 0.05), "paint"))
    else:
        z = zR + 0.32 if not hatchy else c["zE"] - 0.1
        deck = sh.top(z) + yg
        y = deck + (0.28 if not hatchy else 0.12)
        prof = [(0.0, 0.0), (-0.07, 0.035), (-0.2, 0.05), (-0.32, 0.04), (-0.36, 0.028), (-0.28, 0.01), (-0.1, -0.01)]
        span = 0.9 * hw
        objs.append(extrude_profile("Wing2", prof, span, (0, y, z + 0.1), "carbon", angle=-0.1))
        for sd in (1, -1):
            objs.append(box("Wing2", (0.012, 0.18, 0.42), (sd * span, y + 0.02, z - 0.06), "carbon", bevel=0.003))
            objs.append(box("Wing2", (0.03, y - deck + 0.04, 0.1), (sd * 0.45 * hw, (y + deck) / 2, z - 0.02), "carbon",
                            bevel=0.004))
    return join(objs, "Wing%d" % kind_w)


def extras(c, sh, parts):
    yg = c["yg"]
    if c.get("fin"):
        verts = []
        n = 14
        z0, z1 = c["zE"] + 0.1, c["zR"] + 0.25
        for k in range(n + 1):
            t = k / n
            z = z0 + (z1 - z0) * t
            yb = sh.top(z) + yg - 0.01
            hgt = 0.12 * math.sin(math.pi * min(t * 1.2, 1.0) * 0.5) * (1.0 - 0.3 * t) + 0.005
            verts += [G(-0.006, yb, z), G(0.006, yb, z), G(0.004, yb + hgt, z), G(-0.004, yb + hgt, z)]
        faces = []
        for k in range(n):
            a = 4 * k
            for q in range(4):
                faces.append((a + q, a + (q + 1) % 4, a + 4 + (q + 1) % 4, a + 4 + q))
        parts.append(mesh_obj("SharkFin", verts, faces, [0] * len(faces), ["paint"], smooth=True))
    if c.get("rails"):
        for sd in (1, -1):
            z0, z1 = c["zA"] - 0.12, c["zE"] + 0.05
            zm = lerp(z0, z1, 0.5)
            x = sh.ring(zm)[7][0] - 0.06
            y = sh.top(zm) + yg + 0.03
            parts.append(box("Rail", (0.035, 0.035, z0 - z1), (sd * x, y, zm), "chrome" if c["kind"] != "suv" else "black",
                             bevel=0.008))
    if c.get("spare"):
        y = c["belt"] - 0.05 + yg
        parts.append(cyl("Spare", c["r"] + 0.02, 0.24, (0.0, y, c["zR"] - 0.1), "tyre", "z", 32))
        parts.append(cyl("SpareCap", c["r"] * 0.7, 0.03, (0.0, y, c["zR"] - 0.23), "chrome", "z", 32))
    if c.get("lightbar"):
        z = c["zA"] + 0.02
        y = sh.top(z) + yg + 0.03
        parts.append(box("LightBar", (0.9, 0.05, 0.06), (0, y, z), "black", bevel=0.01))
        for k in range(6):
            parts.append(box("LightBarLed", (0.11, 0.03, 0.01), (-0.35 + k * 0.14, y, z + 0.032), "led"))
    if c["kind"] == "pickup":
        zD, zR = c["zD"], c["zR"]
        zm = lerp(zD, zR, 0.5)
        for sd in (1, -1):
            x = sh.ring(zm)[6][0]
            y = sh.top(zm) + yg
            parts.append(box("BedRail", (0.05, 0.025, zD - zR - 0.1), (sd * (x + 0.02), y + 0.012, zm), "black"))
        parts.append(box("TailHandle", (0.22, 0.05, 0.01), (0, c["tail"] - 0.08 + yg, zR - 0.004), "black"))


def interior(c, sh):
    yg = c["yg"]
    hw = c["hw"]
    objs = []
    ex, ey, ez = c["eye"]
    fl = sh.floor(0.0) + yg + 0.1
    belt = sh.belt(ez) + yg
    w = 2 * (hw - c["tumble"] - 0.05)
    objs.append(box("Floor", (w, 0.04, 1.8), (0, fl, ez - 0.2), "interior"))
    zd = c["sw"][2] + 0.25
    objs.append(box("Dash", (w * 0.98, 0.2, 0.42), (0, belt - 0.07, zd), "interior", bevel=0.04))
    objs.append(box("Screen", (0.3, 0.12, 0.01), (0.0, belt + 0.02, zd - 0.215), "screen", rot=(0.4, 0, 0)))
    objs.append(box("Cluster", (0.24, 0.09, 0.01), (ex, belt + 0.03, zd - 0.215), "screen", rot=(0.5, 0, 0)))
    objs.append(box("Console", (0.22, 0.2, 1.0), (0, fl + 0.12, ez + 0.05), "interior", bevel=0.03))
    for sx in (ex, -ex):
        objs.append(box("Seat", (0.48, 0.12, 0.5), (sx, fl + 0.12, ez - 0.05), "seat", bevel=0.04))
        objs.append(box("SeatBack", (0.48, 0.62, 0.12), (sx, fl + 0.45, ez - 0.35), "seat", rot=(-0.28, 0, 0), bevel=0.04))
        for bx in (-0.22, 0.22):
            objs.append(box("Bolster", (0.07, 0.5, 0.14), (sx + bx, fl + 0.44, ez - 0.32), "accent", rot=(-0.28, 0, 0),
                            bevel=0.02))
    if c["doors"] == 4:
        objs.append(box("Bench", (w * 0.85, 0.14, 0.5), (0, fl + 0.13, ez - 0.95), "seat", bevel=0.04))
        objs.append(box("BenchBack", (w * 0.85, 0.5, 0.12), (0, fl + 0.42, ez - 1.22), "seat", rot=(-0.25, 0, 0),
                        bevel=0.04))
    else:
        objs.append(box("Bulkhead", (w * 0.95, 0.6, 0.06), (0, fl + 0.3, ez - 0.62), "interior"))
    return join(objs, "Interior")


def steering(c):
    bpy.ops.mesh.primitive_torus_add(major_radius=0.175, minor_radius=0.017, major_segments=40, minor_segments=10,
                                     location=(0, 0, 0))
    t = bpy.context.active_object
    t.data.materials.append(MATS["interior"])
    for p in t.data.polygons:
        p.use_smooth = True
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0))
    sp = bpy.context.active_object
    sp.scale = (0.34, 0.035, 0.02)
    sp.data.materials.append(MATS["interior"])
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.055, depth=0.05, location=(0, 0, 0))
    hub = bpy.context.active_object
    hub.data.materials.append(MATS["black"])
    # Blender XY düzlemi = Godot XZ; car_visual direksiyonu SteeringPivot'ta eğip konumlar.
    return join([t, sp, hub], "SteeringWheel")


# ------------------------------------------------------------------ önizleme (Cycles)
def preview(cid, c, outdir):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = int(os.environ.get("PREVIEW_SAMPLES", "16"))
    sc.cycles.device = "CPU"
    sc.render.resolution_x = int(os.environ.get("PREVIEW_W", "640"))
    sc.render.resolution_y = int(os.environ.get("PREVIEW_H", "360"))
    world = bpy.data.worlds.new("w")
    sc.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.6, 0.68, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    bpy.ops.mesh.primitive_plane_add(size=30, location=G(0, c["yg"], 0))
    bpy.context.active_object.data.materials.append(new_mat("ground", (0.25, 0.25, 0.26), 0.0, 0.6))
    for zw, xw in ((c["zfa"], c["xf"]), (c["zra"], c["xr"])):
        for sd in (-1, 1):
            cyl("Tyre", c["r"], 0.25, (sd * xw, YC, zw), "tyre", "x", 40)
            cyl("Rim", c["r"] * 0.68, 0.252, (sd * xw, YC, zw), "chrome", "x", 30)
    bpy.ops.object.light_add(type="SUN", location=(3, 3, 6))
    sun = bpy.context.active_object
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(40), math.radians(20), math.radians(30))
    cam_data = bpy.data.cameras.new("cam")
    cam = bpy.data.objects.new("cam", cam_data)
    link(cam)
    sc.camera = cam
    views = os.environ.get("PREVIEW_VIEWS", "fq,rq,side").split(",")
    for v in views:
        cam_data.lens = 50
        tgt = Vector(G(0, 0.65, 0))
        if v == "fq":
            pos = Vector(G(-5.0, 1.7, 6.2))
        elif v == "rq":
            pos = Vector(G(4.6, 1.9, -6.4))
        elif v == "side":
            pos = Vector(G(-10.5, 0.9, 0.0))
        elif v == "front":
            pos = Vector(G(0.0, 1.0, 9.0))
        elif v == "rear":
            pos = Vector(G(0.0, 1.2, -9.0))
        else:
            pos = Vector(G(0.01, 9.0, 0.0))
            tgt = Vector(G(0, 0, 0))
        cam.location = pos
        cam.rotation_euler = (tgt - pos).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(outdir, "%s_%s.png" % (cid, v))
        bpy.ops.render.render(write_still=True)


# ------------------------------------------------------------------ bir araç
def build_car(cid):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
    TARGET.clear()
    mats()
    c = spec(cid)
    sh = Shape(c)
    ez = lerp(c["zA"], c["zE"], 0.35 if c["roof"] > 0.6 else 0.45) - 0.05
    ez = min(ez, c["zc"] - 0.75)
    c["eye"] = (0.37 * c["hw"] - 0.05, c["height"] - 0.3 + c["yg"], ez)
    c["sw"] = (0.37 * c["hw"] - 0.05, sh.belt(c["zc"] - 0.4) - 0.07 + c["yg"], ez + 0.45)
    body = build_body(c, sh)
    TARGET["body"] = body
    parts = cut_arches(body, c, sh)
    windows(c, sh, parts)
    front(c, sh, parts)
    side(c, sh, parts)
    exs = rear(c, sh, parts)
    mirrors(c, sh, parts)
    extras(c, sh, parts)
    join([body] + [p for p in parts if p is not None], "Body")
    w1 = wing_obj(c, sh, 1)
    w2 = wing_obj(c, sh, 2)
    inter = interior(c, sh)
    sw = steering(c)
    for (pos, name) in exs + [(c["eye"], "Eye"), (c["sw"], "SteeringPivot")]:
        e = bpy.data.objects.new(name, None)
        e.location = G(*pos)
        link(e)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
    pdir = os.environ.get("PREVIEW_DIR")
    if pdir:
        os.makedirs(pdir, exist_ok=True)
        w1.hide_render = c["wing"] != 1
        w2.hide_render = c["wing"] != 2
        inter.hide_render = True
        sw.hide_render = True
        preview(cid, c, pdir)
        print("PREVIEW", cid, "tris", tris)
        return
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, cid + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True,
                              export_materials="EXPORT", export_normals=True, export_texcoords=False,
                              export_extras=False)
    print("OK", cid, "tris", tris, "bytes", os.path.getsize(path))


if __name__ == "__main__":
    ids = [a for a in sys.argv[1:] if a in CARS] or list(CARS)
    for cid in ids:
        build_car(cid)
