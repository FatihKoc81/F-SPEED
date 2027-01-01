extends RefCounted
## Nivalis. A single sampled path defines the tire surface, drivable mesh, AI and rails.
const Props := preload("res://scripts/sahil_sehri.gd")
const LAKE := Vector3(68,0,-413)
const OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const WIDTH := 8.6

static func _height(p: Vector3) -> float:
	var d := Vector2(p.x-LAKE.x,p.z-LAKE.z).length()
	var high := smoothstep(160., 630., p.x)
	return smoothstep(156.,389.,d) * (9. + 34.*high + high*6.*sin(p.z*.018))

static func build(t: Track, quality: int) -> void:
	var q := clampi(quality,0,3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8138
	var n := t.count()
	t.road_w = 2.*WIDTH
	for a in [t.ideal,t.kerb_l,t.kerb_r,t.wall_l,t.wall_r]:
		a.resize(n)
	t.wall_r.fill(WIDTH+1.05)
	t.wall_l.fill(WIDTH+1.05)
	for i in n:
		var p := t.points[i]
		if p.distance_to(LAKE) < 142.0:
			if t.ice_start < 0:
				t.ice_start = i
			t.ice_end = i+1
		p.y = _height(p)
		t.points[i] = p
	t.length = 0.0
	for i in n:
		var ahead := t.points[t.widx(i+1)]
		t.tangents[i] = (ahead-t.points[t.widx(i-1)]).normalized()
		t.length += ahead.distance_to(t.points[i])
	t._compute_speeds()
	for i in n:
		var mu := Track.ICE if t.on_ice(i) else Track.SNOW
		t.target_speed[i] = clampf(sqrt(14.2 * mu * t.radii[i]), 12.0, 45.0 if not t.on_ice(i) else 26.0)
	# Back-propagate the braking distance across the ice transition and the lap seam.
	for j in range(n*2,0,-1):
		var i := t.widx(j)
		var next := t.target_speed[t.widx(i+1)]
		var decel := 2.35 if t.on_ice(i) else 4.6
		t.target_speed[i] = minf(t.target_speed[i],sqrt(next*next+2.*decel*Track.SPACING))
	var snow := Dunya._sm("nivalis_snow",{"grain":Dunya._tx("gurultu.png"),"stone":Dunya._tx("kaya_mountainside.jpg"),"cheap":q==0,"mobile_fast":q<=1})
	t.road_mat = snow.duplicate()
	t.road_mat.set_shader_parameter("piste",true)
	_corridor(t,snow)
	_lake_and_ridges(t,q,snow,rng)
	_forest(t,q,rng)
	_markers(t,q)

static func _mesh(parent: Node3D, key: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = key
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = OFF
	parent.add_child(node)
	return node

static func _triangles() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv_a: Vector2, uv_d: Vector2) -> void:
	var pos := [a,b,c,d]
	var uv := [uv_a, Vector2(uv_a.x,uv_d.y), Vector2(uv_d.x,uv_a.y), uv_d]
	for j: int in [0,1,2,2,1,3]:
		st.set_uv(uv[j])
		st.add_vertex(pos[j])

static func _bank(i: int, offset: float, pt: Vector3) -> float:
	var u := absf(offset) - WIDTH
	if u < 0.1:
		return 0.
	var away := smoothstep(148.,176.,pt.distance_to(LAKE))
	var wall := smoothstep(0.,2.6,u) * (1.4+.42*sin(.15*i+signf(offset)))
	var hill := (1.+sin(i*.035 + signf(offset))*0.7)*minf(u*.27,11.)
	return away * (wall + hill * smoothstep(1.,15.,u))

static func _corridor(t: Track, snow: ShaderMaterial) -> void:
	var deck := _triangles()
	var banks := _triangles()
	var faces := PackedVector3Array()
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	var cross := [-64.,-32.,-17.,-12.,-10.,-WIDTH,WIDTH,10.,12.,17.,32.,64.]
	for i in t.count():
		var k := t.widx(i+1)
		var p := t.points[i]
		var next := t.points[k]
		left.append(p - t.rights[i]*t.wall_l[i])
		right.append(p + t.rights[i]*t.wall_r[i])
		var l := left[i]
		var r := right[i]
		var ln := next-t.rights[k]*t.wall_l[k]
		var rn := next+t.rights[k]*t.wall_r[k]
		faces.append_array(PackedVector3Array([l,ln,r,r,ln,rn]))
		if t.on_ice(i):
			continue
		for j in range(cross.size()-1):
			var x: float = cross[j]
			var z: float = cross[j+1]
			var a := p+t.rights[i]*x
			var b := next+t.rights[k]*x
			var c := p+t.rights[i]*z
			var d := next+t.rights[k]*z
			var road := j == 5
			if not road:
				a.y += _bank(i,x,a)
				b.y += _bank(k,x,b)
				c.y += _bank(i,z,c)
				d.y += _bank(k,z,d)
			_quad(deck if road else banks,a,b,c,d,Vector2(x,i*2.),Vector2(z,(i+1)*2.))
	for st: SurfaceTool in [deck,banks]:
		st.index()
		st.generate_normals()
	_mesh(t,"PackedSnow",deck.commit(),t.road_mat)
	_mesh(t,"Snowbanks",banks.commit(),snow)
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = shape
	ground.add_child(cs)
	t.add_child(ground)
	Dunya._duvar(t,right,"WallR")
	Dunya._duvar(t,left,"WallL")

static func _lake_and_ridges(t: Track, q: int, snow: ShaderMaterial, rng: RandomNumberGenerator) -> void:
	# The flat lake slightly overlaps the route at each shore, below the snow.
	var ice := CylinderMesh.new()
	ice.radial_segments = 112
	ice.top_radius = 174.
	ice.bottom_radius = 174.
	ice.height = .04
	ice.cap_bottom = false
	var sheet := Dunya._sm("nivalis_ice",{"grain":Dunya._tx("gurultu.png"),"mirror":q>0})
	_mesh(t,"FrozenLake",ice,sheet).position = LAKE + Vector3.DOWN*.035
	var ridge := snow.duplicate() as ShaderMaterial
	ridge.set_shader_parameter("ridge",true)
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi_range(1,90000)
	noise.frequency = .0038
	noise.fractal_octaves = 5
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var st := _triangles()
	var steps := 208 if q == 0 else 352
	var rows := 15 if q == 0 else 24
	var prev := PackedVector3Array()
	for j in rows+1:
		var strip := PackedVector3Array()
		var f := float(j)/rows
		for i in steps:
			var a := TAU * i / steps
			var r := 565. + 545.*f + 28.*sin(11.*a)
			var v := Vector3(296.+cos(a)*r,0.,-200.+sin(a)*r)
			var rough := noise.get_noise_2d(v.x,v.z)
			var snowline := 179. + 50.*sin(7.*a+0.6) + 42.*cos(13.*a+1.7)
			v.y = -26. + sin(f*PI*.88) * (snowline + 96.*rough) + 14.*rough
			strip.append(v)
		if j > 0:
			for i in steps:
				var k := (i+1)%steps
				_quad(st,prev[i],strip[i],prev[k],strip[k],Vector2.ZERO,Vector2.ONE)
		prev = strip
	st.generate_normals()
	var range_mesh := st.commit()
	_mesh(t,"Summits",range_mesh,ridge)
	if q > 0:
		var reflection := _mesh(t,"ReflectedPeaks",range_mesh,ridge)
		reflection.scale.y = -1.
		# Draw the mirrored peaks only to a viewer near the lake.
		reflection.custom_aabb = AABB(LAKE - Vector3(174.,15.,174.),Vector3(348.,30.,348.))
		reflection.visibility_range_end = 285.
	# A snowy shore and a shallow ground skirt close the gaps between slopes.
	var base := _triangles()
	for j in 5:
		for i in 128:
			var corners: Array[Vector3] = []
			for k: int in [i,i+1]:
				for ring: int in [j,j+1]:
					var a := TAU*k/128.
					var r: float = [154.,180.,228.,345.,630.,1400.][ring]
					var pt := LAKE + Vector3(cos(a),0.,sin(a))*r
					pt.y = _height(pt)-2.5
					if ring == 2 and absf(cos(a)) > 0.56:
						pt.y += 6. + 14.*noise.get_noise_2d(pt.x,pt.z)
					corners.append(pt)
			_quad(base,corners[0],corners[1],corners[2],corners[3],Vector2.ZERO,Vector2.ONE)
	base.generate_normals()
	_mesh(t,"Shore",base.commit(),snow)

static func _fir_card() -> ArrayMesh:
	# Three evenly spaced evergreen cutouts from the existing distant-tree atlas.
	var st := _triangles()
	for plane in 3:
		var a := Vector3.RIGHT.rotated(Vector3.UP,plane*PI/3.) * 4.4
		_quad(st,-a, -a+Vector3.UP*13., a, a+Vector3.UP*13., Vector2(.668,.493),Vector2(.832,.006))
	st.generate_normals()
	return st.commit()

# Reuse the original evergreen atlas and vertex attributes. Add rotated branch
# volume to the same mesh surface (not another material draw per tree).
static func _fuller_fir(original: Mesh, copies: int) -> ArrayMesh:
	var combined := ArrayMesh.new()
	for n in original.get_surface_count():
		var arr := original.surface_get_arrays(n)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var verts := PackedVector3Array()
		var nn := PackedVector3Array()
		var uu := PackedVector2Array()
		var idx := PackedInt32Array()
		for k in copies:
			var rot := Basis(Vector3.UP, k*PI/float(copies))
			var shift := Vector3(.12*k,-.18*k,-.08*k)
			var start := verts.size()
			for j in v.size():
				verts.append(rot*v[j]+shift)
				nn.append(rot*normals[j])
				uu.append(uv[j])
			for j in ii:
				idx.append(start+j)
		var new_arr := []
		new_arr.resize(Mesh.ARRAY_MAX)
		new_arr[Mesh.ARRAY_VERTEX] = verts
		new_arr[Mesh.ARRAY_NORMAL] = nn
		new_arr[Mesh.ARRAY_TEX_UV] = uu
		new_arr[Mesh.ARRAY_INDEX] = idx
		combined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,new_arr)
		combined.surface_set_material(n,original.surface_get_material(n))
	return combined

