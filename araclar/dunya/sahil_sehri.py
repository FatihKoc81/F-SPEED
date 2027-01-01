"""Sahil Şehri • FK GAME. Build the driving table and batched world on the desktop.
Run python3 araclar/dunya/sahil_sehri.py with NumPy, SciPy and Pillow.
Coordinates in metres. The home straight faces -Z, water is to the right.
"""
import base64
import json
from pathlib import Path

import numpy as np
from scipy.spatial import cKDTree, Delaunay
from scipy.interpolate import LinearNDInterpolator

from glt import W, normals
from gur import fbm, ss, dalga2
from yapi import Ag, dort, kutu, yer, silindir, serit
from yolcizgi import egri, cerceve, egrilik, ideal, hiz
from sehir import bina
from esya import PU

OUT = Path(__file__).resolve().parents[2] / "godot/assets/dunya"
# Veyra: waterfront, ridge road, market, marina. (x, z, height)
ROUTE = [
    (0, 0, 2), (0, -128, 2), (0, -287, 2), (-6, -398, 3),
    (-52, -513, 9), (-163, -577, 18), (-302, -564, 28),
    (-408, -632, 39), (-544, -642, 47), (-637, -542, 53),
    (-643, -429, 48), (-567, -349, 41), (-482, -272, 33),
    (-482, -172, 24), (-575, -81, 16), (-614, 18, 10),
    (-574, 111, 6), (-468, 142, 4), (-336, 130, 3),
    (-267, 185, 2), (-216, 265, 2), (-110, 291, 2),
    (-28, 250, 2), (0, 164, 2), (0, 79, 2)]
P, length = egri(ROUTE)
T, R = cerceve(P)
n = len(P)
ds = length / n
route = cKDTree(P[:, (0, 2)])
bend = dalga2(egrilik(P), 4)
finish = int(route.query([-219, 261])[1])
forest = ss(188, 265, -P[:, 0]) * ss(15, 110, -P[:, 2])
town = ss(65, 158, -P[:, 0]) * ss(-82, 42, P[:, 2])
width = 8.6 - 2 * forest - 3.15 * town
wall = width + .52
line = ideal(P, R, 6.45) * .76
velocity, _ = hiz(P, R, line, g=14.5, vm=85., fren=12.)
sun = np.array([.88, .91, -.42])
sun /= np.linalg.norm(sun)
up = np.array([0., 1., 0.])
east = np.array([1., 0., 0.])
south = np.array([0., 0., 1.])
rng = np.random.default_rng(810106)
scene = Ag(112.)
white = (.78, .77, .72, 1)
navy = (.012, .041, .103, 1)
blue = (.012, .21, .46, 1)
cyan = (.01, .58, .62, 1)
coral = (.86, .065, .025, 1)
dark = (.038, .052, .071, 1)


def box(center, half_size, color, axis=east, mat="renk", faces="xXyYzZ"):
    scene.ek(mat, *kutu(yer(center, axis), half_size, yuz=faces), C=color)


def rod(a, b, base, end, color, sides=6, mat="renk"):
    scene.ek(mat, *silindir(a, b, base, end, sides), C=color)


def grid(rows, cols):
    p = np.arange(rows*cols).reshape(rows, cols)[:-1, :-1].reshape(-1, 1)
    return (p + [0, 1, cols, 1, cols+1, cols]).reshape(-1, 3)


