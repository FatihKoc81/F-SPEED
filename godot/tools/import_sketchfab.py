"""Hazır (Sketchfab vb.) araç modelini F-SPEED gövdesine çevirir.
Kullanım: blender-python -I tools/import_sketchfab.py -- config.json
config: src, out, remap ("none" | "yz"), drop (alt dizgiler: tekerlek, plaka, rozet), paint, glass, interior,
lights (alt dizgi: önde led, arkada tail), lens, axles {front_y, rear_y, r} (Blender eksenlerinde, ön -Y),
target_tris. Diğer malzemeler doku/renk ortalamasına göre black/chrome/trim/carbon olur (logolar düz renge döner).
Çıktı: Body + Interior düğümleri, oyunun malzeme adları; aks ve tekerlek yarıçapı oyuna (CarCatalog.wheel_specs) göre
hizalanır. Ekrana L, ws, W değerlerini yazar (cars.gd body)."""
import bpy, sys, json, math
from mathutils import Vector, Matrix
cfg = json.load(open(sys.argv[sys.argv.index("--") + 1]))
COLORS = json.load(open(cfg["colors"])) if cfg.get("colors") else {}
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=cfg["src"])

def has(name, keys):
    n = name.lower()
    return any(k.lower() in n for k in keys)

def avg_color(mat):
    col = None
    if mat.use_nodes:
        for nd in mat.node_tree.nodes:
            if nd.type == "BSDF_PRINCIPLED":
                bc = nd.inputs["Base Color"]
                col = list(bc.default_value)[:3]
                if bc.is_linked:
                    src = bc.links[0].from_node
                    if src.type == "TEX_IMAGE" and src.image is not None:
                        img = src.image.copy()
                        try:
                            img.scale(16, 16)
                            px = list(img.pixels)
                            n = len(px) // 4
                            col = [sum(px[i::4][:n]) / n for i in range(3)]
                        except Exception:
                            pass
                        bpy.data.images.remove(img)
                met = nd.inputs["Metallic"].default_value
                return col, met
    return col or [0.5, 0.5, 0.5], 0.0

R = Matrix.Identity(4)
if cfg.get("remap") == "yz":
    R = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
elif cfg.get("remap") == "zrot90":  # ön -X → ön -Y
    R = Matrix(((0, -1, 0, 0), (1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1)))
scale = cfg.get("scale", 1.0)
R = Matrix.Scale(scale, 4) @ R

_xs = []
for _o in bpy.data.objects:
    if _o.type == "MESH":
        _xs += [(R @ _o.matrix_world @ Vector(c)).x for c in _o.bound_box]
CX = (min(_xs) + max(_xs)) / 2 if _xs else 0.0
body_objs, int_objs = [], []
cache = {}
def game_mat(name):
    m = bpy.data.materials.get("G_" + name)
    if m is None:
        m = bpy.data.materials.new("G_" + name)
    return m

for o in list(bpy.data.objects):
    if o.type != "MESH":
        continue
    mw = R @ o.matrix_world
    o.parent = None
    o.data = o.data.copy()
    o.data.transform(mw)
    o.matrix_world = Matrix.Identity(4)
    me = o.data
    # sınıflandır
    drop_idx = set()
    for i, sl in enumerate(o.material_slots):
        mat = sl.material
        nm = mat.name if mat else "?"
        if has(nm, cfg.get("drop", [])):
            drop_idx.add(i)
            continue
        explicit = [v for k, v in cfg.get("map", {}).items() if k.lower() in nm.lower()]
        if explicit:
            g = explicit[0]
        elif has(nm, cfg.get("paint", [])):
            g = "paint"
        elif has(nm, cfg.get("glass", [])):
            g = "glass"
        elif has(nm, cfg.get("interior", [])):
            g = "interior"
        elif has(nm, cfg.get("lens", [])):
            g = "lens"
        elif has(nm, cfg.get("lights", [])):
            g = "LIGHT"
        else:
            key = nm
            while key not in COLORS and "." in key and key.rsplit(".", 1)[1].isdigit() and False:
                key = key.rsplit(".", 1)[0]
            if nm in COLORS:
                c, met = COLORS[nm][:3], COLORS[nm][3]
            else:
                c, met = avg_color(mat) if mat else ([0.5] * 3, 0)
            lum = 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
            if lum < 0.06:
                g = "black"
            elif met > 0.5 or lum > 0.45:
                g = "chrome"
            elif c[0] > 0.35 and c[1] < 0.15 and c[2] < 0.15:
                g = "lens"
            else:
                g = "trim"
        cache[nm] = g
        if g != "LIGHT":
            sl.material = game_mat(g)
    # ışıklar: yüzün konumuna göre ön (led) / arka (tail)
    if any(cache.get(sl.material.name if sl.material else "?") == "LIGHT" for sl in o.material_slots):
        led_i = len(o.material_slots); o.data.materials.append(game_mat("led"))
        tail_i = len(o.material_slots); o.data.materials.append(game_mat("tail"))
        for p in me.polygons:
            sl = o.material_slots[p.material_index]
            if sl.material and cache.get(sl.material.name) == "LIGHT":
                p.material_index = led_i if p.center.y < 0 else tail_i
    # rozet/yazı silme kutuları (yeniden eksenlenmiş, kaydırılmamış koordinatlar): boya ve cam dışı yüzler silinir
    for bx in cfg.get("erase", []):
        keep_mats = {i for i, sl in enumerate(o.material_slots) if sl.material and sl.material.name in ("G_paint", "G_glass")}
        for p in me.polygons:
            c = p.center
            if p.material_index not in keep_mats and bx[0] <= c.x - CX <= bx[1] and bx[2] <= c.y <= bx[3] and bx[4] <= c.z <= bx[5]:
                drop_idx.add(("face", p.index))
    if drop_idx:
        import bmesh
        bm = bmesh.new(); bm.from_mesh(me)
        bm.faces.ensure_lookup_table()
        kill = [f for f in bm.faces if f.material_index in drop_idx or ("face", f.index) in drop_idx]
        bmesh.ops.delete(bm, geom=kill, context="FACES")
        bm.to_mesh(me); bm.free()
    if len(me.polygons) == 0:
        bpy.data.objects.remove(o, do_unlink=True)
        continue
    isint = all((sl.material is None) or sl.material.name == "G_interior" for sl in o.material_slots if sl.material)
    (int_objs if isint else body_objs).append(o)