static func _forest(t: Track,q: int,rng: RandomNumberGenerator) -> void:
	var lib := (load("res://assets/dunya/agac.glb") as PackedScene).instantiate()
	var fir: Mesh = _fuller_fir(lib.find_child("cam_a",true,false).mesh,2 if q <= 1 else 3)
	var night := GameState.race_tod() == GameState.TOD_NIGHT
	var tint := Vector3(.18,.25,.45) if night else Vector3(.82,.9,1.)
	for s in fir.get_surface_count():
		var bark := fir.surface_get_material(s).resource_name == "kabuk"
		var m := Dunya._sm("nivalis_pine",{"atlas":Dunya._tx("cam.png"),"near_tree":true,"tint":tint})
		fir.surface_set_material(s,Dunya.agac_malzemeleri()["kabuk"] if bark else m)
	lib.free()
	var card := _fir_card()
	var far_mat := Dunya._sm("nivalis_pine",{"atlas":Dunya._tx("uzak.png"),"tint":tint,"cheap":q==0})
	var forests := Node3D.new()
	forests.name = "Conifers"
	t.add_child(forests)
	var cells := {}
	for i in range(0,t.count(),2):
		for side: float in [-1.,1.]:
			for row in (2 if q == 0 else 3):
				var x := side*(13.3 + 10.*row + rng.randf_range(-1.2,6.8))
				var pt := t.points[i]+t.rights[i]*x+t.tangents[i]*rng.randf_range(-2.,2.)
				if pt.distance_to(LAKE) < 176. or rng.randf() < (.39 if row == 0 else .19):
					continue
				pt.y += _bank(i,x,pt) - 1.66
				_tree(cells,pt,rng)
	for i in 420:
		var a := TAU*i/420.
		var pt := LAKE + Vector3(cos(a),0.,sin(a))*rng.randf_range(178.,224.)
		if t.kaba_uzaklik(pt) < 28.:
			continue
		pt.y = _height(pt)-2.7
		_tree(cells,pt,rng)
	# Batches cover 72 m tiles. The LOD is evaluated at the batch centre.
	var cut: float = [36.,46.,66.,80.][q]
	for key: Vector2i in cells:
		var data: Array = cells[key]
		var tag := str(forests.get_child_count())
		var pine := Props._batch(forests,"Pine"+tag,fir,null,data[0],data[1],[],0.,cut,q>0)
		var grove := Props._batch(forests,"Grove"+tag,card,far_mat,data[0],data[1],[],cut,285. if q == 0 else 365.+q*97.,false)
		# Identical bounds prevent a gap or double draw as the camera crosses the switch.
		var limits := pine.multimesh.get_aabb().merge(grove.multimesh.get_aabb())
		pine.custom_aabb = limits
		grove.custom_aabb = limits
		if q > 0 and Vector2(key).distance_to(Vector2(LAKE.x,LAKE.z)/72.) < 4.4:
			var mirrored := Props._batch(forests,"Mirror"+tag,card,far_mat,data[0],data[1],[],0.,420.,false)
			mirrored.scale.y = -1.