def terrain():
    # The two side loops fit exactly under the curb. Keep the triangulation
    # outside the road so the collision surface wins even on steep sections.
    rings = [(P+R*(wall+.28)[:, None]*s)[:, (0, 2)] for s in [-1, 1]]
    for step, low, high in [(4, 9, 38), (10, 38, 110), (22, 110, 330), (43, 330, 1250)]:
        x, z = np.mgrid[-1650:90:step, -1680:1250:step]
        xz = np.c_[x.ravel(), z.ravel()] + rng.uniform(-.34, .34, (x.size, 2))*step
        dist, j = route.query(xz)
        rings.append(xz[(dist > np.maximum(low, wall[j]+1.5)) & (dist < high)])
    xz = np.vstack(rings)
    x, z = xz.T
    d, j = route.query(xz)
    ridge = ss(180, 540, -x) * ss(10, 300, -z)
    hill = fbm(x/175, z/175, 6, 12)
    rise = ss(9, 58, d)
    base = P[j, 1]-.1 + rise*ridge*((hill-.35)*62 + 6)
    back = ss(65, 230, d)
    height = base*(1-back) + back*(1.65+ridge*hill*142)
    height += ss(200, 590, d)*(1-ss(-510, 105, x))*(59+144*hill)
    # The distant cape tapers into the water without a vertical edge.
    height += ss(0, 220, -z-585)*(1-ss(-205, 12, x))*(11+51*hill)
    shore = ss(16, 90, d) * ss(412,525,-z) * ss(-130,14,x)
    height = height*(1-shore)+1.72*shore
    height = np.where(x > 15, 1.76 - (x-15)*.108 + .2*np.sin(z/27), height)
    height[:2*n] = np.tile(P[:, 1]-.08, 2)
    tri = Delaunay(xz)
    sample = LinearNDInterpolator(tri, height)
    points = np.c_[x, height, z]
    idx = tri.simplices[:, ::-1]
    mid = xz[idx].mean(1)
    dist, j = route.query(mid)
    idx = idx[dist > wall[j]+.18]
    norm = normals(points, idx)
    tint = np.c_[np.zeros(len(x)), ss(50, 170, height)*.65, 1-ss(20, 138, d),
                 .54+.46*ss(-.28, .8, norm@sun)]
    # Grey paving, fine sand and rock/forest use different draw materials.
    region = np.where(x > 15, 2, np.where((ridge > .12) | (height > 9)
                                           | ((x < -14) & (z < -405)), 0, 1))
    groups = np.c_[np.floor(xz[idx].mean(1)/250), np.max(region[idx], axis=1)]
    for k, key in enumerate(np.unique(groups, axis=0)):
        selected = idx[(groups == key).all(1)]
        v, ix = np.unique(selected, return_inverse=True)
        mat = ("arazi", "promenade", "sand")[int(key[-1])]
        # Only the terrain shader expects packed biome data. Sand and paving
        # use literal albedo in the same channels.
        color = tint[v].copy()
        if mat != "arazi":
            color[:, :3] = 1.0
        scene.ek(mat, points[v], norm[v], xz[v], ix, C=color, grup=k)
    return sample


ground = terrain()
# Broadleaf trees and pines share the existing near geometry / far atlas.
dims = np.array([[6.82,13.73],[5.43,15.81],[4.44,9.37],[2.76,3.15],[3.84,19.2],[3.32,14.26]])
x, z = np.mgrid[-970:-116:7, -965:50:7]
xx = np.c_[x.ravel(), z.ravel()] + rng.uniform(-3, 3, (x.size, 2))
dist, near = route.query(xx)
xx = xx[(dist > 14) & (dist < 281) & (forest[near] > .32)
        & (rng.random(len(xx)) < .84-.46*ss(65, 235, dist))]
trees = np.c_[xx[:,0], ground(xx)-.7, xx[:,1], rng.uniform(0, 6.28, len(xx)),
              rng.uniform(.8, 1.56, len(xx)), rng.choice([0,1,4,4,5], len(xx))]
