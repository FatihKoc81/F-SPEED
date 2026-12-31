"""Offline original GLB inspection renderer (not a gameplay screenshot). Requires Blender 4.3+.
blender -b -t 4 --python godot/tools/render_opening_models.py -- godot/assets/cars /tmp/opening-model-renders
Wheels reconstructed from actual catalog position/radius and procedural spoke type for visual QA.
"""
import bpy, math, os,sys
from mathutils import Vector
base,out=sys.argv[sys.argv.index('--')+1:];os.makedirs(out,exist_ok=True)
profiles=[('fk_rook',1.03,.99,1.28,2,1,.62),('fk_noir',1.12,.93,1,3,0,.35),('fk_rubra',.99,1.03,.98,4,1,0.0),('fk_azuron',1.01,.98,1,0,0,-.40),('fk_citadel',1.19,1.04,1.16,1,0,-.65)]
def material(name,c,metal,rough):
 m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True;p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=(*c,1);p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough;return m

def cube(loc,scale,m):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.dimensions=scale;o.data.materials.append(m);return o

def wheel(x,y,z,r,w,rim_design,tire,rim,disc,blackrim,box):
 bpy.ops.mesh.primitive_torus_add(major_segments=40,minor_segments=14,location=(x,y,z),rotation=(0,math.pi/2,0),major_radius=r*.83,minor_radius=r*.17)
 o=bpy.context.object;o.scale.z=w/(r*.34);o.data.materials.append(tire)
 for f in o.data.polygons:f.use_smooth=True
 side=1 if x>0 else -1;rr=r*(.68 if box else .83);fx=x+side*(w*.5-.02)
 bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=rr,depth=w*.74,location=(x,y,z),rotation=(0,math.pi/2,0));bpy.context.object.data.materials.append(disc)
 bpy.ops.mesh.primitive_torus_add(major_segments=40,minor_segments=7,location=(fx,y,z),rotation=(0,math.pi/2,0),major_radius=rr*.94,minor_radius=rr*.035);bpy.context.object.data.materials.append(rim)
 n=[10,18,12,15,10][rim_design];
 for k in range(n):
  a=math.tau*k/n
  o=cube((fx,y+math.sin(a)*rr*.53,z+math.cos(a)*rr*.53),(.026,.035 if box else .024,rr*.85),rim);o.rotation_euler.x=-a
 bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=rr*.20,depth=.055,location=(fx,y,z),rotation=(0,math.pi/2,0));bpy.context.object.data.materials.append(rim)
 if box:
  for k in range(26):
   a=math.tau*k/26
   for s in [-1,1]:
    ob=cube((x+s*w*.24,y+math.sin(a)*r,z+math.cos(a)*r),(.095,.055,.023),tire);ob.rotation_euler.x=-a

def area(name,xyz,target,energy,color,size):
 bpy.ops.object.light_add(type='AREA',location=xyz);o=bpy.context.object;o.name=name;o.data.energy=energy;o.data.color=color;o.data.shape='DISK';o.data.size=size;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
for id,L,W,ws,design,br,angle in profiles:
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=os.path.join(base,id+'.glb'))
 r=.35*ws
 for o in list(bpy.context.scene.objects):
  if o.name.endswith('_Mid') or o.name.endswith('_Far'): bpy.data.objects.remove(o,do_unlink=True)
  elif o.type=='MESH':o.location.z+=r-.30
 tire=material('rubber',(.014,.015,.017),0,.92);rim=material('spokes',(.13,.14,.17) if br else (.60,.62,.67),.9,.25);disc=material('disc',(.07,.08,.09),.86,.5);ground=material('floor',(.033,.040,.049),.25,.23)
 box=id in ['fk_rook','fk_citadel'];width=.33 if box else .28
 for z,xf in [(1.38*L,.93),(-1.33*L,.95)]:
  for side in [-1,1]:wheel(side*xf*W,-z,r,r,width,design,tire,rim,disc,None,box)
 cube((0,0,-.06),(50,50,.12),ground)
 scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=64;scene.cycles.use_denoising=False;scene.cycles.device='CPU';scene.render.resolution_x=720;scene.render.resolution_y=480;scene.render.resolution_percentage=100
 scene.world.color=(.17,.17,.17);scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.09,.12,.20,1);scene.world.node_tree.nodes.get('Background').inputs[1].default_value=.7
 area('softbox',(-4,-5,6),(0,0,.7),1400,(.72,.82,1),5.5);area('edge',(4,3,4),(0,0,.7),2000,(1,.64,.40),4.5);area('strip',(4,-2,5),(0,0,.6),1000,(.92,.96,1),2.8);area('front',(0,-7,1.5),(0,0,.7),500,(.8,.88,1),2.8)
 bpy.ops.object.camera_add(location=(math.sin(angle)*(10.8 if box else 9.5),-math.cos(angle)*(10.8 if box else 9.5),1.60 if box else 1.25));cam=bpy.context.object;cam.rotation_euler=(Vector((0,0,.90 if box else .65))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=58;scene.camera=cam
 scene.view_settings.view_transform='AgX';scene.render.image_settings.file_format='JPEG';scene.render.image_settings.quality=90;scene.render.filepath=os.path.join(out,id+'.jpg');bpy.ops.render.render(write_still=True)
 print('OFFLINE_MODEL_RENDER',id,scene.render.filepath,flush=True)
