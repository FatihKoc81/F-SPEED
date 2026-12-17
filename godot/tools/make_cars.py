"""F-SPEED 7.4 araç modelleri (geliştirici aracı, dışa aktarılmaz).

Blender (bpy modülü) ile her araç için alt bölümlemeli (subdivision) yüzey kafesinden modern spor araba gövdesi,
yüzeye oturan far/stop/hava girişi parçaları, cam, iç mekân, kanatlar ve egzozlar üretir; assets/cars/<id>.glb yazar.
Hepsi F-SPEED'in özgün tasarımlarıdır (gerçek marka/model kopyası yok).

Kullanım:  python -I tools/make_cars.py [id ...]     (bpy kurulu bir Python; çıktı godot/assets/cars/)

Koordinatlar Godot araç çerçevesinde yazılır (x sol, y yukarı, z ileri; metre) ve Blender'a G() ile çevrilir.
Tekerlek merkezi y = 0.335; ön aks z = 1.38 L, arka z = -1.33 L; iz x = 0.93 W / 0.95 W (car.gd ile aynı).
"""
import math
import os
import sys

import bpy  # önce bpy: bmesh yolunu ekler
import bmesh

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "cars")
YC = 0.335


def G(x, y, z):
    """Godot (x, y, z) → Blender (x, -z, y)."""
    return (x, -z, y)


# ------------------------------------------------------------------ yumuşak eğri (Fritsch–Carlson, taşmasız)
class Curve:
    def __init__(self, keys):
        k = sorted(keys)
        self.x = [a for a, _ in k]
        self.y = [b for _, b in k]
        n = len(k)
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
        if t <= x[0]:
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


# ------------------------------------------------------------------ araçlar (cars.gd ile aynı kimlikler)
# kind: mid (orta motorlu süper otomobil), gt (önden motorlu grand tourer), sedan, suv
CARS = {
    # ---- orta motorlu süper / hiper (kind mid)
    "falcon":    dict(W=1.0, L=0.904, ws=0.986, kind="mid", roof=1.17, nose=0.0, head=3, rear=0, grille=0, fins=4, ex=0, wing=1, side=1),
    "r10":       dict(W=1.0, L=0.978, ws=1.0, kind="mid", roof=1.14, nose=0.02, head=3, rear=1, grille=0, fins=5, ex=0, wing=1, side=1),
    "zr8":       dict(W=1.02, L=1.004, ws=1.0, kind="mid", roof=1.12, nose=0.03, head=0, rear=0, grille=0, fins=5, ex=2, wing=1, side=2, vents=True),
    "rossa":     dict(W=1.03, L=0.978, ws=1.0, kind="mid", roof=1.12, nose=0.04, head=2, rear=2, grille=0, fins=4, ex=0, wing=0, side=1),
    "vortex":    dict(W=1.05, L=1.0, ws=1.014, kind="mid", roof=1.1, nose=0.02, head=3, rear=0, grille=0, fins=6, ex=0, wing=2, vents=True, side=1),
    "velocity":  dict(W=1.07, L=0.985, ws=1.0, kind="mid", roof=1.06, nose=0.05, head=0, rear=3, grille=0, fins=7, ex=2, wing=2, fin=True, scoop=True, vents=True, side=2),
    "venom":     dict(W=1.09, L=0.996, ws=1.029, kind="mid", roof=1.07, nose=0.06, head=2, rear=2, grille=0, fins=5, ex=2, wing=1, vents=True, side=2),
    "aurelion":  dict(W=1.1, L=1.0, ws=1.029, kind="mid", roof=1.12, nose=0.02, head=1, rear=0, grille=2, fins=5, ex=4, wing=1, side=1),
    "titanium":  dict(W=1.1, L=1.015, ws=1.029, kind="mid", roof=1.05, nose=0.07, head=5, rear=0, grille=0, fins=6, ex=3, wing=2, fin=True, side=2),
    # ---- önden motorlu coupe / GT / kas (kind gt)
    "roadster":  dict(W=0.93, L=0.852, ws=0.857, kind="gt", roof=1.16, nose=0.02, head=3, rear=3, grille=0, fins=3, ex=0, wing=0),
    "zeta":      dict(W=0.95, L=0.941, ws=0.971, kind="gt", roof=1.2, nose=0.03, head=0, rear=1, grille=0, fins=4, ex=2, wing=1),
    "sora":      dict(W=0.95, L=0.911, ws=0.971, kind="gt", roof=1.2, nose=0.02, head=4, rear=3, grille=0, fins=4, ex=0, wing=2, vents=True),
    "raven":     dict(W=0.99, L=1.037, ws=1.0, kind="gt", roof=1.28, nose=-0.02, head=5, rear=4, grille=1, fins=2, ex=1, wing=1, scoop=True),
    "eclipse":   dict(W=0.99, L=1.004, ws=1.0, kind="gt", roof=1.24, nose=0.0, head=0, rear=0, grille=1, fins=3, ex=1, wing=0),
    "gtx":       dict(W=0.99, L=1.026, ws=1.0, kind="gt", roof=1.22, nose=0.03, head=2, rear=2, grille=0, fins=5, ex=2, wing=2, vents=True),
    "imperial":  dict(W=1.03, L=1.037, ws=1.014, kind="gt", roof=1.25, nose=0.0, head=1, rear=2, grille=2, fins=3, ex=1, wing=0),
    "noctis":    dict(W=1.02, L=0.97, ws=1.029, kind="gt", roof=1.22, nose=0.02, head=0, rear=0, grille=1, fins=3, ex=4, wing=0),
    # ---- dört kapılı sportif sedan / hatchback (kind sedan)
    "auren":     dict(W=0.9, L=0.97, ws=0.914, kind="sedan", hatch=True, roof=1.42, nose=0.0, head=0, rear=0, grille=0, fins=2, ex=0, wing=1, doors=4),
    "piccolo":   dict(W=0.86, L=0.849, ws=0.857, kind="sedan", hatch=True, roof=1.44, nose=0.0, head=3, rear=3, grille=0, fins=2, ex=0, wing=1, doors=4),
    "hxr":       dict(W=0.94, L=1.011, ws=0.943, kind="sedan", hatch=True, roof=1.4, nose=0.02, head=2, rear=2, grille=0, fins=4, ex=4, wing=2, vents=True, doors=4),
    "quadra":    dict(W=0.94, L=1.041, ws=0.971, kind="sedan", roof=1.4, nose=0.0, head=4, rear=1, grille=1, fins=3, ex=1, wing=1, doors=4),
    "rally":     dict(W=0.94, L=0.978, ws=0.943, kind="sedan", roof=1.42, nose=0.0, head=2, rear=4, grille=0, fins=3, ex=0, wing=2, scoop=True, doors=4),
    "outlaw":    dict(W=0.99, L=1.089, ws=1.0, kind="sedan", roof=1.4, nose=-0.02, head=5, rear=4, grille=1, fins=2, ex=1, wing=1, doors=4),
    "sovereign": dict(W=0.98, L=1.055, ws=1.0, kind="sedan", roof=1.4, nose=0.0, head=4, rear=1, grille=1, fins=3, ex=1, wing=1, doors=4),
    "tourer":    dict(W=0.98, L=1.081, ws=1.029, kind="sedan", hatch=True, roof=1.42, nose=0.0, head=0, rear=0, grille=1, fins=2, ex=1, wing=0, doors=4),
    "aero":      dict(W=0.98, L=1.092, ws=1.029, kind="sedan", roof=1.38, nose=0.02, head=5, rear=0, grille=0, fins=0, ex=3, wing=0, doors=4),
    "phantom":   dict(W=1.0, L=1.07, ws=1.029, kind="sedan", roof=1.36, nose=-0.02, head=4, rear=4, grille=1, fins=0, ex=3, wing=0, doors=4),
    # ---- SUV / arazi (kind suv)
    "fort":      dict(W=1.0, L=1.066, ws=1.114, kind="suv", roof=1.84, nose=0.0, head=3, rear=3, grille=1, fins=0, ex=1, wing=0, doors=4, box=True),
    "summit":    dict(W=1.04, L=1.107, ws=1.143, kind="suv", roof=1.68, nose=0.0, head=5, rear=4, grille=1, fins=0, ex=1, wing=0, doors=4),
    "terra":     dict(W=1.0, L=1.052, ws=1.143, kind="suv", roof=1.76, nose=0.0, head=3, rear=3, grille=1, fins=0, ex=0, wing=0, doors=4, box=True),
    "desert":    dict(W=1.08, L=1.362, ws=1.257, kind="suv", roof=1.74, nose=0.0, head=2, rear=2, grille=0, fins=0, ex=1, wing=0, doors=4),
    "toro":      dict(W=1.04, L=1.107, ws=1.143, kind="suv", roof=1.6, nose=0.02, head=0, rear=0, grille=0, fins=0, ex=4, wing=0, doors=4),
    "vanta": dict(W=1.01, L=0.96, ws=0.986, kind="gt", roof=1.12, nose=0.02, head=2, rear=3, grille=1, fins=4, ex=0, wing=1, side=1),
    "celeste": dict(W=0.99, L=1.08, ws=1.0, kind="gt", roof=1.28, nose=0.0, head=4, rear=0, grille=2, fins=2, ex=1, wing=0, side=1),
    "ardent": dict(W=1.08, L=1.02, ws=1.029, kind="mid", roof=1.08, nose=0.05, head=5, rear=2, grille=0, fins=7, ex=4, wing=2, vents=True, side=2),
    "kestrel": dict(W=0.97, L=1.03, ws=1.0, kind="sedan", roof=1.42, nose=0.02, head=0, rear=1, grille=0, fins=2, ex=3, wing=1, doors=4),
    "monarch": dict(W=1.02, L=1.12, ws=1.029, kind="gt", roof=1.34, nose=-0.02, head=1, rear=4, grille=2, fins=1, ex=1, wing=0, side=1),
    "atlas": dict(W=1.1, L=1.14, ws=1.2, kind="suv", roof=1.82, nose=0.0, head=3, rear=2, grille=1, fins=0, ex=1, wing=0, doors=4, box=True),
    "solstice": dict(W=1.07, L=1.0, ws=1.0, kind="mid", roof=1.1, nose=0.08, head=5, rear=0, grille=0, fins=6, ex=3, wing=2, vents=True, side=2),
    "tempest": dict(W=0.95, L=0.94, ws=1.08, kind="sedan", hatch=True, roof=1.44, nose=0.0, head=2, rear=1, grille=0, fins=3, ex=0, wing=2, scoop=True, doors=4),
    "regent": dict(W=1, L=1.08, ws=1.02, kind="sedan", roof=1.4, nose=0.0, head=4, rear=4, grille=2, fins=3, ex=1, wing=0, doors=4),
    "montero": dict(W=1.04, L=1.1, ws=1.04, kind="gt", roof=1.2, nose=0.0, head=1, rear=2, grille=1, fins=1, ex=1, wing=0, doors=2),
    "heritage": dict(W=0.94, L=1.02, ws=0.94, kind="sedan", roof=1.42, nose=0.0, head=3, rear=3, grille=1, fins=1, ex=0, wing=0, doors=4),
    "grandtour": dict(W=0.97, L=1.08, ws=0.98, kind="gt", roof=1.24, nose=0.0, head=3, rear=3, grille=2, fins=1, ex=0, wing=0, doors=2),
    "trailforge": dict(W=1.04, L=1.12, ws=1.22, kind="suv", roof=1.82, nose=0.0, head=3, rear=1, grille=1, fins=1, ex=1, wing=0, doors=4 , box=True),
    "ironclad": dict(W=1.18, L=1.42, ws=1.32, kind="suv", roof=1.9, nose=0.0, head=1, rear=1, grille=1, fins=3, ex=1, wing=0, doors=4 , box=True),
    "oldtimer": dict(W=0.9, L=0.98, ws=0.9, kind="sedan", roof=1.48, nose=0.0, head=3, rear=3, grille=2, fins=1, ex=0, wing=0, doors=4),
    "sportclassic": dict(W=1, L=1.04, ws=1, kind="gt", roof=1.25, nose=0.0, head=3, rear=2, grille=1, fins=3, ex=1, wing=0, doors=2),
}

