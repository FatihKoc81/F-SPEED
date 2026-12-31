"""Original FK GAME car geometry authored from the five silhouettes in home_bg.jpg.
Run: blender -b -t 5 --python godot/tools/make_opening_cars.py -- <output directory> [render-directory]
All geometry, procedural colors and accents here are original. No third-party meshes/brands.
Godot +Z nose, +Y up -> Blender -Y nose, +Z up. Wheels are separate in the game.
"""
import bpy, math, os, sys
from mathutils import Vector
from collections import defaultdict
from math import sin,cos,pi,sqrt
OUT=sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else '/tmp/opening-models'
RENDER=sys.argv[sys.argv.index('--')+2] if '--' in sys.argv and len(sys.argv)>sys.argv.index('--')+2 else ''
os.makedirs(OUT,exist_ok=True)
# meters; wheel centres (front/rear) align with CarCatalog wheel_specs.
# Body sections run from prow to tail: z, half width, sill, hood/shoulder height.
# Cabin sections: z, base width, roof width, base height, roof height.
CARS=[
 dict(id='fk_rook',name='FK ROOK X4',color=(.023,.021,.019),L=1.03,W=.99,ws=1.28,box=True,
  body=[(2.43,.85,.15,.91),(2.38,.99,.10,.99),(2.20,1.02,.10,1.05),(1.65,1.05,.12,1.08),(1.42,1.05,.12,1.09),(.95,.99,.12,1.08),(.25,.97,.12,1.08),(-.65,.99,.12,1.08),(-1.35,1.05,.12,1.08),(-2.12,1.00,.13,1.07),(-2.38,.91,.18,1.03)],
  cab=[(.91,.83,.77,1.05,1.10),(.58,.83,.76,1.05,1.84),(.30,.83,.76,1.05,1.87),(-1.45,.83,.76,1.06,1.86),(-1.92,.81,.75,1.06,1.83),(-2.07,.80,.71,1.06,1.60)]),
 dict(id='fk_noir',name='FK NOIR RS',color=(.016,.025,.04),L=1.12,W=.93,ws=1.00,box=False,
  body=[(2.55,.72,.15,.64),(2.49,.90,.11,.69),(2.34,.98,.09,.75),(1.95,1.00,.11,.78),(1.55,1.02,.13,.83),(1.18,1.00,.12,.82),(.55,.94,.10,.80),(-.40,.93,.10,.79),(-1.45,1.02,.10,.83),(-2.22,.96,.12,.82),(-2.51,.77,.17,.77)],
  cab=[(.78,.77,.64,.78,.80),(.48,.78,.62,.79,1.06),(.12,.78,.65,.80,1.28),(-.54,.79,.65,.80,1.33),(-1.08,.77,.60,.82,1.26),(-1.64,.75,.53,.82,.99),(-1.92,.74,.50,.81,.83)]),
 dict(id='fk_rubra',name='FK RUBRA VX',color=(.62,.009,.025),L=.99,W=1.03,ws=.98,box=False,
  body=[(2.44,.78,.12,.45),(2.37,.91,.09,.49),(2.24,.98,.09,.55),(2.08,1.04,.10,.65),(1.72,1.08,.13,.73),(1.38,1.07,.12,.74),(.95,1.02,.12,.69),(.35,.97,.10,.67),(-.35,.96,.10,.67),(-1.28,1.09,.10,.79),(-1.83,1.08,.13,.81),(-2.15,1.01,.17,.77),(-2.33,.83,.20,.68)],
  cab=[(.87,.76,.61,.67,.69),(.49,.76,.59,.68,.96),(.16,.78,.63,.70,1.13),(-.35,.77,.65,.72,1.18),(-.75,.77,.63,.74,1.13),(-1.19,.78,.55,.77,.93),(-1.61,.80,.50,.79,.80)]),
 dict(id='fk_azuron',name='FK AZURON GT',color=(.015,.065,.19),L=1.01,W=.98,ws=1.00,box=False,
  body=[(2.43,.69,.13,.55),(2.36,.90,.10,.64),(2.20,.99,.10,.70),(1.80,1.03,.12,.77),(1.39,1.04,.12,.80),(.94,.99,.11,.79),(.46,.94,.10,.78),(-.45,.95,.11,.80),(-1.40,1.05,.11,.83),(-1.98,1.00,.14,.82),(-2.33,.78,.19,.75)],
  cab=[(.72,.75,.62,.77,.79),(.40,.76,.61,.78,1.03),(.03,.78,.65,.79,1.27),(-.55,.79,.65,.81,1.30),(-.92,.78,.59,.82,1.20),(-1.44,.78,.52,.82,.90),(-1.72,.76,.51,.82,.84)]),
 dict(id='fk_citadel',name='FK CITADEL LX',color=(.018,.020,.024),L=1.19,W=1.04,ws=1.16,box=True,
  body=[(2.71,.89,.23,.99),(2.65,1.04,.15,1.05),(2.49,1.09,.13,1.11),(2.10,1.10,.13,1.16),(1.65,1.10,.13,1.17),(1.0,1.05,.12,1.15),(.20,1.04,.12,1.13),(-.7,1.06,.13,1.13),(-1.62,1.11,.12,1.11),(-2.28,1.08,.14,1.09),(-2.60,.96,.22,1.05)],
  cab=[(1.03,.89,.72,1.13,1.16),(.62,.90,.74,1.14,1.56),(.15,.91,.79,1.14,1.73),(-1.36,.90,.78,1.13,1.72),(-2.08,.88,.74,1.10,1.66),(-2.40,.84,.69,1.09,1.53)])]

