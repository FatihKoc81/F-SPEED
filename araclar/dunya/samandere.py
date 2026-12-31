"""Generate the Samandere circuit. Run with Python 3, numpy, scipy and Pillow.
All geometry is authored here. The tree atlas is the one used by agacmodel.py.
The phone only loads the finished GLB and the driving/instancing tables.
"""
from pathlib import Path
import base64
import json
import numpy as np
from scipy.spatial import cKDTree, Delaunay
from scipy.interpolate import LinearNDInterpolator
from glt import W, normals
from gur import fbm, ss, dalga2
from yolcizgi import egri, cerceve, egrilik, ideal, hiz

OUT = Path(__file__).resolve().parents[2] / "godot/assets/dunya"
# x, z, elevation in metres. This fictional loop is not a survey of the park.
ROUTE = [
    (0, 0, 5), (1, -79, 5), (32, -158, 7), (131, -255, 13),
    (162, -345, 19), (142, -452, 26), (180, -542, 33),
    (279, -578, 36), (410, -526, 31), (531, -518, 26),
    (609, -430, 18), (579, -330, 13), (478, -251, 10),
    (455, -153, 5), (518, -34, -4), (507, 75, -9),
    (416, 165, -12), (318, 157, -9), (218, 94, -5),
    (129, 111, 0), (42, 101, 4)]
SUN = np.array([.62, .77, -.47])
SUN /= np.linalg.norm(SUN)
WIDTH, RAIL = 12.6, 7.35
RNG = np.random.default_rng(890)
P, length = egri(ROUTE)
T, R = cerceve(P)
n = len(P)
bend = dalga2(egrilik(P), 5)
line = ideal(P, R, WIDTH / 2) * .79
velocity, _ = hiz(P, R, line, g=15.0, vm=82., fren=12.0)
path_tree = cKDTree(P[:, (0, 2)])
# Water lands in a shelf set back from the outside of the first right bend.
fall_i = int(round(139 * n / length))
pool = P[fall_i] - R[fall_i] * 23.5
pool[1] -= 1.85
flow = R[fall_i]
across = T[fall_i].copy()
across[1] = 0
across /= np.linalg.norm(across)
world = W()
world.j["asset"]["generator"] = "FK GAME / Samandere 8.9"
UP = np.array([0., 1., 0.])

def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1.e-8)

def mesh(name, pos, faces, uv, colors, norm=None):
    p = np.asarray(pos).reshape(-1, 3)
    i = np.asarray(faces).reshape(-1, 3)
    assert np.all(np.isfinite(p)) and i.min() >= 0 and i.max() < len(p)
    if norm is None:
        norm = normals(p, i)
    mat = name.split('_')[0]
    mats = world.j["materials"]
    idx = next((k for k, m in enumerate(mats) if m['name'] == mat), len(mats))
    if idx == len(mats):
        mats.append(dict(name=mat))
    prim = world.prim(p, unit(np.asarray(norm).reshape(-1, 3)), np.asarray(uv).reshape(-1, 2),
                      i, idx, C=np.broadcast_to(colors, (len(p), 4)).copy())
    world.j["meshes"].append(dict(name=name, primitives=[prim]))
    world.j["nodes"].append(dict(name=name, mesh=len(world.j["meshes"]) - 1))
    world.j["scenes"][0]["nodes"].append(len(world.j["nodes"]) - 1)

def grid(rows, cols):
    k = np.arange(rows*cols).reshape(rows, cols)[:-1, :-1].reshape(-1, 1)
    return (k + np.array([0, 1, cols, 1, cols+1, cols])).reshape(-1, 3)

def terrain_height(xz):
    x, z = xz.T
    dist, j = path_tree.query(xz)
    side = np.sum((xz-P[j][:, (0, 2)]) * R[j][:, (0, 2)], axis=1)
    # Alternate the open side of the road between a ravine and a rock cut.
    mountain = (.42 + 1.35 * np.sin(j * 10*np.pi/n + .5) * np.sign(side))
    hill = fbm(x/95, z/95, 5, 169)
    ridge = fbm(x/246, z/246, 6, 81)
    rise = np.maximum(0., dist - RAIL)
    h = P[j, 1] - .15 + rise * (.55*mountain + hill - .22)
    h += ss(10, 44, dist) * (fbm(x/19, z/19, 4, 43) - .5) * 11
    h = h * (1-ss(34, 82, dist)) + (8 + (hill-.34)*129 + (ridge-.45)*75)*ss(34, 82, dist)
    h += ss(80, 390, dist) * (145+240*(ridge-.46)+90*(hill-.45))
    local = xz-pool[[0, 2]]
    a, b = local @ across[[0, 2]], local @ flow[[0, 2]]
    weight = (1-ss(10, 27, abs(a))) * (1-ss(11, 15, b)) * (1-ss(20, 45, -b))
    bowl = pool[1] - 1.3 + 3.8*ss(6, 14, np.hypot(a, b)) + 44*ss(6, 12, -b)
    return h + weight*(bowl-h)