cell = np.floor(xx/110).astype(int)
for cx, cz in np.unique(cell, axis=0):
    v = trees[(cell == (cx, cz)).all(1)]
    which = v[:, 5].astype(int)
    radius, height = (dims[which]*v[:,4,None]).T
    pos, norm, tex, colors = [], [], [], []
    for axis in (0, 1):
        yaw = axis*np.pi/2 + .3 + v[:,3]
        right = np.c_[np.cos(yaw), np.zeros(len(v)), -np.sin(yaw)]
        for side, top in [(-1,0), (1,0), (1,1), (-1,1)]:
            pos.append(v[:,:3]+right*(side*radius[:,None])+up*(top*height[:,None]))
            normal = right*side*.65 + up*(.54+top*.31)
            norm.append(normal/np.linalg.norm(normal, axis=1, keepdims=True))
            tex.append(np.c_[(which*341+1+339*(side+1)/2)/2048, np.full(len(v), (axis+1-top)*.5)])
            colors.append(np.c_[np.ones(len(v)), (v[:,0]*.731+v[:,2]*.317)%1,
                                np.zeros(len(v)), np.ones(len(v))])
    ix = (np.arange(len(v)*2)[:,None]*4+[0,1,2,0,2,3]).ravel()
    scene.ek("uzak", np.stack(pos,1), np.stack(norm,1), np.stack(tex,1), ix,
             C=np.stack(colors,1).reshape(-1,4), grup="u0_%d_%d" % (cx, cz))

close = []
for side in (-1,1):
    for step, outer, choices in [(2, 4, [3,3,3,10,11]), (4, 8, [1,2,4,5])]:
        j = np.where(forest > .14)[0][::step]
        xz = (P[j]+R[j]*(side*(wall[j]+rng.uniform(1.6,outer,len(j))))[:,None])[:, (0,2)]
        close.extend(np.c_[xz[:,0], ground(xz)-.27, xz[:,1], rng.uniform(0, 6.28,len(j)),
                           rng.uniform(.72,1.14,len(j)), rng.choice(choices,len(j))])
# Transition from the last apartment to the first wooded curve.
garden = np.random.default_rng(450)
for side, lo, hi in [(-1,199,307), (1,228,307)]:
    j = np.arange(lo,hi,3)
    xz = (P[j]+R[j]*(side*(wall[j]+garden.uniform(4.5,9.,len(j))))[:,None])[:,(0,2)]
    close.extend(np.c_[xz[:,0], ground(xz)-.32, xz[:,1], garden.uniform(0,6.28,len(j)),
                       garden.uniform(.74,1.15,len(j)), garden.choice([0,1,2,3,4,5,10],len(j))])
close = np.asarray(close)