# ------------------------------------------------------------------ gövde biçimleri (yerden yükseklik, L = 1 boyunda z)
# Satırlar: 0 taban orta, 1 taban kenarı, 2 marşpiyel, 3 en geniş, 4 omuz çizgisi, 5 çamurluk/bel üstü, 6 cam tabanı,
# 7 tavan kenarı, 8 tavan/kaput ortası. Her satır için x (yarı genişlik) ve y (yerden) z'ye göre eğri.


def shapes(kind, c):
    W = c["W"]
    r = 0.35 * c["ws"]
    hwF = 0.93 * W + 0.145
    hwR = 0.95 * W + 0.165
    roof = c["roof"]
    nose = c.get("nose", 0.0)
    s = {}
    if kind == "mid":
        s["hw"] = [(2.30, 0.74 * hwF), (2.24, 0.88 * hwF), (2.1, 0.96 * hwF), (1.8, 0.995 * hwF), (1.38, hwF), (0.85, hwF - 0.035),
                   (0.3, hwF - 0.085), (-0.35, hwR - 0.075), (-0.9, hwR - 0.01), (-1.33, hwR), (-1.85, hwR - 0.02),
                   (-2.15, hwR - 0.07), (-2.28, hwR - 0.15)]
        s["floor"] = [(2.30, 0.20), (2.2, 0.13), (2.0, 0.105), (-1.9, 0.105), (-2.12, 0.15), (-2.28, 0.25)]
        s["mid"] = [(2.30, 0.30 - nose), (2.12, 0.33 - nose * 0.5), (1.38, 0.42), (0.3, 0.40), (-1.33, 0.45), (-2.28, 0.46)]
        s["sh"] = [(2.30, 0.40 - nose), (2.1, 0.50 - nose * 0.6), (1.7, 0.63), (1.38, 0.69), (1.0, 0.665), (0.4, 0.63), (-0.3, 0.66),
                   (-0.9, 0.75), (-1.33, 0.80), (-1.95, 0.80), (-2.28, 0.76)]
        s["y5"] = [(2.30, 0.45 - nose), (2.1, 0.58 - nose * 0.6), (1.7, 0.73), (1.38, 0.80), (1.0, 0.775), (0.55, 0.78), (0.0, 0.83),
                   (-0.6, 0.9), (-1.33, 0.97), (-1.95, 0.95), (-2.28, 0.89)]
        s["x5"] = [(2.30, 0.12), (2.0, 0.16), (1.38, 0.17), (0.7, 0.19), (0.2, 0.2), (-0.6, 0.2), (-1.33, 0.2), (-2.28, 0.16)]
        s["rec"] = [(2.3, 0.0), (1.0, 0.0), (0.55, 0.03), (0.0, 0.07), (-0.55, 0.1), (-0.85, 0.06), (-1.0, 0.0), (-2.28, 0.0)]
        zb = 0.98
        s["glass"] = dict(ws=(zb - 0.02, 0.28), side=(0.28, -0.88), rear=(-0.98, -1.62))
        s["x6"] = [(2.30, 0.48), (1.6, 0.52), (1.2, 0.54), (zb, 0.56), (0.5, hwF - 0.3), (0.0, hwF - 0.31), (-0.6, hwR - 0.33),
                   (-1.1, 0.62), (-1.9, 0.66), (-2.28, 0.64)]
        s["y6"] = [(2.30, 0.44 - nose), (2.0, 0.55 - nose * 0.5), (1.38, 0.675), (zb, 0.745), (0.5, 0.84), (0.0, 0.86),
                   (-0.6, 0.9), (-1.1, 0.95), (-1.9, 0.93), (-2.28, 0.88)]
        s["x7"] = [(2.30, 0.26), (1.38, 0.26), (zb, 0.29), (0.6, 0.47), (0.2, 0.56), (-0.3, 0.57), (-0.85, 0.53), (-1.3, 0.46),
                   (-1.9, 0.44), (-2.28, 0.44)]
        s["y7"] = [(2.30, 0.445 - nose), (2.0, 0.565 - nose * 0.5), (1.38, 0.685), (zb, 0.75), (0.6, roof - 0.17), (0.2, roof - 0.04),
                   (-0.3, roof - 0.03), (-0.85, roof - 0.1), (-1.3, roof - 0.18), (-1.9, roof - 0.23), (-2.28, roof - 0.27)]
        s["y8"] = [(2.30, 0.43 - nose), (2.0, 0.53 - nose * 0.5), (1.38, 0.635), (zb, 0.74), (0.6, roof - 0.145), (0.2, roof),
                   (-0.3, roof + 0.005), (-0.85, roof - 0.075), (-1.3, roof - 0.18), (-1.9, roof - 0.25), (-2.28, roof - 0.29)]
        s["zb"] = zb
        s["eye"] = (0.36 * W, roof - 0.28, 0.0)
        s["sw"] = (0.36 * W, 0.74, 0.5)
    elif kind in ("gt", "sedan"):
        sed = kind == "sedan"
        zb = 0.42 if not sed else 0.84
        s["hw"] = [(2.30, 0.76 * hwF), (2.24, 0.89 * hwF), (2.1, 0.965 * hwF), (1.8, 0.995 * hwF), (1.38, hwF), (0.8, hwF - 0.04),
                   (0.0, hwF - 0.075), (-0.6, hwR - 0.06), (-1.33, hwR), (-1.9, hwR - 0.03), (-2.18, hwR - 0.08), (-2.28, hwR - 0.15)]
        s["floor"] = [(2.30, 0.21), (2.2, 0.14), (2.0, 0.115), (-1.95, 0.115), (-2.15, 0.17), (-2.28, 0.26)]
        s["mid"] = [(2.30, 0.34 - nose), (2.12, 0.37), (1.38, 0.45), (0.0, 0.44), (-1.33, 0.47), (-2.28, 0.48)]
        s["sh"] = [(2.30, 0.46 - nose), (2.1, 0.57), (1.7, 0.68), (1.38, 0.72), (0.6, 0.70), (-0.4, 0.71), (-1.0, 0.77),
                   (-1.33, 0.80), (-1.95, 0.81), (-2.28, 0.79)]
        s["y5"] = [(2.30, 0.52 - nose), (2.1, 0.64), (1.7, 0.76), (1.38, 0.80), (zb, 0.82), (0.0, 0.86), (-1.0, 0.89),
                   (-1.33, 0.92), (-1.95, 0.93), (-2.28, 0.9)]
        s["x5"] = [(2.30, 0.12), (2.0, 0.15), (1.38, 0.16), (0.4, 0.18), (-1.33, 0.19), (-2.28, 0.16)]
        if sed and c.get("hatch"):
            s["glass"] = dict(ws=(zb - 0.02, -0.12), side=(-0.12, -1.5), rear=(-1.5, -2.08))
            rf, rr, te, deck = -0.12, -1.45, -2.13, 1.04
        elif sed:
            s["glass"] = dict(ws=(zb - 0.02, -0.12), side=(-0.12, -1.42), rear=(-1.42, -1.83))
            rf, rr, te, deck = -0.12, -1.22, -1.88, 0.98
        else:
            s["glass"] = dict(ws=(zb - 0.02, -0.38), side=(-0.38, -1.42), rear=(-1.42, -2.0))
            rf, rr, te, deck = -0.38, -0.95, -2.05, 0.95
        s["x6"] = [(2.30, 0.5), (1.4, 0.55), (zb + 0.2, 0.6), (zb, 0.62), (zb - 0.4, hwF - 0.29), (-0.6, hwR - 0.33),
                   (-1.5, hwR - 0.33), (-1.9, 0.7), (-2.28, 0.66)]
        s["y6"] = [(2.30, 0.50 - nose), (2.0, 0.64), (1.38, 0.77), (zb, 0.81), (zb - 0.4, 0.86), (-1.0, 0.9), (-1.5, 0.93),
                   (-1.9, deck - 0.02), (-2.28, deck - 0.08)]
        s["x7"] = [(2.30, 0.26), (1.38, 0.27), (zb, 0.3), (rf + 0.4, 0.5), (rf, 0.58), ((rf + rr) / 2, 0.6), (rr, 0.58),
                   (te + 0.15, 0.5), (te, 0.5), (-2.28, 0.5)]
        s["y7"] = [(2.30, 0.49 - nose), (2.0, 0.63), (1.38, 0.76), (zb, 0.815), (rf + 0.4, roof - 0.2), (rf, roof - 0.05),
                   ((rf + rr) / 2, roof - 0.035), (rr, roof - 0.07), (te + 0.15, deck + 0.02), (te, deck), (-2.28, deck - 0.05)]
        s["y8"] = [(2.30, 0.48 - nose), (2.0, 0.62), (1.38, 0.745), (zb, 0.815), (rf + 0.4, roof - 0.17), (rf, roof),
                   ((rf + rr) / 2, roof + 0.01), (rr, roof - 0.03), (te + 0.15, deck + 0.03), (te, deck + 0.01), (-2.28, deck - 0.04)]
        s["zb"] = zb
        s["eye"] = (0.37 * W, roof - 0.3, (rf + rr) / 2 + 0.25)
        s["sw"] = (0.37 * W, 0.8, zb - 0.45)
    else:  # suv
        zb = 0.82
        s["hw"] = [(2.30, 0.8 * hwF), (2.22, 0.92 * hwF), (2.0, 0.98 * hwF), (1.38, hwF), (0.6, hwF - 0.03), (-0.6, hwR - 0.04),
                   (-1.33, hwR), (-1.95, hwR - 0.02), (-2.2, hwR - 0.06), (-2.28, hwR - 0.12)]
        s["floor"] = [(2.30, 0.32), (2.15, 0.23), (1.9, 0.2), (-1.9, 0.2), (-2.12, 0.25), (-2.28, 0.33)]
        s["mid"] = [(2.30, 0.52), (2.1, 0.56), (1.38, 0.62), (0.0, 0.6), (-1.33, 0.63), (-2.28, 0.64)]
        s["sh"] = [(2.30, 0.70), (2.1, 0.80), (1.6, 0.88), (1.38, 0.9), (0.0, 0.9), (-1.33, 0.93), (-2.28, 0.92)]
        s["y5"] = [(2.30, 0.78), (2.1, 0.9), (1.6, 0.97), (1.38, 0.99), (zb, 1.0), (0.0, 1.03), (-1.33, 1.06), (-2.28, 1.04)]
        s["x5"] = [(2.30, 0.12), (1.38, 0.14), (0.0, 0.16), (-2.28, 0.15)]
        rf, rr = 0.1, -1.95
        s["glass"] = dict(ws=(zb - 0.02, rf), side=(rf, -1.88), rear=(-2.06, -2.24))
        s["x6"] = [(2.30, 0.52), (1.4, 0.56), (zb, 0.62), (zb - 0.35, hwF - 0.24), (-1.0, hwR - 0.27), (-2.0, hwR - 0.3),
                   (-2.28, hwR - 0.36)]
        s["y6"] = [(2.30, 0.76), (2.0, 0.89), (1.38, 0.95), (zb, 0.99), (zb - 0.35, 1.04), (-1.0, 1.08), (-2.0, 1.1), (-2.28, 1.06)]
        s["x7"] = [(2.30, 0.27), (1.38, 0.28), (zb, 0.32), (rf + 0.25, 0.6), (rf, 0.66), (-1.0, 0.68), (rr, 0.66), (-2.28, 0.62)]
        s["y7"] = [(2.30, 0.75), (2.0, 0.88), (1.38, 0.945), (zb, 1.0), (rf + 0.25, roof - 0.12), (rf, roof - 0.05),
                   (-1.0, roof - 0.04), (rr, roof - 0.08), (-2.28, roof - 0.42)]
        s["y8"] = [(2.30, 0.74), (2.0, 0.87), (1.38, 0.93), (zb, 1.0), (rf + 0.25, roof - 0.09), (rf, roof),
                   (-1.0, roof + 0.01), (rr, roof - 0.04), (-2.28, roof - 0.4)]
        s["zb"] = zb
        s["eye"] = (0.38 * W, roof - 0.33, -0.45)
        s["sw"] = (0.38 * W, 1.02, zb - 0.45)
    # 7.1: sedan/SUV burnu ve bel çizgisi yükseltilir (kurbağa gibi alçak burun yerine dik, dolgun ön)
    if kind in ("sedan", "suv"):
        zb = s["zb"]
        def ss(e0, e1, x):
            t = min(max((x - e0) / (e1 - e0), 0.0), 1.0)
            return t * t * (3 - 2 * t)
        if kind == "sedan":
            lift = lambda z: 0.13 * ss(zb, 2.3, z) + 0.035 * ss(-2.3, zb, z) * (1 - ss(zb, 2.3, z)) + 0.035 * ss(zb, 2.3, z)
        else:
            lift = lambda z: 0.10 + 0.12 * ss(1.2, 2.3, z)
        for k in ("mid", "sh", "y5", "y6"):
            s[k] = [(z, y + lift(z)) for (z, y) in s[k]]
        for k in ("y7", "y8"):
            s[k] = [(z, y + (lift(z) if z >= zb - 0.01 else 0.0)) for (z, y) in s[k]]
        if kind == "suv":
            s["floor"] = [(z, y + 0.05) for (z, y) in s["floor"]]
        else:
            s["hw"] = [(z, w * (1.0 - 0.07 * ss(1.6, 2.3, z))) for (z, w) in s["hw"]]
    # Her model için özgün silüet profili: tavan-kabin yüksekliği/genişliği,
    # omuz hacmi ve burun-kuyruk akışı birbirinden ayrılır.
    style = int(c.get("style", 0)) % 8
    roof_height = [0.00, -0.055, 0.045, -0.025, 0.075, -0.04, 0.025, -0.065][style]
    roof_width = [1.00, 0.91, 1.07, 0.96, 0.88, 1.10, 0.94, 1.04][style]
    shoulder = [1.00, 1.035, 0.97, 1.055, 0.985, 1.02, 0.955, 1.045][style]
    hood = [0.0, 0.035, -0.025, 0.055, -0.045, 0.02, -0.015, 0.04][style]
    # Roof contour only: preserve glass boundaries while changing the actual mesh profile.
    for key in ("x7", "x8"):
        if key in s:
            s[key] = [(z, x * roof_width) for z, x in s[key]]
    for key in ("y7", "y8"):
        if key in s:
            adjusted = []
            for z, y in s[key]:
                cabin_weight = max(0.0, 1.0 - abs(z + 0.25) / 2.0)
                adjusted.append((z, y + roof_height * cabin_weight))
            s[key] = adjusted
    for key in ("hw",):
        s[key] = [(z, x * (shoulder if -1.65 <= z <= 1.65 else 1.0)) for z, x in s[key]]
    for key in ("sh", "y5"):
        if key in s:
            s[key] = [(z, y + hood * max(0.0, min(1.0, (z - 0.7) / 1.6))) for z, y in s[key]]
    return s