# Material names deliberately match CarVisual runtime remapping.
MATS={}
def mat(name,c,metal=0,rough=.4,coat=0,emission=0):
 m=bpy.data.materials.new(name); m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF')
 for k,v in [('Base Color',(*c,1)),('Metallic',metal),('Roughness',rough),('Coat Weight',coat),('Coat Roughness',.04),('Emission Color',(*c,1)),('Emission Strength',emission),('Specular IOR Level',.08 if name in ('mesh','tyre','trim') else .35)]:
  if k in p.inputs: p.inputs[k].default_value=v
 m.diffuse_color=(*c,1);MATS[name]=m
 return m

def mats(c):
 MATS.clear();c=tuple(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in c);mat('paint',c,.65,.19,1);mat('black',(.014,.013,.017),.2,.22,.65);mat('carbon',(.025,.028,.032),.35,.30,.6);mat('mesh',(.008,.008,.01),0,.65);mat('housing',(.028,.035,.047),.72,.17,.5);mat('chrome',(.64,.69,.75),1,.19);mat('satin',(.27,.29,.32),.8,.28);mat('glass',(.013,.022,.035),.12,.07,.85);mat('glassd',(.008,.015,.022),.2,.10,.5);mat('led',(.72,.90,1),.05,.2,0,4);mat('drl',(.56,.81,1),0,.2,0,6);mat('tail',(.8,.012,.021),.1,.18,0,2.5);mat('amber',(.95,.30,.008),0,.22,0,2);mat('seat',(.035,.029,.026),0,.6);mat('interior',(.026,.026,.03),0,.65);mat('trim',(.011,.012,.014),.1,.53);mat('tyre',(.018,.019,.022),0,.93);mat('plate',(.24,.26,.30),.5,.32)