static func _tree(cells: Dictionary,p: Vector3,rng: RandomNumberGenerator) -> void:
	var key := Vector2i(floori(p.x/72.),floori(p.z/72.))
	if not cells.has(key):
		cells[key] = [[],[]]
	var size := rng.randf_range(.76,1.42)
	cells[key][0].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size*1.13,size,size*1.13)),p))
	cells[key][1].append(Color(rng.randf(),0.,0.,0.))

static func _markers(t: Track,q: int) -> void:
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(.98,.043,.027)
	red.emission_enabled = true
	red.emission = Color(.35,.007,.003)
	var pole := CylinderMesh.new()
	pole.top_radius = .068
	pole.bottom_radius = .1
	pole.height = 2.25
	pole.radial_segments = 6
	pole.rings = 0
	var panel := QuadMesh.new()
	panel.size = Vector2(2.25,1.52)
	var posts := []
	var signs := []
	for i in range(0,t.count(),8):
		var turn := t.tangents[i].cross(t.tangents[t.widx(i+17)]).y
		for s: float in [1.,-1.]:
			var pos := t.points[i]+t.rights[i]*s*9.06
			posts.append(Transform3D(Basis.IDENTITY,pos+Vector3.UP*1.05))
			if absf(turn) > .21 and s == signf(turn) and i%16 == 0:
				var basis := Basis.looking_at(t.tangents[i],Vector3.UP)
				basis.x *= -signf(turn)
				signs.append(Transform3D(basis,pos+Vector3.UP*1.89))
	Props._batch(t,"Poles",pole,red,posts,[],[],0.,0.,false)
	Props._batch(t,"Chevrons",panel,Dunya._sm("nivalis_arrow"),signs,[],[],0.,0.,false)
	var flag := BoxMesh.new()
	flag.size = Vector3(1.65,5.9,.10)
	var banners := []
	for i in [0, t.ice_start-10,t.ice_end+10, int(t.count()*.58),int(t.count()*.84)]:
		for s: float in [-1.,1.]:
			var pos: Vector3 = t.points[i] + t.rights[i]*s*9.15 + Vector3.UP*2.85
			var basis := Basis.looking_at(t.tangents[i],Vector3.UP)
			banners.append(Transform3D(basis,pos))
			var id := "Flag%d" % banners.size()
			Props._sign(t,id,"FK GAME",pos+basis.z*.068,basis.z,.011,150.+35.*q)
			var label := t.get_node(id) as Label3D
			label.rotate_object_local(Vector3.BACK,PI*.5)
	Props._batch(t,"Banners",flag,red,banners,[],[],0.,0.,false)

static func snowfall(camera: Camera3D, q: int) -> void:
	var flakes := CPUParticles3D.new()
	flakes.name = "Snowfall"
	flakes.amount = [230,490,840,1250,1550][0 if GameState.low_gpu else clampi(q,0,4)]
	flakes.lifetime = 3.1
	flakes.preprocess = 2.9
	flakes.local_coords = true
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents = Vector3(13.,4.5,13.)
	flakes.position = Vector3(0,5,-14.)
	flakes.direction = Vector3(.36,-1.,.5)
	flakes.spread = 24.
	flakes.gravity = Vector3(0,-.48,.2)
	flakes.initial_velocity_min = 2.8
	flakes.initial_velocity_max = 5.2
	flakes.scale_amount_min = .33
	flakes.scale_amount_max = 1.2
	var quad := QuadMesh.new()
	quad.size = Vector2(.087,.098)
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(.88,.94,1.,.97)
	mat.albedo_texture = FX.mist_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = mat
	flakes.mesh = quad
	camera.add_child(flakes)