# ------------------------------------------------------------------ yardımcılar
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
        "glass": new_mat("glass", (0.02, 0.025, 0.03), 0.0, 0.05),
        "black": new_mat("black", (0.01, 0.01, 0.012), 0.2, 0.15),
        "carbon": new_mat("carbon", (0.03, 0.032, 0.036), 0.4, 0.3),
        "mesh": new_mat("mesh", (0.01, 0.01, 0.01), 0.0, 0.6),
        "chrome": new_mat("chrome", (0.85, 0.86, 0.88), 1.0, 0.1),
        "housing": new_mat("housing", (0.02, 0.022, 0.026), 0.8, 0.12),
        "led": new_mat("led", (1, 1, 1), 0.0, 0.2, emit=(1, 1, 1)),
        "drl": new_mat("drl", (0.9, 0.95, 1), 0.0, 0.2, emit=(0.9, 0.95, 1)),
        "tail": new_mat("tail", (1, 0.05, 0.03), 0.0, 0.2, emit=(1, 0.05, 0.03)),
        "lens": new_mat("lens", (0.25, 0.01, 0.01), 0.3, 0.08),
        "liner": new_mat("liner", (0.012, 0.012, 0.014), 0.0, 0.95),
        "under": new_mat("under", (0.02, 0.02, 0.022), 0.0, 0.8),
        "interior": new_mat("interior", (0.035, 0.035, 0.04), 0.0, 0.7),
        "seat": new_mat("seat", (0.05, 0.045, 0.045), 0.0, 0.85),
        "accent": new_mat("accent", (0.7, 0.1, 0.05), 0.0, 0.5),
        "glow": new_mat("glow", (1.0, 0.06, 0.03), 0.0, 0.3, emit=(1.0, 0.06, 0.03)),
        "screen": new_mat("screen", (0.05, 0.1, 0.16), 0.0, 0.2, emit=(0.1, 0.25, 0.45)),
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


