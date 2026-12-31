extends RefCounted
## Static roadside hardware and the waterfall. Distances are in track metres.
## Rail vertices and the physics walls share the same centreline samples.

const UP := Vector3.UP
const OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const SPAN := 64

static func build(track: Track, detail: int, data: Dictionary) -> void:
	var quality := mini(detail, 1) if GameState.low_gpu else detail
	_rails(track, quality)
	_waterfall(track, quality, int(data.waterfall))
	if GameState.race_tod() == GameState.TOD_DAY and GameState.race_weather() == GameState.WEATHER_CLEAR:
		var sun := Vector3(data.gunes[0], data.gunes[1], data.gunes[2]).normalized()
		_shafts(track, quality, sun)

static func _batch(t: Track, mesh: Mesh, positions: Array[Transform3D], dist: float, tag: String, shadows := false) -> void:
	if positions.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = positions.size()
	var origin := positions[0].origin
	for i in positions.size():
		var instance := positions[i]
		instance.origin -= origin
		mm.set_instance_transform(i, instance)
	var node := MultiMeshInstance3D.new()
	node.name = tag
	node.multimesh = mm
	node.position = origin
	node.visibility_range_end = dist
	if not shadows:
		node.cast_shadow = OFF
	t.add_child(node)

static func _surface(t: Track, mesh: Mesh, mat: Material, tag: String, dist: float, shadows := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = tag
	node.mesh = mesh
	node.material_override = mat
	node.visibility_range_end = dist
	if not shadows:
		node.cast_shadow = OFF
	t.add_child(node)
	return node

static func _rails(t: Track, q: int) -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(.61,.65,.68)
	steel.roughness = .33
	steel.metallic = .64
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var post := BoxMesh.new()
	post.size = Vector3(.12,.88,.16)
	post.material = steel
	var sign_mesh := QuadMesh.new()
	sign_mesh.size = Vector2(1.05,1.06)
	sign_mesh.material = Dunya._sm("chevron")
	var stud := BoxMesh.new()
	stud.size = Vector3(.085,.14,.10)
	stud.material = CarVisual._glow(Color(1,.19,.025),1.5)
	# Rolled W-section reflects narrow bands of sky even in the low preset.
	var profile := PackedVector2Array([Vector2(.09,.40),Vector2(0,.47),Vector2(.08,.57),
		Vector2(0,.68),Vector2(.10,.77),Vector2(.18,.77)])
	var stride := profile.size()
	var indices := PackedInt32Array([0,1,stride,1,stride+1,stride])
	for start in range(0,t.count(),SPAN):
		var poles: Array[Transform3D] = []
		var signs: Array[Transform3D] = []
		var markers: Array[Transform3D] = []
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var end := mini(start + SPAN, t.count())
		var offset := 0
		var origin := t.points[start]
		for side: float in [-1.0, 1.0]:
			for sample in range(start,end+1):
				var i := t.widx(sample)
				var out := t.rights[i]*side
				var p := t.points[i]+out*t.wall_at(i,side)
				for k in profile.size():
					var pt := profile[k]
					var dir := profile[mini(k+1, profile.size()-1)]-profile[maxi(k-1,0)]
					st.set_normal((-out*dir.y + UP*dir.x).normalized())
					st.add_vertex(p + out*pt.x + UP*pt.y - origin)
					if k < profile.size()-1 and sample < end:
						for idx in indices:
							st.add_index(offset+idx)
					offset += 1
				if sample == end:
					continue
				var basis := Basis.looking_at(t.tangents[i], UP)
				if i%2 == 0:
					poles.append(Transform3D(basis,p+out*.17+UP*.32))
				if i%8 == 0:
					markers.append(Transform3D(basis,p+out*.085+UP*.85))
				if i%7 == 0:
					var tangent := t.tangents[t.widx(i-10)]
					var turn := (t.tangents[t.widx(i+6)]-tangent).dot(t.rights[i])
					if turn*side < -.205:
						var aim := Basis.looking_at((tangent+out*.24).normalized(), UP)
						aim.x *= -side
						signs.append(Transform3D(aim,p+out*.23+UP*1.42))
						poles.append(Transform3D(basis,p+out*.27+UP*1.03))
		var id := str(start)
		var rail := _surface(t, st.commit(),steel,"Rail"+id,310.0 if q == 0 else 460.0,q>0)
		rail.position = origin
		_batch(t,post,poles,180.0 if q == 0 else 260.0,"Posts"+id,q>=2)
		_batch(t,sign_mesh,signs,250.0,"Bend"+id)
		_batch(t,stud,markers,155.0,"Stud"+id)

static func _waterfall(t: Track, q: int, i: int) -> void:
	var across := t.tangents[i].slide(UP).normalized()
	var flow := t.rights[i]
	var pool := t.points[i] - flow*23.5 - UP*1.85
	var noise := Dunya._tx("gurultu.png")
	var fall_mat := Dunya._sm("cascade", {"noise_map":noise})
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Horizontal speed is nearly constant, height falls with time squared.
	var rows := 24
	var columns := 14
	for drop in rows+1:
		var f := float(drop)/rows
		for col in columns+1:
			var x := float(col)/columns
			var width := (x-.5)*(10.2+4.5*f*f)
			var lip := 43.0+1.3*sin(9.0*x)
			var reach := -11.8+12.5*f+.54*sin(x*32.0)+.23*cos(x*15.0)
			var pos := pool+across*width+UP*(lip*(1.0-f*f)-.35)+flow*reach
			st.set_uv(Vector2(x,f))
			st.set_normal((flow*maxf(.1,f)+UP*.145).normalized())
			st.add_vertex(pos)
			if drop < rows and col < columns:
				var k := drop*(columns+1)+col
				for j in [0,1,columns+1,1,columns+2,columns+1]:
					st.add_index(k+j)
	_surface(t,st.commit(),fall_mat,"Cascade",420)
	var water := PlaneMesh.new()
	water.size = Vector2(24,24)
	var lake := _surface(t,water,Dunya._sm("cascade_pool",{"noise_map":noise}),"Basin",220)
	lake.position = pool
	var mist := CPUParticles3D.new()
	mist.name = "Spray"
	mist.amount = [10,22,35][mini(q,2)]
	mist.lifetime = 2.6
	mist.preprocess = 1.8
	mist.position = pool+UP*.5
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(5.3,.35,1.1)
	mist.rotation.y = atan2(-across.z,across.x)
	mist.direction = Vector3(0,1,0)
	mist.gravity = Vector3(.28,.3,.27)
	mist.spread = 45
	mist.initial_velocity_min = 1.3
	mist.initial_velocity_max = 2.9
	mist.scale_amount_min = 2.6
	mist.scale_amount_max = 6
	mist.cast_shadow = OFF
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1,1,1,0),Color(.84,.95,1,.65),Color(.74,.82,.91,0)])
	ramp.offsets = PackedFloat32Array([0,.18,1])
	mist.color_ramp = ramp
	var vapor := StandardMaterial3D.new()
	vapor.albedo_texture = FX.mist_texture()
	vapor.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	vapor.vertex_color_use_as_albedo = true
	vapor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var quad := QuadMesh.new()
	quad.size = Vector2(1.42,1.24)
	quad.material = vapor
	mist.mesh = quad
	mist.visibility_range_end = 170
	t.add_child(mist)

static func _shafts(t: Track, q: int, sun: Vector3) -> void:
	# Small groups placed in clearings, depth-tested against the trees.
	var ray := QuadMesh.new()
	ray.size = Vector2(1,1)
	ray.material = Dunya._sm("sunshaft", {"noise_map":Dunya._tx("gurultu.png")})
	var width := sun.cross(UP).normalized()
	var count := 2 if q == 0 else 4
	for i in range(14,t.count(),119):
		if absf(width.dot(t.tangents[i])) > .94:
			continue
		var rays: Array[Transform3D] = []
		for j in count:
			var mid := t.points[i] + sun*(8.0+j) + width*(j*2.3-4.5)
			var frame := Basis(width*(2.3+sin(i+j)),sun*25.0,width.cross(sun))
			rays.append(Transform3D(frame,mid))
		_batch(t,ray,rays,128.0,"Sun"+str(i))