# A single continuous triangulation, aligned with both verges. Drop the inner
# faces so terrain can never poke through the bank at a crest.
rings = [P[:, (0,2)] + side*(RAIL+.55)*R[:, (0,2)] for side in (-1, 1)]
for spacing, low, high in [(3.5, 10, 36), (8, 36, 115), (18, 115, 290), (37, 290, 820)]:
    x, z = np.mgrid[-850:1460:spacing, -1430:1020:spacing]
    xz = np.c_[x.ravel(), z.ravel()] + RNG.uniform(-.39, .39, (x.size, 2))*spacing
    d = path_tree.query(xz)[0]
    rings.append(xz[(d >= low) & (d < high)])
xz = np.concatenate(rings)
y = terrain_height(xz)
y[:2*n] = np.tile(P[:, 1]-.10, 2)
terrain = np.c_[xz[:,0], y, xz[:,1]]
tri = Delaunay(xz)
sample_ground = LinearNDInterpolator(tri, y)
faces = tri.simplices[:, ::-1]
centres = xz[faces].mean(1)
faces = faces[path_tree.query(centres)[0] > RAIL+.48]
dn = normals(terrain, faces)
td = path_tree.query(xz)[0]
c = np.c_[np.zeros(len(y)), ss(50, 135, y)*.6, 1-ss(20, 165, td), .50+.50*ss(-.3,.76,dn@SUN)]
# Spatial chunks retain shared edge normals and exact positions.
keys = np.floor(terrain[faces].mean(1)[:, (0, 2)] / 290).astype(int)
for k, key in enumerate(np.unique(keys, axis=0)):
    selection = (keys == key).all(1)
    verts, ix = np.unique(faces[selection], return_inverse=True)
    mesh('arazi_%03d' % k, terrain[verts], ix, xz[verts], c[verts], dn[verts])

def planted(xz, types, scale, sink):
    heights = sample_ground(xz)-sink
    return np.c_[xz[:,0], heights, xz[:,1], RNG.uniform(0, 2*np.pi, len(xz)), scale, types]

def clear_view(xz):
    # Keep the cascade visible through the bend.
    s = xz-pool[[0,2]]
    a, b = s@across[[0,2]], s@flow[[0,2]]
    return (a < -76) | (a > 21) | (b < -17) | (b > 28)

# Near verge: bushes, occasional boulders and an overhanging deciduous canopy.
close = []
for side in (-1, 1):
    for step, inner, outer, choices, low, high in [
            (1, 8.25, 10.5, [3,3,3,3,3,10,11], .36, .84),
            (3, 10.8, 15, [0,1,2,4,5,4], .78, 1.35),
            (3, 14.5, 20.5, [1,2,4,5,5], .81, 1.48)]:
        j = np.arange(0, n, step)
        v = P[j]+side*R[j]*RNG.uniform(inner, outer, (len(j), 1))+T[j]*RNG.uniform(-.92,.92,(len(j),1))
        xx = v[:,(0,2)]
        xx = xx[clear_view(xx) & (path_tree.query(xx)[0] > 8.05)]
        close.append(planted(xx, RNG.choice(choices, len(xx)), RNG.uniform(low, high, len(xx)), .28))
close = np.vstack(close)
# Far trees switch between cards and the original high detail meshes by cell.
x, z = np.mgrid[-200:815:7, -800:390:7]
xx = np.c_[x.ravel(), z.ravel()] + RNG.uniform(-3, 3, (x.size, 2))
d = path_tree.query(xx)[0]
xx = xx[(d>19)&(d<198)&clear_view(xx)&(RNG.random(len(xx))<.84-.30*ss(40,160,d))]
trees = planted(xx, RNG.choice([0,1,4,4,5,5],len(xx)), RNG.uniform(.79,1.56,len(xx)), .72)
dims = np.array([[6.82,13.73],[5.43,15.81],[4.44,9.37],[2.76,3.15],[3.84,19.2],[3.32,14.26]])
cells = np.floor(xx/110).astype(int)
for cx, cz in np.unique(cells, axis=0):
    v = trees[(cells == (cx, cz)).all(1)]
    which = v[:,5].astype(int)
    r, height = (dims[which]*v[:,4,None]).T
    pos, nor, tex, colors = [], [], [], []
    for axis in (0, 1):
        yaw = axis*np.pi/2 + .3 + v[:,3]
        right = np.c_[np.cos(yaw), np.zeros(len(v)), -np.sin(yaw)]
        for side, top in [(-1,0),(1,0),(1,1),(-1,1)]:
            pos.append(v[:,:3]+right*(side*r[:,None])+UP*(top*height[:,None]))
            nor.append(unit(right*side*.65 + UP*(.54+top*.31)))
            tex.append(np.c_[(which*341+1+339*(side+1)/2)/2048, np.full(len(v), (axis+1-top)*.5)])
            colors.append(np.c_[np.ones(len(v)), (v[:,0]*.731+v[:,2]*.317)%1, np.zeros(len(v)), np.ones(len(v))])
    ix = (np.arange(len(v)*2)[:,None]*4+[0,1,2,0,2,3]).ravel()
    mesh('uzak_u0_%d_%d' % (cx,cz), np.stack(pos,1), ix, np.stack(tex,1),
         np.stack(colors,1).reshape(-1,4), np.stack(nor,1))