# ------------------------------------------------------------------ gövde kafesi
def build_body(c, s):
    L = c["L"]
    yg = YC - 0.35 * c["ws"]
    rows_x = {}
    cv = {k: Curve(v) for k, v in s.items() if isinstance(v, list)}
    stations = [2.30, 2.285, 2.25, 2.19, 2.1, 1.98, 1.84, 1.68, 1.52, 1.38, 1.22, 1.06]
    zz = 0.9
    while zz > -1.9:
        stations.append(round(zz, 3))
        zz -= 0.17
    stations += [-1.95, -2.06, -2.15, -2.21, -2.255, -2.28]
    stations = sorted(set(stations), reverse=True)
    zb = s["zb"]
    if zb not in stations:
        stations.append(zb)
        stations = sorted(set(stations), reverse=True)
    verts = []
    NR = 9
    for z in stations:
        hw = cv["hw"](z)
        fl = cv["floor"](z)
        ring = [
            (0.0, fl),
            (hw - 0.17, fl),
            (hw - 0.055, fl + 0.055),
            (hw - (cv["rec"](z) if "rec" in cv else 0.0), cv["mid"](z)),
            (hw - 0.018, cv["sh"](z)),
            (hw - cv["x5"](z), cv["y5"](z)),
            (min(cv["x6"](z), hw - cv["x5"](z) - 0.06), cv["y6"](z)),
            (cv["x7"](z), cv["y7"](z)),
            (0.0, cv["y8"](z)),
        ]
        # uçlarda kesit büzülür (burun/kuyruk yuvarlaklığı)
        for (x, y) in ring:
            verts.append(G(x, y + yg, z * L))
    ns = len(stations)
    faces, mi = [], []
    gl = s["glass"]
    mlist = ["paint", "glass", "under"]
    for si in range(ns - 1):
        zm = 0.5 * (stations[si] + stations[si + 1])
        for b in range(NR - 1):
            a0 = si * NR + b
            faces.append((a0, a0 + 1, a0 + NR + 1, a0 + NR))
            m = 0
            if b == 0:
                m = 2
            elif b == 7 and gl["ws"][1] <= zm <= gl["ws"][0]:
                m = 1
            elif b == 6 and gl["ws"][1] - 0.0 <= zm <= gl["ws"][0] - 0.12:
                m = 1
            elif b == 6 and gl["side"][1] <= zm <= gl["side"][0]:
                m = 1
            elif b == 7 and gl["rear"][1] <= zm <= gl["rear"][0]:
                m = 1
            mi.append(m)
    # uç kapakları
    faces.append(tuple(range(NR - 1, -1, -1)))
    mi.append(0)
    last = (ns - 1) * NR
    faces.append(tuple(last + i for i in range(NR)))
    mi.append(0)
    ob = mesh_obj("Body", verts, faces, mi, mlist)
    # kırışıklar: omuz çizgisi, cam tabanı (kabin), uç kapak kenarları
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    cl = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge")
    bm.verts.ensure_lookup_table()
    for e in bm.edges:
        i0, i1 = e.verts[0].index, e.verts[1].index
        r0, r1 = i0 % NR, i1 % NR
        s0, s1 = i0 // NR, i1 // NR
        if r0 == r1 and s0 != s1:
            z = stations[min(s0, s1)]
            if r0 == 4:
                e[cl] = 0.8
            elif r0 == 2:
                e[cl] = 0.5
            elif r0 == 6 and (gl["side"][1] - 0.05 <= z <= gl["ws"][0] + 0.1):
                e[cl] = 0.7
            elif r0 == 5:
                e[cl] = 0.55 if z > zb else 0.4
        elif s0 == s1 and (s0 == 0 or s0 == ns - 1):
            e[cl] = 0.45 if r0 not in (0,) else 0.6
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
    return ob, stations