def roads():
    # World-space crown shadows for devices without a shadow map.
    canopy = np.vstack([trees, close[close[:,5] < 6]])
    rad, ht = (dims[canopy[:,5].astype(int)]*canopy[:,4,None]).T
    j = route.query(canopy[:,(0,2)])[1]
    dy = canopy[:,1]+ht*.67-P[j,1]
    shadows = cKDTree(canopy[:,(0,2)]-dy[:,None]*sun[[0,2]]/sun[1])
    for start in range(0,n,64):
        q = np.arange(start, min(n,start+64)+1)
        j = q % n
        u = wall[j,None]*np.linspace(-1,1,17)[None,:]
        v = np.broadcast_to((q-start)[:,None]*ds, u.shape)
        p = P[j,None]+u[:,:,None]*R[j,None]
        d, k = shadows.query(p.reshape(-1,3)[:,(0,2)])
        shade = .09+.91*ss(.45,1.1,d/rad[k])
        tire = np.exp(-((abs(u-line[j,None])-.88)/.9)**2)*(.16+np.minimum(.41,abs(bend[j,None])*34))
        # Green encodes half-width in metres / 10, blue distance along a lamp cycle.
        rgb = np.c_[tire.ravel(), np.repeat(width[j]/10,17),
                    np.repeat(1-abs((j+8)%16-8)/8,17), shade]
        scene.ek("yol", p, np.repeat(np.cross(R[j],T[j]),17,axis=0), np.stack((u,v),-1),
                 grid(*u.shape), C=rgb, grup=start)
        for s in (-1,1):
            edge = P[j]+R[j]*(s*wall[j])[:,None]
            outer = edge+s*R[j]*(.72+4*(1-forest[j]))[:,None]
            # Kerb, promenade, barrier with a raised top and continuous crash face.
            def band(mat, a, b, color, scale=1.):
                scene.ek(mat, *serit(a, b, 0., scale, v[:,0], ters=s < 0), C=color, grup=start)
            band("promenade", edge+up*.13, outer+up*.13, (1,1,1,1), 4)
            band("renk", edge-up*.16, edge+up*.13, white)
            h = .58+.26*forest[j]
            rim = edge+up*h[:,None]
            band("rail", edge, rim, (1,1,1,1))
            band("rail", rim+s*R[j]*.2, edge+s*R[j]*.2, (1,1,1,1))
            band("renk", rim, rim+s*R[j]*.2, white)
    for i in range(0,n,16):
        for s in (-1,1):
            r = R[i]*s
            p = P[i]+r*(wall[i]+.52)
            a = p+up*8.35
            b = a-r*3.25+up*.55
            rod(p, a, .125, .068, dark)
            rod(a, b, .08, .046, dark)
            box(b, (.61,.075,.17), (.75,.76,.78,1), r)
            box(p+up*.62,(.17,.62,.17),dark,r)
            if forest[i] < .12 and (s == 1 or abs(P[i,2]) > 68):
                # Vertical racing pennant with a contrasting hem.
                box(p+up*5.7-r*.64,(.54,1.4,.04), blue if i%32 else coral, r)
                box(p+up*4.39-r*.64,(.54,.085,.05),white,r)
    for i in range(0,n,4):
        for s in (-1,1):
            if (s == 1 and P[i,0] > -16) or (i%44 > 12 and not (s == -1 and abs(P[i,2]) < 67)):
                continue
            c = P[i]+R[i]*s*(wall[i]-.05)+up*.68
            x = s*np.cross(up,-R[i])
            slot = (i//44 + (0 if s == -1 else 3))%8
            u0,v0,u1,v1 = PU(slot)
            scene.ek("pano", *dort(c-2.67*x-.59*up, c+2.67*x-.59*up, c+2.67*x+.59*up,
                                    c-2.67*x+.59*up, (u0,v1),(u1,v1),(u1,v0),(u0,v0)))
    # Staggered grid paint + two zebra crossings on the promenade.
    for i in range(7):
        for dx in [-4.5, 0, 4.5]:
            p = P[-5-5*i] + east*dx
            box(p+up*.018-south*2.7,(1.4,.008,.08),white)
            for side in [-1,1]:
                box(p+up*.018-south*2.06+east*side*1.335,(.065,.008,.56),white)
    for z in [-128., -281.]:
        for x in np.arange(-7.6,8,.95):
            box(np.array([x,2.022,z]),(.24,.007,1.58),white)
    for j in range(34):
        for k in range(2):
            box(P[0]+up*.018+east*(j-16.5)*.5+south*(k-.5)*.5,
                (.25,.007,.25), white if (j+k)%2 else dark)


roads()


def stands():
    # Four shaded grandstands face the starting grid. Raised and raked seating.
    for z in (-42, -14, 14, 42):
        for row in range(7):
            c = np.array([-11.85-row*.93, 2.8+row*.52, z])
            box(c-up*.38, (.51,.38,13.82), blue if row%2 else navy)
            for col in range(7):
                p = c+south*(col-3)*3.92
                slot = rng.integers(8)
                u, v = (slot%4)/4, (slot//4)/2
                a = p+1.96*south
                b = p-1.96*south
                scene.ek('seyirci', *dort(a,b,b+2.16*up,a+2.16*up,
                                         (u,v+.5), (u+.25,v+.5), (u+.25,v+.225), (u,v+.225)))
        for off in (-13.5, 0, 13.5):
            p = np.array([-18., 2., z+off])
            rod(p, p+up*8.4, .19, .15, white)
            rod(p+up*6, p+up*8+east*7.5, .09, .08, white)
        box(np.array([-14.7,10.,z]), (5.1,.19,13.98),white)
        box(np.array([-9.58,10.,z]), (.08,.37,13.98),navy)
        box(np.array([-9.48,9.7,z]), (.06,.055,13.98),cyan)
        box(np.array([-18.6,5.,z]), (.2,3.7,13.9),navy)
    # A lightweight gantry with two fins, an LED header and contrast stripes.
    for side in (-1,1):
        p = P[0]+east*side*9.62
        box(p+up*3.6,(.42,3.6,.58),navy)
        box(p+up*3.6+south*.59,(.135,3.6,.04),cyan)
        rod(p+up*4.4, p+up*6.3-east*side*2.3, .11,.11,white)
    box(P[0]+up*7,(10.25,1.02,.55),navy)
    for h in (6.03, 7.97):
        box(P[0]+up*h,(10.26,.052,.565),cyan)
    for side in (-1,1):
        for k in range(5):
            p = P[0]+east*side*(6.5+.64*k)+south*.58
            rod(p+up*6.39, p+up*7.61+east*.62, .17,.17, coral if k < 3 else white)


def blocks():
    count = 0
    # Beachfront apartments, sculpted cornices, full-depth balconies and railings.
    for z in range(-378,218,35):
        x = -34 if abs(z) < 76 else -27
        floors = int(rng.integers(8,17))
        base = np.array([float(x),1.28,float(z)])
        tones = [(1.00,.84,.68,1),(.81,.95,1.,1),(1.,.91,.77,1),
                 (.80,.91,.82,1),(.93,.80,.82,1),(1.,1.,.91,1)]
        tint = tones[count%len(tones)]
        bina(scene, base, east, 29, 19, floors*3.3+4.4, int(rng.choice([0,1])), rng, facade_tint=tint)
        cream = [( .83,.73,.57,1),(.83,.86,.89,1),(.71,.58,.47,1),
                 (.66,.76,.67,1),(.82,.62,.57,1)][count%5]
        for off in (-14,0,14):
            box(base+east*9.77+south*off+up*(floors*1.65+2.4),
                (.36,floors*1.65+2.4,.28),cream)
        # Individual balconies, recessed glass doors with real sill and vertical rails.
        # Group detail by town cell; no extra per-window draw calls.
        for j in range(floors):
            p = base + east*10.35 + up*(4.48+j*3.3)
            for i, off in enumerate((-10.8,-3.6,3.6,10.8)):
                c = p+south*off
                w = (2.73 if (count+j+i)%3 else 3.05)
                projection = (1.16 if (count+i)%3 else .89)
                box(c, (projection,.13,w),cream,mat="terrace")
                glasspos=c-east*.78+up*1.28
                box(glasspos,(.04,.92,1.23),(.14,.21,.27,1),mat="glassdetail",faces="X")
                # Framing mullions, balcony edge cap and three rail uprights.
                box(glasspos+up*.99,(.065,.046,1.29),white,mat="terrace")
                box(glasspos+south*1.29,(.065,.99,.045),cream,mat="terrace")
                box(glasspos-south*1.29,(.065,.99,.045),cream,mat="terrace")
                box(glasspos,(.065,.99,.038),cream,mat="terrace")
                box(c+up*1.03+east*(projection-.05),(.075,.045,w),white,mat="terrace")
                box(c+up*.46+east*(projection-.05),(.045,.36,w),(.15,.27,.29,1),mat="balconyglass",faces="X")
                for k in (-w,-w/2,0.,w/2,w):
                    box(c+up*.54+east*(projection-.04)+south*k,(.046,.50,.042),cream,mat="terrace")
                if (count+j+i)%5 == 0:
                    box(c+up*.28+south*(w-.42),(.24,.17,.38),(.30,.16,.09,1),mat="terrace")
                    box(c+up*.51+south*(w-.42),(.28,.20,.42),(.18,.33,.10,1),mat="terrace")
        count += 1
    # Tight inner streets with shop fronts. Check all corners against the road.
    occupied = []
    for side in (-1,1):
        for i in np.where(town > .2)[0][::12]:
            c = P[i] + side*R[i]*(wall[i]+12.3)
            on = -side*R[i]
            across = np.cross(up,on)
            w = rng.uniform(15,21)
            corners = np.array([c+on*u+across*v for u in [-7,7] for v in [-w/2,w/2]])
            d,j = route.query(corners[:,(0,2)])
            if min(d-wall[j]) < 3.3 or any(np.linalg.norm(c-o)<18 for o in occupied):
                continue
            c[1] = P[i,1]-.85
            occupied.append(c)
            bina(scene,c,on,w,14,rng.uniform(10,27),int(rng.choice([0,1,4,5])),rng)
            count += 1
    for x in range(-662,-48,42):
        for z in range(-383,396,43):
            if (x < -343 and z < 0) or (x < -205 and z < -132) or rng.random() < .34:
                continue
            d,j = route.query([x,z])
            if d<58 or d>245 or forest[j]>.32:
                continue
            c = np.array([x, float(ground([x,z])[0])-.9, z])
            bina(scene,c,east,27,25,rng.uniform(19,84),int(rng.choice([0,2,4])),rng,False)
            count += 1
    return count


def waterfront():
    # Water depth drives the surf and turquoise shallows.
    x, z = np.meshgrid([19, 29, 33, 39, 52, 75, 128, 2600], np.linspace(2440, -2440,85))
    scene.ek("su", np.stack([x,x*0,z],-1), np.tile(up,(x.size,1)),
             np.stack([x,z],-1), grid(*x.shape), C=np.c_[ss(27,82,x.ravel()),np.ones((x.size,3))])
    for z in np.arange(-390,305,10):
        if rng.random() > .64:
            continue
        x = rng.uniform(20,26)
        p = np.array([x,float(ground([x,z])[0]),z])
        rod(p-up*.3,p+up*2.67,.042,.034,white)
        color = [blue,coral,cyan,(.9,.52,.04,1)][rng.integers(4)]
        for k in range(12):
            a,b = np.arange(k,k+2)*np.pi/6
            d = p+up*2.02
            v = d + (east*np.cos(a)+south*np.sin(a))*1.58
            w = d + (east*np.cos(b)+south*np.sin(b))*1.58
            scene.ek("fabric", *dort(w,v,p+up*2.63,p+up*2.63), C=white if k%2 else color)
    # Hull, gunwale, cabin, mast, boom and sewn sails. No external boat assets.
    for j,z in enumerate(range(-490,321,73)):
        p = np.array([rng.uniform(65,145),0.,z])
        a = rng.uniform(-.78,.78)
        u = np.cos(a)*south + np.sin(a)*east
        v = np.cross(u,up)
        for side in (-1,1):
            def hull(h, k):
                return [p+up*h+u*t+side*v*b*k for t,b in [(-7,0),(-3,1.86),(3,1.93),(6,1.23)]]
            for h1,h2,k1,k2,c in [(-.55,.35,.63,.87,navy),(.35,1.45,.87,1,white)]:
                scene.ek("fabric", *serit(np.array(hull(h1,k1)),np.array(hull(h2,k2)),0,1,np.arange(4.)),C=c)
        box(p+up*1.37,(4.68,.14,1.7),white,u)
        box(p+up*2.02+u*.76,(2.2,.51,1.43),navy,u)
        box(p+up*2.61+u*.76,(2.45,.1,1.53),white,u)
        rod(p,p+up*16,.10,.042,white)
        rod(p+up*3,p+up*3+u*5.5,.067,.06,dark)
        for s in (-1,1):
            top = p+up*(15.66 if s==1 else 12.3)
            scene.ek("fabric", *dort(p+up*3.15+u*.22*s,p+up*3.15+u*s*5.2,
                                     top+u*.33*s,top+u*.22*s),C=white if s==1 else [coral,blue,cyan][j%3])


stands()
buildings = blocks()
waterfront()

# A template for one curved palm. The runtime instances both LODs by street block.
def palm(near):
    mat = "palm" if near else "crown"
    g = Ag(1e6)
    count = 16 if near else 5
    for j in range(count):
        a,b = np.array([j,j+1])/count
        def trunk(t):
            return east*(1.5*t*t-.65*t)+up*(10*t)
        g.ek(mat,*silindir(trunk(a),trunk(b),.26-.087*a,.246-.087*b,8 if near else 5),
             C=(.23,.14,.073,0.))
    for j in range(24 if near else 15):
        a = j*2.39996
        d = east*np.cos(a)+south*np.sin(a)
        side = np.cross(up,d)
        ring = j%4
        t = np.linspace(0,1,10 if near else 5)[:,None]
        sag = 4.75-ring*.73
        spine = trunk(1)+d*t*(4.36-.32*ring+.36*np.sin(j))+up*(t*(3.25+.59*ring)-sag*t*t-.18+ring*.08)
        span = .06+np.sin(t*np.pi)**.6*(.66-.038*ring)
        color = np.array([.085,.27,.015,1.]) * (.62+.38*(j%7)/6)
        color[3] = 1.
        for s in [-1,1]:
            edge = spine+(side*s-up*.48+d*.53)*span
            g.ek(mat,*serit(spine,edge,0.,1.,t.ravel(),ters=s==1),C=color)
    for _,p,norm,uv,ix,colors in g.al():
        scene.ek(mat,p,norm,uv,ix,C=colors,grup="model")


palm(True)
palm(False)


def write_scene():
    world = W()
    world.j["asset"]["generator"] = "FK GAME / Sahil Sehri"
    for (key,mat),p,norm,uv,ix,color in scene.al():
        assert np.isfinite(p).all() and np.isfinite(norm).all() and len(ix)%3 == 0
        name = mat+"_"+("%d_%d"%key if isinstance(key, tuple) else str(key))
        mats = world.j["materials"]
        index = next((k for k,m in enumerate(mats) if m["name"] == mat),len(mats))
        if index == len(mats):
            mats.append(dict(name=mat))
        prim = world.prim(p,norm,uv,ix,index,C=color)
        world.j["meshes"].append(dict(name=name,primitives=[prim]))
        world.j["nodes"].append(dict(name=name,mesh=len(world.j["meshes"])-1))
        world.j["scenes"][0]["nodes"].append(len(world.j["nodes"])-1)
    world.save(OUT/"sahil_sehri.glb")


def pack(data):
    a = np.asarray(data,"<f4")
    assert np.isfinite(a).all()
    return base64.b64encode(a.tobytes()).decode("ascii")


write_scene()
data = dict(n=n, uzunluk=length, en=17.2, adim=ds, gunes=sun.tolist(), sprint=finish,
            bina=buildings, P=pack(P), R=pack(R), T=pack(T), hiz=pack(velocity), ideal=pack(line),
            yaricap=pack(1/np.maximum(1/9999, abs(bend))), sag=pack(wall), sol=pack(wall),
            duvar_sag=pack(P+R*wall[:,None]), duvar_sol=pack(P-R*wall[:,None]),
            bordur_sag=pack(np.ones(n)), bordur_sol=pack(np.ones(n)),
            agac=pack(trees), kenar=pack(close), turler=["mese","kayin","ihlamur","cali","cam_a","cam_b"])
(OUT/"sahil_sehri.json").write_text(json.dumps(data,allow_nan=False,separators=(",",":"))+"\n")
print(f"{length:.2f} m, {n} samples, sprint {finish*ds:.2f} m, {buildings} buildings, {len(trees)} trees")