# batch mesh by material; separate main body for engine AABB lookup.
class Batch:
 def __init__(self):self.data=defaultdict(lambda:[[],[]])
 def mesh(self,key,vs,fs):
  v,f=self.data[key];off=len(v);v.extend(vs);f.extend(tuple(off+i for i in face) for face in fs)
 def poly(self,k,coords):self.mesh(k,coords,[tuple(range(len(coords)))])
 def box(self,k,center,size):
  x,y,z=center;a,b,c=[q/2 for q in size];vs=[(x+i*a,y+j*b,z+l*c) for i,j,l in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]];self.mesh(k,vs,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])
 def rod(self,k,a,b,r,segments=8):
  aa=Vector(a);bb=Vector(b);d=(bb-aa).normalized();u=d.cross(Vector((0,1,0)));u=u.normalized() if u.length>.01 else d.cross(Vector((1,0,0))).normalized();v=d.cross(u)
  vs=[tuple(p+r*(u*cos(2*pi*i/segments)+v*sin(2*pi*i/segments))) for p in [aa,bb] for i in range(segments)]
  fs=[(i,(i+1)%segments,(i+1)%segments+segments,i+segments) for i in range(segments)]+[tuple(reversed(range(segments))),tuple(range(segments,segments*2))];self.mesh(k,vs,fs)
 def path(self,k,coords,r,segments=7):
  for a,b in zip(coords,coords[1:]):self.rod(k,a,b,r,segments)
 def make(self,tier):
  objs=[]
  for (key,(verts,faces)) in self.data.items():
   if not verts:continue
   material=key.split(':')[0];label=key.split(':')[-1] if ':' in key else key.capitalize()
   mesh=bpy.data.meshes.new(label+'_'+tier);mesh.from_pydata([(x,-z,y) for x,y,z in verts],[],faces);mesh.update()
   ob=bpy.data.objects.new(label+'_'+tier,mesh);bpy.context.collection.objects.link(ob);mesh.materials.append(MATS[material]);objs.append(ob)
   # Mesh orientation is normalized; smooth main sculpted surfaces, keep graphic details crisp.
   bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
   bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
   if label in ('Body','Cabin','Glass'):
    for p in mesh.polygons:p.use_smooth=True
   # UVs analytically planar, no empty UVs for paint shader and arbitrary glTF import tooling.
   uv=mesh.uv_layers.new(name='UVMap')
   for poly in mesh.polygons:
    for li in poly.loop_indices:
     v=mesh.vertices[mesh.loops[li].vertex_index].co;uv.data[li].uv=((v.x+1.3)/2.6,(-v.y+3)/6)
  return objs

def interp(s,z):
 for a,b in zip(s,s[1:]):
  if a[0]>=z>=b[0]:
   t=(a[0]-z)/(a[0]-b[0]);return tuple(a[i]*(1-t)+b[i]*t for i in range(1,len(a)))
 return s[0][1:] if z>s[0][0] else s[-1][1:]

def body(batch,c,detail):
 s=c['body'];r=.35*c['ws'];ax=[1.38*c['L'],-1.33*c['L']]
 # Cross-section skirt/shoulder/hood crown. Sharp SUV upper shoulders, rounded sports body.
 p=[(0,0),(.65,0),(.89,.08),(.97,.19),(1,.47),(.98,.69),(.95,.88),(.83,.975),(.58,1),(.26,1.015),(0,1.022)] if c['box'] else [(0,0),(.70,0),(.91,.06),(.985,.17),(1,.42),(1,.65),(.96,.83),(.82,.97),(.56,1.01),(.26,.99),(0,.98)]
 profile=p+ [(-x,y) for x,y in reversed(p[1:-1])]
 if detail==0: profile=profile[::2]
 zz=set(a[0] for a in s)
 for a,b in zip(s,s[1:]):
  n=max(1,math.ceil((a[0]-b[0])/(.08 if detail==2 else .15 if detail==1 else .30)))
  zz.update(a[0]+(b[0]-a[0])*k/n for k in range(n))
 # finely sample actual wheel arch; leave dark open wheel cavity instead of tire clipping.
 for a in ax:
  for k in range(17 if detail==2 else 11 if detail==1 else 7):
   n=17 if detail==2 else 11 if detail==1 else 7
   zz.add(a+(r+.035)*cos(pi*k/(n-1)))
 zz=sorted((z for z in zz if s[-1][0]<=z<=s[0][0]),reverse=True)
 verts=[]
 for z in zz:
  hw,lo,hi=interp(s,z);arch=lo
  for a in ax:
   d=abs(z-a);rr=r+.036
   if d<rr:arch=max(arch,.30+sqrt(max(0,rr*rr-d*d)))
  arch=min(arch,hi-.035)
  for xf,h in profile:
   # Lift only outer side wall at wheel well. Lower central floor remains closed.
   lift=max(0,arch-lo)*max(0,min((abs(xf)-.55)/.28,1))*max(0,1-h)**.8
   y=lo+(hi-lo)*h+lift
   # Rubra faceted hood creases, slightly recessed central air channel.
   if c['id']=='fk_rubra' and z>.94 and h>.87:
    y-=.055*(1-min(1,abs(xf)*1.8))*max(0,min(1,(z-.94)/.6))
   verts.append((xf*hw,y,z))
 n=len(profile);faces=[]
 for j in range(len(zz)-1):
  for k in range(n):faces.append((j*n+k,j*n+(k+1)%n,(j+1)*n+(k+1)%n,(j+1)*n+k))
 faces += [tuple(reversed(range(n))),tuple((len(zz)-1)*n+i for i in range(n))]
 batch.mesh('paint:Body',verts,faces)
 # wheel arch trim follows the real opening and does not add overlapping body wheel geometry.
 if detail>0:
  for az in ax:
   for side in (-1,1):
    coords=[]
    for k in range(19 if detail==2 else 11):
     t=pi*k/(18 if detail==2 else 10);z=az+(r+.04)*cos(t);hw,lo,hi=interp(s,z)
     coords.append((side*hw*.993,min(hi-.035,.30+(r+.04)*sin(t)),z))
    batch.path('carbon' if c['box'] else 'black',coords,.027 if c['box'] else .012,6)