def cut_arches(body, c):
    W, L, r = c["W"], c["L"], 0.35 * c["ws"]
    ra = r + 0.045
    cutters = []
    for zw, xw in ((1.38 * L, 0.93 * W), (-1.33 * L, 0.95 * W)):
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
    # çamurluk içleri (koyu yarım tüp + iç duvar)
    parts = []
    for zw, xw in ((1.38 * L, 0.93 * W), (-1.33 * L, 0.95 * W)):
        for sd in (-1, 1):
            verts, faces = [], []
            n = 28
            x0, x1 = xw - 0.17, xw + 0.2
            for i in range(n + 1):
                a = math.radians(-15 + 210 * i / n)
                y = YC + (ra + 0.01) * math.sin(a)
                z = zw + (ra + 0.01) * math.cos(a)
                verts.append(G(sd * x0, y, z))
                verts.append(G(sd * x1, y, z))
            for i in range(n):
                faces.append((2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) if sd > 0 else (2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
            ci = len(verts)
            verts.append(G(sd * x0, YC, zw))
            for i in range(n):
                faces.append((ci, 2 * i + 2, 2 * i) if sd > 0 else (ci, 2 * i, 2 * i + 2))
            parts.append(mesh_obj("Liner", verts, faces, [0] * len(faces), ["liner"], smooth=False))
    return parts


# ------------------------------------------------------------------ yüzeye oturan parçalar (çıkartma/ızdüşüm)
def decal(target, name, poly, mat, axis, offset=0.004, depth=0.0, level=2, tilt=0.0):
    """poly: izdüşüm düzleminde (u, v) noktaları. axis: 'front' (u=x, v=y; -z yönünde), 'rear' (+z yönünde),
    'side+' / 'side-' (u=z, v=y; x yönünde), 'top' (u=x, v=z; aşağı). tilt: ön/arka izdüşümü aşağı eğme (derece)."""
    if tilt and axis in ("front", "rear"):
        return decal_tilt(target, name, poly, mat, axis, offset, tilt, level)
    pts = []
    for (u, v) in poly:
        if axis == "front":
            pts.append((u, v, 4.0))
        elif axis == "rear":
            pts.append((u, v, -4.0))
        elif axis == "side+":
            pts.append((2.5, v, u))
        elif axis == "side-":
            pts.append((-2.5, v, u))
        else:
            pts.append((u, 3.0, v))
    # yoğun kenar (her ~2 cm)
    dense = []
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        d = math.dist(a, b)
        k = max(1, int(d / 0.035))
        for j in range(k):
            t = j / k
            dense.append(tuple(a[q] + (b[q] - a[q]) * t for q in range(3)))
    verts = [G(*p) for p in dense]
    face = list(range(len(verts)))
    # yüz normali izdüşüm yönünün tersine baksın (dışa)
    ob = mesh_obj(name, verts, [face], [0], [mat], smooth=True)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
    for _ in range(level):
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True)
    bm.to_mesh(ob.data)
    bm.free()
    for p in ob.data.polygons:
        p.use_smooth = True
    sw = ob.modifiers.new("sw", "SHRINKWRAP")
    sw.target = target
    sw.wrap_method = "PROJECT"
    sw.use_negative_direction = True
    sw.use_positive_direction = False
    sw.offset = offset
    # izdüşüm ekseni (Blender yerel): front: -z_g = +y_b ... nesne döndürülerek eğilir
    if axis in ("front", "rear"):
        sw.use_project_y = True
        sw.use_project_x = False
        sw.use_project_z = False
        sw.use_negative_direction = axis == "rear"
        sw.use_positive_direction = axis == "front"
    elif axis in ("side+", "side-"):
        sw.use_project_x = True
        sw.use_negative_direction = axis == "side+"
        sw.use_positive_direction = axis == "side-"
    else:
        sw.use_project_z = True
    sw.wrap_mode = "ON_SURFACE"
    if depth > 0:
        so = ob.modifiers.new("so", "SOLIDIFY")
        so.thickness = depth
        so.offset = 1.0
        so.use_even_offset = True
    if tilt:
        # nesne aşağı eğik: izdüşüm ışını yukarıdan-önden gelir (yüzeyi biraz yukarıdan yakalar)
        pass
    apply_mods(ob)
    # gövdeye isabet etmeyen noktalar başlangıç düzleminde kalır: sil
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    miss = []
    for v in bm.verts:
        gx, gy, gz = v.co.x, v.co.z, -v.co.y
        if (axis in ("side+", "side-") and abs(gx) > 2.0) or (axis in ("front", "rear") and abs(gz) > 3.5) or (axis == "top" and gy > 2.5):
            miss.append(v)
    if miss:
        bmesh.ops.delete(bm, geom=miss, context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()
    # yüz normalleri dışa: izdüşüm yönüne göre çevir
    want = {"front": (0, -1, 0), "rear": (0, 1, 0), "side+": (1, 0, 0), "side-": (-1, 0, 0), "top": (0, 0, 1)}[axis]
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    tot = [0.0, 0.0, 0.0]
    for f in bm.faces:
        for q in range(3):
            tot[q] += f.normal[q] * f.calc_area()
    if sum(tot[q] * want[q] for q in range(3)) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def decal_tilt(target, name, poly, mat, axis, offset, tilt, level):
    """Önden/arkadan, aşağı eğik (tilt derece) izdüşüm: (u, v) = önden görünüşte x ve y; ışın v yüksekliğinden
    aşağı-geriye gider. Burun üstündeki eğimli yüzeye far gibi oturur."""
    t = math.radians(tilt)
    sgn = 1.0 if axis == "front" else -1.0
    # Godot: ışın yönü D = (0, -sin t, -sgn cos t). Başlangıç: hedef nokta - 3 D
    dense = []
    for i in range(len(poly)):
        a, b = poly[i], poly[(i + 1) % len(poly)]
        d = math.dist(a, b)
        k = max(1, int(d / 0.02))
        for j in range(k):
            q = j / k
            dense.append((a[0] + (b[0] - a[0]) * q, a[1] + (b[1] - a[1]) * q))
    verts = []
    for (u, v) in dense:
        # (u, v) noktasının dikey düzlemdeki (z = sgn*2.2) karşılığından 3 m geri çek
        px, py, pz = u, v, sgn * 2.2
        verts.append(G(px, py + 3.0 * math.sin(t), pz + sgn * 3.0 * math.cos(t)))
    ob = mesh_obj(name, verts, [list(range(len(verts)))], [0], [mat], smooth=True)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
    for _ in range(level):
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True)
    # her noktayı ışın boyunca gövdeye düşür (ray_cast)
    dirb = G(0.0, -math.sin(t), -sgn * math.cos(t))
    from mathutils import Vector
    dv = Vector(dirb)
    dg = bpy.context.evaluated_depsgraph_get()
    tgt = target.evaluated_get(dg)
    inv = tgt.matrix_world.inverted()
    miss = []
    for v in bm.verts:
        ok, loc, nrm, _ = tgt.ray_cast(inv @ v.co, dv, distance=6.0)
        if ok:
            v.co = tgt.matrix_world @ (loc + nrm * offset)
        else:
            miss.append(v)
    if miss:
        bmesh.ops.delete(bm, geom=miss, context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.normal_update()
    want = Vector((-dirb[0], -dirb[1], -dirb[2]))
    tot = Vector((0, 0, 0))
    for f in bm.faces:
        tot += f.normal * f.calc_area()
    if tot.dot(want) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def mirror_poly(poly):
    return [(-u, v) for (u, v) in reversed(poly)]


def box(name, size, pos, mat, rot=(0, 0, 0), bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=G(*pos))
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = (size[0], size[2], size[1])
    ob.rotation_euler = (-rot[0], rot[1], rot[2])  # Godot x/z ekseni dönüşü ≈ Blender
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


# ------------------------------------------------------------------ ön yüz
def front(body, c, s, parts):
    W = c["W"]
    yg = YC - 0.35 * c["ws"]
    hwF = 0.93 * W + 0.145
    cv = {k: Curve(v) for k, v in s.items() if isinstance(v, list)}
    kind = c["kind"]
    nose_top = cv["y6"](2.12) + yg
    base = cv["floor"](2.2) + yg
    h = c["head"]
    HT = 38.0 if kind != "suv" else 12.0
    # Farlar: koyu dumanlı yuva (gövdeye oturur) + LED iç parçalar
    yt = nose_top - 0.035
    if kind == "suv":
        yt = cv["y5"](2.18) + yg - 0.06
    xo = hwF * 0.9
    xi = hwF * (0.48 if h != 5 else 0.12)
    if h == 0:      # açılı bıçak: dış uç çamurluğa doğru yükselir
        hp = [(xi, yt - 0.075), (xo * 0.9, yt), (xo, yt - 0.005), (xo * 0.98, yt - 0.06), (xo * 0.72, yt - 0.1), (xi + 0.05, yt - 0.115)]
    elif h == 1:    # dörtlü projektör, geniş kaplama
        hp = [(xi - 0.02, yt - 0.04), (xo, yt + 0.005), (xo, yt - 0.1), (xi + 0.04, yt - 0.13)]
    elif h == 2:    # Y pençe
        hp = [(xi, yt - 0.04), (xo, yt + 0.005), (xo * 0.98, yt - 0.06), (xo * 0.8, yt - 0.075), (xo * 0.74, yt - 0.15),
              (xo * 0.64, yt - 0.15), (xo * 0.66, yt - 0.08), (xi + 0.03, yt - 0.075)]
    elif h == 3:    # yuvarlatılmış damla
        hp = [(xi + 0.06 * math.cos(a) + 0.06, yt - 0.065 + 0.05 * math.sin(a)) for a in [math.radians(t) for t in range(90, 271, 30)]]
        hp += [(xo - 0.04, yt - 0.12), (xo, yt - 0.07), (xo - 0.02, yt - 0.005)]
    elif h == 4:    # ince lüks yatay
        hp = [(xi, yt - 0.03), (xo, yt - 0.005), (xo * 0.98, yt - 0.075), (xi, yt - 0.08)]
    else:           # tam genişlik bant
        hp = [(xi, yt - 0.035), (xo, yt - 0.01), (xo * 0.97, yt - 0.065), (xi, yt - 0.07)]
    L = c["L"]

    def hd(name, poly, mat, off, level=2):
        # Önden görünüşte çizilen şekli kaputun eğimine yatır: alçak nokta = daha önde. Üstten izdüşür.
        if kind == "suv":
            return decal(body, name, poly, mat, "front", off, level=level)
        tp = [(u, (1.84 + (yt - v) * 3.3) * L) for (u, v) in poly]
        return decal(body, name, tp, mat, "top", off, level=level)
    for sd in (1, -1):
        poly = hp if sd > 0 else mirror_poly(hp)
        parts.append(hd("Head", poly, "housing", 0.004))
        # LED: üst kenarda ince DRL + iç projektörler
        top = [(p[0], p[1]) for p in hp]
        ys = [p[1] for p in hp]
        ymax, ymin = max(ys), min(ys)
        drl = [(xi + 0.03, ymax - 0.018 - (0.03 if h in (0, 4) else 0.0)), (xo * 0.96, ymax - 0.004), (xo * 0.95, ymax - 0.014),
               (xi + 0.03, ymax - 0.028 - (0.03 if h in (0, 4) else 0.0))]
        if h == 2:
            drl = [(xo * 0.66, ymin + 0.005), (xo * 0.7, ymin + 0.005), (xo * 0.74, yt - 0.045), (xo * 0.97, yt - 0.035),
                   (xo * 0.96, yt - 0.025), (xo * 0.73, yt - 0.033)]
        parts.append(hd("Drl", drl if sd > 0 else mirror_poly(drl), "drl", 0.0075))
        npj = {0: 2, 1: 4, 2: 2, 3: 1, 4: 3, 5: 0}[h]
        for k in range(npj):
            t = (k + 0.5) / npj
            cx = xi + 0.07 + (xo - xi - 0.14) * t
            cy = (ymax + ymin) * 0.5 - 0.012
            rr = 0.016 if h != 3 else 0.022
            pj = [(cx + rr * math.cos(a * math.pi / 6), cy + rr * 0.8 * math.sin(a * math.pi / 6)) for a in range(12)]
            if h in (0, 4):
                pj = [(cx - 0.03, cy + 0.004), (cx + 0.03, cy + 0.009), (cx + 0.03, cy - 0.003), (cx - 0.03, cy - 0.008)]
            parts.append(hd("Led", pj if sd > 0 else mirror_poly(pj), "chrome", 0.007))
    # Ön hava girişleri: orta büyük + yan köşe girişleri (petek), alt siyah dudak
    if kind == "suv":
        gy0, gy1 = base + 0.16, yt - 0.11
    else:
        gy0, gy1 = base + 0.05, min(base + 0.2, yt - 0.14)
    if c["grille"] == 0:
        cp = [(-0.42 * W, gy1), (0.42 * W, gy1), (0.5 * W, gy0 + 0.02), (0.46 * W, gy0), (-0.46 * W, gy0), (-0.5 * W, gy0 + 0.02)]
    elif c["grille"] == 1:
        cp = [(-0.38 * W, gy1 + 0.07), (0.38 * W, gy1 + 0.07), (0.42 * W, gy0 + 0.05), (-0.42 * W, gy0 + 0.05)]
    else:
        cp = [(-0.2, gy1 + 0.09), (0.2, gy1 + 0.09), (0.26, gy0 + 0.06), (0.18, gy0 + 0.02), (-0.18, gy0 + 0.02), (-0.26, gy0 + 0.06)]
    parts.append(decal(body, "Intake", cp, "mesh", "front", 0.003))
    if c["grille"] >= 1:
        # krom çerçeve
        fr = [(p[0] * 1.06, p[1] + (0.012 if p[1] > gy0 + 0.08 else -0.012)) for p in cp]
        parts.append(decal(body, "Frame", fr, "chrome", "front", 0.0022))
    for sd in (1, -1):
        sp = [(0.62 * hwF, gy1 + 0.03), (0.93 * hwF, gy1 + 0.06), (0.95 * hwF, gy0 + 0.03), (0.6 * hwF, gy0 + 0.01)]
        if kind == "suv":
            sp = [(0.66 * hwF, gy1 - 0.05), (0.9 * hwF, gy1 - 0.03), (0.92 * hwF, gy0), (0.66 * hwF, gy0)]
        if kind != "suv":
            parts.append(decal(body, "SideIntake", sp if sd > 0 else mirror_poly(sp), "mesh", "front", 0.003))
    lip = [(-0.94 * hwF, base + 0.035), (0.94 * hwF, base + 0.035), (0.9 * hwF, base - 0.02), (-0.9 * hwF, base - 0.02)]
    parts.append(decal(body, "Lip", lip, "carbon", "front", 0.003))
    # Ön ayırıcı (splitter) bıçağı: burnun altından hafif taşar
    if kind != "suv":
        parts.append(box("Splitter", (1.7 * W, 0.016, 0.22), (0, base - 0.012, 2.12 * c["L"]), "carbon", bevel=0.004))
        parts.append(box("GlowF", (1.5 * W, 0.006, 0.012), (0, base - 0.012, 2.12 * c["L"] + 0.112), "glow"))
    # Her hayali üretici ailesi için ayrı, geometrik ve özgün burun amblemi.
    # Amblemler gerçek marka işaretlerinden türetilmez; araç kimliğinden deterministik üretilir.
    by = nose_top - (0.11 if kind != "suv" else 0.16)
    sigil = int(c.get("sigil", 0)) % 6
    shields = [
        [(-0.05, by + 0.035), (0.0, by + 0.052), (0.05, by + 0.035), (0.038, by - 0.018), (0.0, by - 0.05), (-0.038, by - 0.018)],
        [(-0.052, by + 0.025), (0.0, by + 0.045), (0.052, by + 0.025), (0.0, by - 0.045)],
        [(-0.05, by + 0.03), (0.05, by + 0.03), (0.035, by - 0.03), (-0.035, by - 0.03)],
        [(-0.05, by), (-0.025, by + 0.045), (0.025, by + 0.045), (0.05, by), (0.025, by - 0.045), (-0.025, by - 0.045)],
        [(-0.05, by + 0.035), (0.0, by + 0.01), (0.05, by + 0.035), (0.035, by - 0.04), (-0.035, by - 0.04)],
        [(-0.05, by + 0.02), (-0.02, by + 0.045), (0.02, by + 0.045), (0.05, by + 0.02), (0.0, by - 0.05)]
    ]
    parts.append(decal(body, "MakerEmblem", shields[sigil], "chrome", "front", 0.0035, level=1))
    # İç işaret: her ailede farklı kesik, çizgi veya merkez noktası.
    marks = [
        [[(-0.006, by + 0.026), (0.006, by + 0.026), (0.006, by - 0.026), (-0.006, by - 0.026)]],
        [[(-0.026, by + 0.004), (0.026, by + 0.004), (0.0, by - 0.026)]],
        [[(-0.025, by + 0.012), (0.025, by + 0.012), (0.025, by - 0.002), (-0.025, by - 0.002)]],
        [[(-0.008, by + 0.025), (0.008, by + 0.025), (0.008, by - 0.025), (-0.008, by - 0.025)],
         [(-0.025, by + 0.006), (0.025, by + 0.006), (0.025, by - 0.006), (-0.025, by - 0.006)]],
        [[(-0.022, by + 0.018), (0.0, by + 0.03), (0.022, by + 0.018), (0.0, by - 0.025)]],
        [[(-0.025, by + 0.01), (0.025, by + 0.01), (0.0, by - 0.025)]]
    ]
    for mark in marks[sigil]:
        parts.append(decal(body, "MakerEmblemCore", mark, "glow", "front", 0.005, level=1))
    # Kaput havalandırmaları
    if c.get("vents"):
        for sd in (1, -1):
            for k in range(4):
                z0 = (1.86 - 0.075 * k) * c["L"]
                vp = [(0.2, z0), (0.42, z0 - 0.01), (0.42, z0 - 0.035), (0.2, z0 - 0.025)]
                vp = [(sd * u, v) for (u, v) in vp]
                parts.append(decal(body, "Vent", vp, "mesh", "top", 0.003, level=1))


# ------------------------------------------------------------------ yan
def side(body, c, s, parts):
    W, L = c["W"], c["L"]
    yg = YC - 0.35 * c["ws"]
    cv = {k: Curve(v) for k, v in s.items() if isinstance(v, list)}
    kind = c["kind"]
    zf, zr = 1.38 * L, -1.33 * L
    r = 0.35 * c["ws"] + 0.045
    for sdn, ax in ((1, "side+"), (-1, "side-")):
        # kapı çizgileri (ince koyu)
        zfront = s["zb"] * L - 0.05 if kind == "mid" else (s["zb"] - 0.25) * L
        zback = zfront - (1.25 if c.get("doors", 2) == 2 else 0.95) * L
        ytop = cv["y5"](zback / L) + yg - 0.03
        ybot = cv["floor"](0.0) + yg + 0.09
        seams = [zfront, zback] if c.get("doors", 2) == 2 else [zfront, zback, zback - 0.95 * L]
        for zs in seams:
            poly = [(zs + 0.003, ybot), (zs - 0.003, ybot), (zs - 0.003 + 0.03, ytop), (zs + 0.003 + 0.03, ytop)]
            parts.append(decal(body, "Seam", poly, "black", ax, 0.0015, level=1))
        # kapı kolu (gömme, krom çizgi)
        for zh in ([zfront - 0.5 * L] if c.get("doors", 2) == 2 else [zfront - 0.5 * L, zback - 0.45 * L]):
            yh = cv["sh"](zh / L) + yg - 0.05
            parts.append(decal(body, "Handle", [(zh + 0.1, yh + 0.008), (zh - 0.1, yh + 0.008), (zh - 0.1, yh - 0.008),
                                                (zh + 0.1, yh - 0.008)], "chrome", ax, 0.002, level=1))
        # marşpiyel bıçağı (karbon), tekerlekler arası
        y0 = cv["floor"](0.0) + yg + 0.065
        parts.append(decal(body, "Skirt", [(zf - r - 0.05, y0 + 0.07), (zr + r + 0.05, y0 + 0.08), (zr + r + 0.05, y0),
                                            (zf - r - 0.05, y0)], "carbon", ax, 0.002, depth=0.02, level=2))
        if kind != "suv":
            parts.append(decal(body, "GlowS", [(zf - r - 0.1, y0 + 0.012), (zr + r + 0.1, y0 + 0.014), (zr + r + 0.1, y0 + 0.004),
                                                (zf - r - 0.1, y0 + 0.002)], "glow", ax, 0.0045, level=1))
        # yan hava girişi (orta motorlu: arka teker önünde derin giriş)
        if kind == "mid":
            st = c.get("side", 1)
            zi = zr + r + 0.06
            yb = cv["mid"](-0.6) + yg - 0.04
            if st == 2:
                ip = [(zi + 0.62, cv["sh"](-0.35) + yg - 0.02), (zi + 0.02, cv["sh"](-0.85) + yg - 0.02), (zi, yb),
                      (zi + 0.24, yb - 0.02)]
            else:
                ip = [(zi + 0.45, yb + 0.14), (zi + 0.02, cv["sh"](-0.85) + yg - 0.04), (zi, yb), (zi + 0.3, yb)]
            parts.append(decal(body, "SideScoop", ip, "mesh", ax, 0.002))
        elif kind in ("gt", "sedan"):
            # ön çamurluk arkasında ince havalandırma
            zv = zf - r - 0.1
            yv = cv["mid"](1.0) + yg + 0.05
            parts.append(decal(body, "FenderVent", [(zv, yv + 0.06), (zv - 0.22, yv + 0.04), (zv - 0.22, yv + 0.02),
                                                    (zv, yv - 0.02)], "mesh", ax, 0.002, level=2))
            parts.append(decal(body, "FenderVentC", [(zv - 0.01, yv + 0.03), (zv - 0.2, yv + 0.035), (zv - 0.2, yv + 0.028),
                                                     (zv - 0.01, yv + 0.022)], "chrome", ax, 0.003, level=1))
        else:
            # SUV: koyu çamurluk kaşı ve alt kaplama
            for zw in (zf, zr):
                arc = []
                for k in range(15):
                    a = math.radians(-10 + 200 * k / 14)
                    arc.append((zw + (r + 0.07) * math.cos(a), YC + (r + 0.07) * math.sin(a)))
                for k in range(14, -1, -1):
                    a = math.radians(-10 + 200 * k / 14)
                    arc.append((zw + (r + 0.005) * math.cos(a), YC + (r + 0.005) * math.sin(a)))
                parts.append(decal(body, "Cladding", arc, "carbon", ax, 0.004, level=2))
            parts.append(decal(body, "LowClad", [(zf - r, y0 + 0.2), (zr + r, y0 + 0.2), (zr + r, y0), (zf - r, y0)], "carbon",
                               ax, 0.0035, level=2))


# ------------------------------------------------------------------ arka yüz
def rear(body, c, s, parts):
    W, L = c["W"], c["L"]
    yg = YC - 0.35 * c["ws"]
    cv = {k: Curve(v) for k, v in s.items() if isinstance(v, list)}
    kind = c["kind"]
    hwR = 0.95 * W + 0.165
    top = cv["y5"](-2.2) + yg
    base = cv["floor"](-2.2) + yg
    st = c["rear"]
    yl = top - (0.07 if kind != "suv" else 0.16)
    # parlak siyah arka panel (stopların arkası)
    panel = [(-0.9 * hwR, yl + 0.045), (0.9 * hwR, yl + 0.045), (0.86 * hwR, yl - 0.13), (-0.86 * hwR, yl - 0.13)]
    parts.append(decal(body, "RearPanel", panel, "housing", "rear", 0.003))
    # stoplar: tam genişlik LED bant + biçim
    if st in (0, 4):
        bar = [(-0.92 * hwR, yl + 0.012), (0.92 * hwR, yl + 0.012), (0.92 * hwR, yl - 0.008), (-0.92 * hwR, yl - 0.008)]
        parts.append(decal(body, "Tail", bar, "tail", "rear", 0.0055, level=2))
    for sd in (1, -1):
        if st == 0:
            shp = [(0.62 * hwR, yl + 0.03), (0.93 * hwR, yl + 0.02), (0.93 * hwR, yl - 0.05), (0.7 * hwR, yl - 0.035)]
        elif st == 1:
            shp = [(0.55 * hwR, yl + 0.035), (0.92 * hwR, yl + 0.03), (0.9 * hwR, yl - 0.07), (0.58 * hwR, yl - 0.07)]
        elif st == 2:
            shp = [(0.6 * hwR, yl + 0.03), (0.92 * hwR, yl + 0.03), (0.92 * hwR, yl - 0.08), (0.86 * hwR, yl - 0.08),
                   (0.86 * hwR, yl - 0.01), (0.6 * hwR, yl + 0.0)]
        elif st == 3:
            cx = 0.75 * hwR
            shp = [(cx + 0.075 * math.cos(a * math.pi / 8), yl - 0.02 + 0.055 * math.sin(a * math.pi / 8)) for a in range(16)]
        else:
            shp = [(0.6 * hwR, yl + 0.015), (0.93 * hwR, yl + 0.012), (0.93 * hwR, yl - 0.02), (0.6 * hwR, yl - 0.012)]
        parts.append(decal(body, "TailLens", shp if sd > 0 else mirror_poly(shp), "lens", "rear", 0.0045))
        inner = [(p[0] * 0.98 + 0.01, p[1]) for p in shp]
        # LED çizgisi (biçimin üst kenarı boyunca)
        ys = [p[1] for p in shp]
        xs = [p[0] for p in shp]
        led = [(min(xs) + 0.02, max(ys) - 0.012), (max(xs) - 0.01, max(ys) - 0.014), (max(xs) - 0.01, max(ys) - 0.026),
               (min(xs) + 0.02, max(ys) - 0.024)]
        parts.append(decal(body, "TailLed", led if sd > 0 else mirror_poly(led), "tail", "rear", 0.006, level=2))
    # difüzör bölgesi (petek) ve kanatçıklar
    dy1 = base + (0.2 if kind != "suv" else 0.15)
    dif = [(-0.78 * hwR, dy1), (0.78 * hwR, dy1), (0.82 * hwR, base + 0.01), (-0.82 * hwR, base + 0.01)]
    parts.append(decal(body, "Diffuser", dif, "mesh", "rear", 0.003))
    if kind != "suv":
        gl = [(-0.76 * hwR, dy1 + 0.006), (0.76 * hwR, dy1 + 0.006), (0.76 * hwR, dy1 - 0.006), (-0.76 * hwR, dy1 - 0.006)]
        parts.append(decal(body, "GlowR", gl, "glow", "rear", 0.0045, level=1))
    nf = c["fins"]
    for k in range(nf):
        fx = 0.0 if nf == 1 else -0.62 * W + k * 1.24 * W / (nf - 1)
        parts.append(box("Fin", (0.012, 0.13, 0.42), (fx, base + 0.04, -2.12 * L), "carbon"))
    # egzozlar
    ex = c["ex"]
    epos = []
    ey = base + 0.1
    if ex == 1:
        epos = [(x, ey, 0.042) for x in (-0.64 * W, -0.52 * W, 0.52 * W, 0.64 * W)]
    elif ex == 2:
        epos = [(x, top - 0.2, 0.06) for x in (-0.1, 0.1)]
    elif ex == 4:
        epos = [(x, ey, 0.046) for x in (-0.24, -0.09, 0.09, 0.24)]
    elif ex == 0:
        epos = [(x, ey, 0.055) for x in (-0.13, 0.13)]
    empties = []
    for i, (x, y, er) in enumerate(epos):
        zt = -2.28 * L
        parts.append(cyl("Exhaust", er, 0.24, (x, y, zt + 0.03), "chrome", "z", 20))
        parts.append(cyl("ExhaustIn", er * 0.8, 0.02, (x, y, zt - 0.085), "under", "z", 20))
        empties.append(((x, y, zt - 0.12), "EX_%d" % i))
    if not empties:
        empties.append(((0.0, ey, -2.32 * L), "EX_0"))
    return empties


# ------------------------------------------------------------------ aynalar, kanat, yüzgeç, iç mekân
def mirrors(c, s, parts):
    W, L = c["W"], c["L"]
    yg = YC - 0.35 * c["ws"]
    cv = {k: Curve(v) for k, v in s.items() if isinstance(v, list)}
    zm = s["zb"] - (0.2 if c["kind"] == "mid" else 0.28)
    x6 = cv["x6"](zm) * 1.0
    y6 = cv["y6"](zm) + yg
    for sd in (1, -1):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=0.072, location=G(sd * (x6 + 0.17), y6 + 0.05, zm * L - 0.05))
        m = bpy.context.active_object
        m.name = "Mirror"
        m.scale = (1.5, 0.8, 0.55)
        m.rotation_euler = (0.0, 0.0, sd * 0.25)
        m.data.materials.append(MATS["paint"])
        for p in m.data.polygons:
            p.use_smooth = True
        parts.append(m)
        # cam yüzü (arka, koyu)
        parts.append(box("MirrorGlass", (0.17, 0.055, 0.006), (sd * (x6 + 0.17), y6 + 0.05, zm * L - 0.092), "chrome"))
        parts.append(box("MirrorArm", (0.13, 0.025, 0.05), (sd * (x6 + 0.07), y6 + 0.02, zm * L - 0.02), "black",
                         rot=(0, 0, sd * -0.35)))


def wing_obj(c, s, kind_w):
    W, L = c["W"], c["L"]
    yg = YC - 0.35 * c["ws"]
    cv = {k: Curve(v) for k, v in s.items() if isinstance(v, list)}
    objs = []
    if kind_w == 1:
        # bagaj dudağı: ince kanat profili, kuyruğun üst kenarında
        z = -2.2
        y = max(cv["y8"](z), cv["y5"](z)) + yg + 0.005
        prof = [(0.0, 0.0), (-0.06, 0.018), (-0.16, 0.032), (-0.2, 0.03), (-0.17, 0.012), (-0.05, -0.006)]
        span = 0.8 * W
        objs.append(extrude_profile("Wing1", prof, span, (0, y, z * L + 0.08), "carbon"))
    else:
        z = -2.05
        deck = cv["y8"](z) + yg
        y = deck + 0.3
        prof = [(0.0, 0.0), (-0.07, 0.035), (-0.2, 0.055), (-0.34, 0.045), (-0.38, 0.03), (-0.3, 0.012), (-0.12, -0.01)]
        objs.append(extrude_profile("Wing2", prof, 0.92 * W, (0, y, z * L + 0.1), "carbon", angle=-0.12))
        for sd in (1, -1):
            objs.append(box("Wing2", (0.012, 0.2, 0.46), (sd * 0.92 * W, y + 0.02, z * L - 0.06), "carbon", bevel=0.003))
            objs.append(box("Wing2", (0.03, 0.34, 0.12), (sd * 0.4, deck + 0.14, z * L - 0.02), "carbon",
                            rot=(math.radians(-18), 0, 0), bevel=0.004))
    ob = join(objs, "Wing%d" % kind_w)
    return ob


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
    return ob


def join(objs, name):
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


def roof_extras(c, s, parts):
    W, L = c["W"], c["L"]
    yg = YC - 0.35 * c["ws"]
    cv = {k: Curve(v) for k, v in s.items() if isinstance(v, list)}
    if c.get("fin"):
        verts = []
        n = 14
        z0, z1 = -0.3, -2.12
        for k in range(n + 1):
            t = k / n
            z = z0 + (z1 - z0) * t
            yb = cv["y8"](z) + yg - 0.01
            hgt = 0.16 * math.sin(math.pi * min(t * 1.2, 1.0) * 0.5) * (1.0 - 0.3 * t)
            verts += [G(-0.006, yb, z * L), G(0.006, yb, z * L), G(0.004, yb + hgt, z * L), G(-0.004, yb + hgt, z * L)]
        faces = []
        for k in range(n):
            a = 4 * k
            for q in range(4):
                faces.append((a + q, a + (q + 1) % 4, a + 4 + (q + 1) % 4, a + 4 + q))
        parts.append(mesh_obj("SharkFin", verts, faces, [0] * len(faces), ["paint"], smooth=True))
    if c.get("scoop"):
        z = -0.25
        y = cv["y8"](z) + yg
        parts.append(box("Scoop", (0.34, 0.07, 0.62), (0, y + 0.005, z * L - 0.2), "paint", bevel=0.032))
        parts.append(box("ScoopIn", (0.26, 0.045, 0.02), (0, y + 0.012, z * L + 0.11), "mesh"))


def interior(c, s):
    W, L = c["W"], c["L"]
    yg = YC - 0.35 * c["ws"]
    cv = {k: Curve(v) for k, v in s.items() if isinstance(v, list)}
    objs = []
    ex, ey, ez = s["eye"]
    ey += yg
    fl = cv["floor"](0.0) + yg + 0.1
    belt = cv["y6"](ez) + yg
    # taban, torpido, konsol
    objs.append(box("Floor", (1.5 * W, 0.04, 1.9), (0, fl, ez * L), "interior"))
    zd = s["sw"][2] * L - 0.25
    objs.append(box("Dash", (1.45 * W, 0.22, 0.42), (0, belt - 0.07, zd), "interior", bevel=0.04))
    objs.append(box("Screen", (0.32, 0.12, 0.01), (0.0, belt + 0.02, zd - 0.215), "screen", rot=(0.4, 0, 0)))
    objs.append(box("Cluster", (0.26, 0.09, 0.01), (ex, belt + 0.03, zd - 0.215), "screen", rot=(0.5, 0, 0)))
    objs.append(box("Console", (0.22, 0.2, 1.0), (0, fl + 0.12, ez * L + 0.05), "interior", bevel=0.03))
    # koltuklar (kova)
    for sx in (ex, -ex):
        objs.append(box("Seat", (0.48, 0.12, 0.5), (sx, fl + 0.12, ez * L - 0.05), "seat", bevel=0.04))
        objs.append(box("SeatBack", (0.48, 0.62, 0.12), (sx, fl + 0.45, ez * L - 0.35), "seat", rot=(-0.28, 0, 0), bevel=0.04))
        for bx in (-0.22, 0.22):
            objs.append(box("Bolster", (0.07, 0.5, 0.14), (sx + bx, fl + 0.44, ez * L - 0.32), "accent", rot=(-0.28, 0, 0), bevel=0.02))
    if c.get("doors", 2) == 4:
        objs.append(box("Bench", (1.2 * W, 0.14, 0.5), (0, fl + 0.13, ez * L - 0.95), "seat", bevel=0.04))
        objs.append(box("BenchBack", (1.2 * W, 0.5, 0.12), (0, fl + 0.42, ez * L - 1.22), "seat", rot=(-0.25, 0, 0), bevel=0.04))
    else:
        objs.append(box("Bulkhead", (1.4 * W, 0.6, 0.06), (0, fl + 0.3, ez * L - 0.62), "interior"))
    return join(objs, "Interior")


def steering(c, s):
    yg = YC - 0.35 * c["ws"]
    sx, sy, sz = s["sw"]
    sy += yg
    sz *= c["L"]
    bpy.ops.mesh.primitive_torus_add(major_radius=0.175, minor_radius=0.017, major_segments=40, minor_segments=10,
                                     location=(0, 0, 0))
    t = bpy.context.active_object
    t.data.materials.append(MATS["interior"])
    for p in t.data.polygons:
        p.use_smooth = True
    # kollar
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0))
    sp = bpy.context.active_object
    sp.scale = (0.34, 0.035, 0.02)
    sp.data.materials.append(MATS["interior"])
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.055, depth=0.05, location=(0, 0, 0))
    hub = bpy.context.active_object
    hub.data.materials.append(MATS["black"])
    ob = join([t, sp, hub], "SteeringWheel")
    # Blender z ekseni = Godot y; direksiyon düzlemi Blender XY → Godot XZ (eksen Godot y). Godot'ta eğilip konumlanır.
    ob["sw_pos"] = [sx, sy, sz]
    return ob, (sx, sy, sz)