# Project crowns to road height for the inexpensive shadow fallback.
canopy = np.vstack([close[close[:,5] < 6],trees])
rad, ht = (dims[canopy[:,5].astype(int)]*canopy[:,4,None]).T
near = path_tree.query(canopy[:,(0,2)])[1]
dy = canopy[:,1]+ht*.67-P[near,1]
projected = canopy[:,(0,2)]-dy[:,None]*SUN[[0,2]]/SUN[1]
shadow_tree = cKDTree(projected)
def shade(x):
    d, idx = shadow_tree.query(x[:,(0,2)], k=5)
    m = (1-ss(.55, 1.06, d/np.maximum(rad[idx],.4))) * (dy[idx] > .5)
    return 1-.96*np.max(m,1)

for start in range(0,n,80):
    q = np.arange(start, min(n,start+80)+1)
    j = q%n
    for label, widths in [('yol', np.linspace(-WIDTH/2, WIDTH/2, 11)),
                           ('kenarL', [-RAIL-.55,-6.85,-WIDTH/2]),
                           ('kenarR', [WIDTH/2,6.85,RAIL+.55])]:
        u, v = np.meshgrid(widths, 2*(q-start))
        x = P[j,None]+u[:,:,None]*R[j,None]
        x[:,:,1] -= ss(WIDTH/2,RAIL+.55,abs(u))*.10
        tire = np.exp(-((abs(u-line[j,None])-.85)/.82)**2)*(.19+np.minimum(.4,abs(bend[j,None])*32))
        edge = ss(WIDTH/2-1.1, WIDTH/2, abs(u))
        road = label == 'yol'
        cols = np.c_[tire.ravel() if road else .87*np.ones(u.size), edge.ravel() if road else np.zeros(u.size),
                     np.repeat((q==0).astype(float),u.shape[1]), shade(x.reshape(-1,3))]
        mesh('%s_%s%d' % (label[:5],label[-1],start), x, grid(*u.shape), np.stack((u,v),-1), cols,
             np.repeat(np.cross(R[j],T[j]),len(widths),axis=0))

# Outcrops and the two walls framing the waterfall.
rocks = []
for side in (-1,1):
    j = np.arange(0,n,9)
    loc = P[j]+side*R[j]*RNG.uniform(13,21,(len(j),1))
    loc = loc[clear_view(loc[:,(0,2)]) & (sample_ground(loc[:,(0,2)]) > loc[:,1]+1.4)]
    for x,y,z in loc:
        i = path_tree.query([x,z])[1]
        rocks.append([x,y-1.6,z,np.arctan2(side*T[i,0],side*T[i,2])-np.pi/2,
                      RNG.uniform(.79,1.38),RNG.choice([0,1,2])])
for k in [-1,1]:
    for a,b,h,size in [(10,-5,-3,1.84),(13,-6,10,2.1),(14,-9,28,1.9),(8,2,-4,1.1),(16,4,-4,1.27)]:
        v = pool+k*a*across+b*flow+h*UP
        rocks.append([*v,np.arctan2(flow[0],flow[2]),size,1])
    for i in range(12):
        v = pool+k*RNG.uniform(6,10)*across+RNG.uniform(-4,10)*flow-UP*.6
        rocks.append([*v,RNG.uniform(-3,3),RNG.uniform(.65,1.75),3+i%2])
world.save(OUT/'samandere.glb')
def pack(data):
    return base64.b64encode(np.asarray(data, '<f4').tobytes()).decode('ascii')
walls = np.full(n, RAIL)
data = dict(n=n, uzunluk=length, en=WIDTH, adim=length/n, gunes=SUN.tolist(), waterfall=fall_i,
            P=pack(P), R=pack(R), T=pack(T), hiz=pack(velocity), ideal=pack(line),
            yaricap=pack(1/np.maximum(1/9999, abs(bend))), sag=pack(walls), sol=pack(walls),
            duvar_sag=pack(P+R*RAIL), duvar_sol=pack(P-R*RAIL),
            bordur_sag=pack(np.zeros(n)), bordur_sol=pack(np.zeros(n)),
            agac=pack(trees), kenar=pack(close), kaya=pack(rocks),
            turler=['mese','kayin','ihlamur','cali','cam_a','cam_b'])
(OUT/'samandere.json').write_text(json.dumps(data,allow_nan=False,separators=(',',':'))+'\n')
print('length, samples, range, min radius, max grade', length,n,np.ptp(P[:,1]),1/abs(bend).max(),abs(T[:,1]).max())
print('pool, trees, verges, cliffs, MB',pool,len(trees),len(close),len(rocks),len(world.b)/1e6)