# Cabin is a multi-panel greenhouse with opaque roof, dark windows, trim lines, seats below glass.
def cabin(b,c,d):
 s=c['cab'];cross=[-1,-.86,-.55,0,.55,.86,1] if d==2 else [-1,-.73,0,.73,1] if d==1 else [-1,-.66,.66,1]
 rings=[]
 for z,w,roof,lo,hi in s:
  ring=[(-w,lo,z)]
  for n in cross:
   crown=(.036 if c['box'] else .055)*(1-abs(n)**2)
   ring.append((n*roof,hi+crown,z-(.018 if c['box'] else .052)*(1-n*n)))
  ring.append((w,lo,z));rings.append(ring)
 n=len(rings[0])
 for j in range(len(s)-1):
  v=rings[j];w=rings[j+1]
  for k in range(n-1):
   windshield = j <= (0 if c['id']=='fk_rook' else 1)
   rear_glass = j>=len(s)-2-(0 if c['box'] else 1)
   m='glass:Glass' if k in (0,n-2) or windshield or rear_glass else 'paint:Cabin'
   b.poly(m,[v[k],v[k+1],w[k+1],w[k]])
 for ring in [rings[0], rings[-1]]:b.poly('glass:Glass',ring)
 if d>0:
  for sig in [-1,1]:
   for k in range(len(s)):
    if k in [0,1,len(s)-2,len(s)-1] or (c['id']!='fk_rubra' and k==3):
     z,w,roof,lo,hi=s[k];b.rod('paint', (sig*w,lo,z),(sig*roof,hi-.015,z),.028 if c['box'] else .024,8)
   b.path('chrome' if c['box'] else 'black',[(sig*w,lo-.005,z) for z,w,roof,lo,hi in s],.012,6)
   b.path('black',[(sig*roof,hi-.032,z) for z,w,roof,lo,hi in s],.013,6)
  # seats hidden under glass, reachable in cockpit view; original interior, no character face/brand.
  for x in [-.33,.33]:
   b.box('seat',(x,s[2][3]+.045,-.32),(.36,.13,.50));b.rod('seat',(x,s[2][3]+.10,-.49),(x,s[2][4]-.11,-.64),.155,8)
  b.box('interior',(0,s[0][3]-.034,s[0][0]-.30),(1.18,.07,.25))
  for sig in [-1,1]:
   z=s[1][0]+.02;w=s[1][1];lo=s[1][3];b.rod('black',(sig*w,lo+.06,z),(sig*(w+.15),lo+.1,z),.035,8);b.box('paint',(sig*(w+.16),lo+.13,z),(.21,.095,.20));b.box('glassd',(sig*(w+.16),lo+.13,z-.105),(.17,.065,.014))

