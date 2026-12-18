import bpy, sys, math
from mathutils import Vector, Matrix
args=sys.argv[sys.argv.index("--")+1:]
src, out = args[0], args[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
DROP={'Material_240','Material_350','Material_353','Material_369','disk','Iron','number','Material_159','Material_160'}
REN={'Material_283':'paint','Material_325':'glass','Carbon':'carbon','Material_239':'black','Material_242':'black',
 'Material_254':'tail','Material_280':'lens','Material_241':'led',
 'Material_281':'chrome','Material_266':'chrome','Material_267':'chrome','Silver':'chrome','leather_black':'seat','Material_326':'interior'}
INT={'leather_black','Material_326'}
meshes=[o for o in bpy.data.objects if o.type=='MESH']
keep_body=[]; keep_int=[]
for o in meshes:
    mn=o.data.materials[0].name if o.data.materials else ''
    if mn in DROP:
        bpy.data.objects.remove(o, do_unlink=True); continue
    (keep_int if mn in INT else keep_body).append(o)
# bake transforms into mesh data, unparent
for o in keep_body+keep_int:
    mw=o.matrix_world.copy()
    o.parent=None
    o.data=o.data.copy()
    o.data.transform(mw)
    o.matrix_world=Matrix.Identity(4)
for o in list(bpy.data.objects):
    if o.type!='MESH': bpy.data.objects.remove(o, do_unlink=True)
# decimate heavy parts
for o in keep_body+keep_int:
    n=sum(len(p.vertices)-2 for p in o.data.polygons)
    if n>8000:
        r=max(0.25, 8000.0/n) if o.data.materials[0].name!='Material_283' else 0.7
        m=o.modifiers.new('d','DECIMATE'); m.ratio=r
        bpy.context.view_layer.objects.active=o
        bpy.ops.object.modifier_apply(modifier='d')
# map materials to game names
for o in keep_body+keep_int:
    for sl in o.material_slots:
        if sl.material and sl.material.name in REN:
            t='G_'+REN[sl.material.name]
            tm=bpy.data.materials.get(t)
            if tm is None:
                tm=sl.material.copy(); tm.name=t
            sl.material=tm
def join(objs,name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    bpy.ops.object.join()
    ob=bpy.context.view_layer.objects.active; ob.name=name; ob.data.name=name
    return ob
body=join(keep_body,'Body')
inter=join(keep_int,'Interior')
for m in list(bpy.data.materials):
    if m.name.startswith('G_'):
        nm=m.name[2:]
        old=bpy.data.materials.get(nm)
        if old is not None: old.name=nm+'_orig'
        m.name=nm
# align to game: model axles at y=-1.18 (front) / +1.445 (rear), wheel center z=0.32
L=float(args[2]); 
shift=Vector((0, (-1.38*L+1.33*L)/2 - (-1.18+1.445)/2, 0.335-0.32))
for ob in (body,inter):
    ob.data.transform(Matrix.Translation(shift))
    for p in ob.data.polygons: p.use_smooth=True
    ob.data.shade_smooth() if hasattr(ob.data,'shade_smooth') else None
def empty(name,godot):
    e=bpy.data.objects.new(name,None); e.location=(godot[0],-godot[2],godot[1]); bpy.context.scene.collection.objects.link(e)
for sx in (-0.17,-0.06,0.06,0.17):
    empty('EX_%d'%int((sx+1)*100), (sx, 0.32, -(2.3+shift.y)))
empty('Eye',(-0.33,0.98,-0.25))
empty('SteeringPivot',(-0.33,0.8,0.25))
tris={o.name: sum(len(p.vertices)-2 for p in o.data.polygons) for o in bpy.data.objects if o.type=='MESH'}
print('TRIS',tris, 'mats', sorted({s.material.name for o in (body,inter) for s in o.material_slots if s.material}))
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_apply=True,
    export_materials="EXPORT", export_normals=True, export_texcoords=False, export_extras=True)
print('OUT',out)