# ------------------------------------------------------------------ bir araç
def build_car(cid):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
    mats()
    c = dict(CARS[cid])
    c["sigil"] = sum(ord(ch) for ch in cid) % 6
    c["style"] = sum(ord(ch) for ch in cid) % 8
    s = shapes(c["kind"], c)
    body, _ = build_body(c, s)
    parts = cut_arches(body, c)
    front(body, c, s, parts)
    side(body, c, s, parts)
    exs = rear(body, c, s, parts)
    mirrors(c, s, parts)
    roof_extras(c, s, parts)
    static = join([body] + parts, "Body")
    for p in static.data.polygons:
        pass
    w1 = wing_obj(c, s, 1)
    w2 = wing_obj(c, s, 2)
    inter = interior(c, s)
    sw, swp = steering(c, s)
    # boş düğümler: egzoz uçları, göz, direksiyon merkezi
    for (pos, name) in exs + [((s["eye"][0], s["eye"][1] + YC - 0.35 * c["ws"], s["eye"][2] * c["L"]), "Eye"),
                              (swp, "SteeringPivot")]:
        e = bpy.data.objects.new(name, None)
        e.location = G(*pos)
        link(e)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, cid + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True,
                              export_materials="EXPORT", export_normals=True, export_texcoords=False, export_extras=True)
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == "MESH"}
    print("OK", cid, path, "tris", tris)


if __name__ == "__main__":
    ids = [a for a in sys.argv[1:] if a in CARS] or list(CARS)
    for cid in ids:
        build_car(cid)