# Raised fascia along its measured front silhouette. All original headlight and grille shapes.
def fascia(b,c,d):
 id=c['id'];z=c['body'][0][0]+.008;hw=c['body'][0][1]
 # Project onto the actual constructed body surface in model units. This avoids
 # lamp lenses and fascia strips clipping through sloped fenders between sections.
 verts,faces=b.data['paint:Body'];tri=[]
 for f in faces:
  for k in range(1,len(f)-1):
   p,q,r=[verts[i] for i in (f[0],f[k],f[k+1])]
   if max(p[2],q[2],r[2]) < c['body'][0][0]-.90:continue
   den=(q[1]-r[1])*(p[0]-r[0])+(r[0]-q[0])*(p[1]-r[1])
   if abs(den)>1e-8:tri.append((p,q,r,den))
 def surface_z(x,y):
  best=None
  for p,q,r,den in tri:
   aa=((q[1]-r[1])*(x-r[0])+(r[0]-q[0])*(y-r[1]))/den
   bb=((r[1]-p[1])*(x-r[0])+(p[0]-r[0])*(y-r[1]))/den
   cc=1-aa-bb
   if min(aa,bb,cc)>=-1e-5:
    zz=aa*p[2]+bb*q[2]+cc*r[2]
    best=zz if best is None else max(best,zz)
  if best is not None:return best+.009
  # Outside the actual face: use nearby surface instead of leaving loose geometry.
  return min(max(v[2] for v in verts if abs(v[0]-x)<.10) if any(abs(v[0]-x)<.10 for v in verts) else z-.4,z-.05)
 def poly(k,a,depth=0):
  # Tessellate projected panel, not a flat decal crossing a curved body.
  ctr=(sum(p[0] for p in a)/len(a),sum(p[1] for p in a)/len(a))
  def proj(t):return (t[0],t[1],surface_z(*t)+depth)
  def sub(p,q,r,lev):
   if lev==0:b.poly(k,[proj(p),proj(q),proj(r)]);return
   m=lambda x,y:((x[0]+y[0])/2,(x[1]+y[1])/2)
   pq,qr,rp=m(p,q),m(q,r),m(r,p)
   for x,y,z in [(p,pq,rp),(pq,q,qr),(rp,qr,r),(pq,qr,rp)]:sub(x,y,z,lev-1)
  for p,q in zip(a,a[1:]+a[:1]):sub(ctr,p,q,1 if d>0 else 0)
 def line(k,a,r=.015,dep=.035):
  pts=[]
  for p,q in zip(a,a[1:]):
   for i in range(5 if d>0 else 2):
    t=i/(5 if d>0 else 2);x=(1-t)*p[0]+t*q[0];y=(1-t)*p[1]+t*q[1];pts.append((x,y,surface_z(x,y)+dep))
  x,y=a[-1];pts.append((x,y,surface_z(x,y)+dep));b.path(k,pts,r,8 if d>0 else 5)
 def mirror(a,sig):return[(sig*x,y) for x,y in a]
 if id=='fk_rook':
  # squared offroad face; 4 broad segmented slots instead of recognizable narrow grille design.
  poly('black',[(-.54,.45),(.54,.45),(.54,.88),(-.54,.88)],.042)
  line('satin',[(-.53,.46),(.53,.46),(.53,.87),(-.53,.87),(-.53,.46)],.023)
  for k in range(4):
   x=-.39+k*.26;poly('housing',[(x-.075,.49),(x+.075,.49),(x+.075,.84),(x-.075,.84)],.052)
  for s in [-1,1]:
   poly('housing',mirror([(.55,.45),(.89,.45),(.89,.87),(.55,.87)],s),.02)
   line('drl',mirror([(.59,.50),(.84,.50),(.87,.60),(.87,.80),(.82,.83),(.59,.83)],s),.027)
   poly('led',mirror([(.63,.61),(.80,.61),(.80,.73),(.63,.73)],s),.06)
  b.box('black',(0,.28,z+.065),(1.78,.20,.22));b.box('satin',(0,.115,z+.065),(.72,.13,.19))
  for s in [-1,1]:b.box('led',(s*.65,.29,z+.19),(.14,.05,.025));b.box('amber',(s*.88,.90,z-.13),(.13,.025,.06))
  top=c['cab'][2][4];b.box('black',(0,top+.045,.42),(1.54,.11,.20))
  for x in [-.60,-.36,-.12,.12,.36,.60]:b.box('led',(x,top+.055,.535),(.185,.055,.032))
 else:
  if id=='fk_rubra':
   # sharply channelled center; large geometric corner scoops and low black splitter.
   poly('mesh',[(-.44,.17),(.44,.17),(.53,.37),(-.53,.37)],.055)
   for s in [-1,1]:
    poly('carbon',mirror([(.40,.12),(.93,.13),(1.01,.43),(.64,.42)],s),.042)
    line('satin',mirror([(.43,.14),(.88,.15),(.97,.39),(.67,.41)],s),.009)
    poly('housing',mirror([(.46,.48),(.94,.56),(.98,.665),(.81,.645),(.52,.565)],s),.022)
    line('drl',mirror([(.49,.515),(.62,.54),(.73,.55),(.86,.57),(.945,.625)],s),.014,.043)
    if d>0:
     for p in [.66,.79,.91]:poly('led',mirror([(p,.545+(p-.66)*.25),(p+.04,.55+(p-.66)*.25),(p+.055,.58+(p-.66)*.25),(p+.01,.585+(p-.66)*.25)],s),.065)
   b.mesh('carbon',[(-.96,.10,z-.23),(-.84,.10,z+.035),(.84,.10,z+.035),(.96,.10,z-.23),(-.96,.055,z-.23),(-.84,.055,z+.035),(.84,.055,z+.035),(.96,.055,z-.23)],[(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(0,3,7,4)])
   if d>0:
    for s in [-1,1]:
     poly('mesh',mirror([(.47,.17),(.89,.18),(.95,.37),(.65,.38)],s),.075)
     for yy in [.225,.275,.325]:line('housing',mirror([(.57,yy),(.86,yy+.016)],s),.006,.08)
    for yy in [.225,.275,.325]:line('black',[(-.43,yy),(.43,yy)],.011,.075)
  elif id=='fk_citadel':
   poly('mesh',[(-.66,.40),(.66,.40),(.72,.99),(-.72,.99)],.018)
   line('chrome',[(-.67,.39),(.67,.39),(.72,.98),(-.72,.98),(-.67,.39)],.028,.043)
   for i in range(6 if d==2 else 4):
    y=.47+i*.09;line('satin',[(-.64,y),(.64,y)],.011,.056)
   for s in [-1,1]:
    poly('housing',mirror([(.75,.40),(1.00,.40),(1.02,.99),(.75,.99)],s),.02)
    line('drl',mirror([(.82,.91),(.98,.91),(.98,.42),(.93,.42)],s),.021,.05)
    for i in range(2):poly('led',mirror([(.79,.75-i*.13),(.90,.75-i*.13),(.90,.80-i*.13),(.79,.80-i*.13)],s),.063)
   b.box('black',(0,.28,z+.018),(1.8,.14,.16));b.box('satin',(0,.205,z+.07),(1.2,.055,.12))
  else:
   grille=[(-.54,.25),(.54,.25),(.60,.47),(.52,.57),(-.52,.57),(-.60,.47)] if id=='fk_noir' else [(-.52,.22),(.52,.22),(.60,.34),(.54,.48),(-.54,.48),(-.60,.34)]
   poly('mesh',grille,.026);line('satin',grille+[grille[0]],.012,.045)
   for i in range(4 if d>0 else 1):line('black',[(-.49,.29+i*.052),(.49,.29+i*.052)],.009,.057)
   for s in [-1,1]:
    y=.62 if id=='fk_noir' else .56
    poly('housing',mirror([(.48,y-.04),(.93,y),(.98,y+.13),(.74,y+.09)],s),.025)
    line('drl',mirror([(.53,y),(.74,y+.015),(.90,y+.062),(.95,y+.095)],s),.017,.05)
    poly('carbon',mirror([(.70,.16),(.95,.17),(.98,.37),(.77,.35)],s),.043)
    if d>0:line('chrome',mirror([(.95,.17),(.98,.37)],s),.012,.055)
   b.mesh('carbon',[(-.91,.11,z-.29),(-.61,.11,z+.04),(.61,.11,z+.04),(.91,.11,z-.29),(-.91,.07,z-.29),(-.61,.07,z+.04),(.61,.07,z+.04),(.91,.07,z-.29)],[(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(0,3,7,4)])
 # hood cut lines and intakes hug actual body surface instead of stickers floating above it.
 if d>0:
  for side in [-1,1]:
   pts=[]
   for k in range(9):
    zz=1.03+(c['body'][0][0]-1.12)*k/8;w,lo,hi=interp(c['body'],zz);x=side*w*(.58 if id=='fk_rubra' else .68)
    pts.append((x,hi*.99,zz))
   b.path('black',pts,.007,6)
   if id=='fk_rubra':
    for k in range(3):
     zz=1.15+k*.11;w,lo,hi=interp(c['body'],zz);b.box('carbon',(side*.51,hi+.006,zz),(.22,.014,.055))
 # rear fascia and fictional rear light motifs not borrowed from photo.
 rear=c['body'][-1][0]-.016;w,lo,hi=interp(c['body'],rear)
 b.box('black',(0,lo+.13,rear),(w*1.8,.25,.13))
 for s in [-1,1]:
  b.box('housing',(s*w*.67,hi-.15,rear-.022),(w*.54,.15,.045))
  b.path('tail',[(s*w*.42,hi-.15,rear-.052),(s*w*.78,hi-.15,rear-.052),(s*w*.84,hi-.09,rear-.052)],.022 if d else .017,6)
  if d>0:
   b.rod('chrome',(s*w*.57,lo+.11,rear+.035),(s*w*.57,lo+.11,rear-.12),.055,12)
   b.rod('black',(s*w*.57,lo+.11,rear-.12),(s*w*.57,lo+.11,rear-.126),.043,12)
 # side skirts, sculpted side intake and tailored panel lines; no emblems.
 for s in [-1,1]:
  if d>0:
   b.rod('black',(s*c['W']*.91,.14,-.88),(s*c['W']*.91,.14,.92),.025,6)
   if id in ['fk_rubra','fk_azuron']:
    b.poly('carbon',[(s*.989,.35,-.65),(s*1.02,.60,-.40),(s*1.03,.68,-1.07),(s*1.075,.4,-1.14)])
   for zz in ([.28,-.75] if id in ['fk_rook','fk_noir','fk_citadel'] else [-.34]):
    hw,lo2,hi2=interp(c['body'],zz);b.rod('black',(s*hw*.993,lo2+.12,zz),(s*hw*.993,hi2-.08,zz),.006,5);b.rod('satin',(s*hw*.98,hi2-.065,zz-.13),(s*hw*.98,hi2-.065,zz-.31),.013,6)

def bake(c):
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 for mesh in list(bpy.data.meshes):
  if mesh.users==0:bpy.data.meshes.remove(mesh)
 for m in list(bpy.data.materials):
  if m.users==0:bpy.data.materials.remove(m)
 mats(c['color'])
 for d,tier in [(2,'Near'),(1,'Mid'),(0,'Far')]:
  b=Batch();body(b,c,d);cabin(b,c,d);fascia(b,c,d);b.make(tier)
 # all tier nodes in one GLB, runtime controls exact visibility distances and tier quality.
 bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,c['id']+'.glb'),export_format='GLB',export_yup=True,export_apply=True)
 print('MODEL',c['id'],'mesh triangles',sum(len(o.data.polygons) for o in bpy.data.objects if o.type=='MESH'),flush=True)

for c in CARS:bake(c)