for o in list(bpy.data.objects):
    if o.type != "MESH":
        bpy.data.objects.remove(o, do_unlink=True)

def tris(objs):
    return sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs)
tot = tris(body_objs + int_objs)
ratio = min(1.0, cfg.get("target_tris", 60000) / max(tot, 1))
for o in body_objs + int_objs:
    if ratio < 0.98 and len(o.data.polygons) > 200:
        m = o.modifiers.new("d", "DECIMATE"); m.ratio = max(ratio, 0.12)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier="d")

def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name; ob.data.name = name
    # boş malzeme yuvalarını temizle
    bpy.ops.object.material_slot_remove_unused()
    return ob
body = join(body_objs, "Body")
parts = [body]
if int_objs:
    parts.append(join(int_objs, "Interior"))
for m in list(bpy.data.materials):
    if m.name.startswith("G_"):
        nm = m.name[2:]
        old = bpy.data.materials.get(nm)
        if old is not None and old != m:
            old.name = nm + "_orig"
        m.name = nm
# aks hizalama: oyunda ön aks z=+1.38L, arka -1.33L (Blender'da y=-1.38L / +1.33L), tekerlek merkezi 0.335 yükseklikte
ax = cfg["axles"]
fy, ry, r = ax["front_y"] * scale, ax["rear_y"] * scale, ax["r"] * scale
L = (ry - fy) / 2.71
xs = [(ob.matrix_world @ Vector(c)).x for ob in parts for c in ob.bound_box]
shift = Vector((-(min(xs) + max(xs)) / 2, (-1.38 * L + 1.33 * L) / 2 - (fy + ry) / 2, 0.335 - ax.get("z", ax["r"]) * scale))
for ob in parts:
    ob.data.transform(Matrix.Translation(shift))
    for p in ob.data.polygons:
        p.use_smooth = True
def empty(name, gd):
    e = bpy.data.objects.new(name, None); e.location = (gd[0], -gd[2], gd[1])
    bpy.context.scene.collection.objects.link(e)
lo = min((ob.matrix_world @ Vector(c)).y for ob in parts for c in ob.bound_box)
hi = max((ob.matrix_world @ Vector(c)).y for ob in parts for c in ob.bound_box)
for sx in cfg.get("exhaust_x", [-0.4, 0.4]):
    empty("EX_%d" % int((sx + 1) * 100), (sx, 0.3, -(hi - 0.05)))
empty("Eye", (-0.33, 0.98, -0.25))
empty("SteeringPivot", (-0.33, 0.8, 0.25))
print("BODY L %.4f ws %.3f W %.3f length %.2f" % (L, r / 0.35, ax.get("xw", 0.8) / 0.93, hi - lo))
print("TRIS", {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in parts},
      "MATS", sorted({s.material.name for o in parts for s in o.material_slots if s.material}))
print("MAP", cache)
bpy.ops.export_scene.gltf(filepath=cfg["out"], export_format="GLB", export_yup=True, export_apply=True,
                          export_materials="EXPORT", export_normals=True, export_texcoords=False, export_extras=True)
print("OUT", cfg["out"])
