extends RefCounted
## Fictional GT configuration of existing mountain circuit. Authored track furniture only.
const OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const SPAN := 64

static func build(t: Track, q: int) -> void:
	var quality := 0 if GameState.low_gpu else clampi(q,0,2)
	_kerbs(t, quality)
	_grandstand(t, quality)
	if quality >= 2 and DisplayServer.get_name() != "headless":
		# Static, local reflection capture: one capture per probe, never every frame.
		for i in [0, int(t.count()*0.48)]:
			var probe := ReflectionProbe.new()
			probe.name = "GTReflection"+str(i)
			probe.size = Vector3(112,46,112)
			probe.max_distance = 120.0
			probe.update_mode = ReflectionProbe.UPDATE_ONCE
			probe.intensity = 0.55
			probe.box_projection = true
			probe.origin_offset = Vector3(0,3,0)
			probe.position = t.points[i]+Vector3.UP*4.0
			t.add_child(probe)

static func _mat(color: Color, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _kerbs(t: Track, q: int) -> void:
	# Bands alternate every 2m, curve flags also drive existing rumble/tyre audio.
	t.kerb_l = t.kerb_l.duplicate()
	t.kerb_r = t.kerb_r.duplicate()
	var m := _mat(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	for start in range(0,t.count(),SPAN):
		var origin := t.points[start]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var verts := 0
		for j in range(start, mini(start+SPAN,t.count())):
			var a := t.widx(j)
			var b := t.widx(j+1)
			var turn := t.tangents[t.widx(a-9)].cross(t.tangents[t.widx(a+9)]).y
			for side: float in [-1.0,1.0]:
				var curve := absf(turn) > 0.14
				if not curve and (j > 14 and j < t.count()-12):
					continue
				if side < 0:
					t.kerb_l[a] = 1.0
				else:
					t.kerb_r[a] = 1.0
				var inside := t.road_w*0.5+0.035
				var outside := inside+0.68
				var p0 := t.points[a]+t.rights[a]*side*inside+Vector3.UP*0.025-origin
				var p1 := t.points[a]+t.rights[a]*side*outside+Vector3.UP*0.018-origin
				var p2 := t.points[b]+t.rights[b]*side*inside+Vector3.UP*0.025-origin
				var p3 := t.points[b]+t.rights[b]*side*outside+Vector3.UP*0.018-origin
				var c := Color(0.62,0.065,0.05) if j%2 == 0 else Color(0.93,0.91,0.85)
				for pt in [p0,p1,p2,p1,p3,p2]:
					st.set_color(c)
					st.set_normal(Vector3.UP)
					st.add_vertex(pt)
					verts += 1
		if verts == 0:
			continue
		var mesh := st.commit()
		if mesh and mesh.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.name = "GTKerb"+str(start)
			mi.mesh = mesh
			mi.material_override = m
			mi.cast_shadow = OFF
			mi.position = origin
			mi.visibility_range_end = 190.0 if q == 0 else 350.0
			t.add_child(mi)

static func _batch(root: Node3D, mesh: Mesh, positions: Array[Transform3D], material: Material) -> void:
	if positions.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = positions.size()
	for i in positions.size():
		mm.set_instance_transform(i,positions[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material
	mi.cast_shadow = OFF
	mi.visibility_range_end = 260
	root.add_child(mi)

static func _grandstand(t: Track, q: int) -> void:
	var stand := Node3D.new()
	stand.name = "GTGrandstand"
	t.add_child(stand)
	stand.position = t.points[0] + t.rights[0]*13.0 + Vector3.UP*1.0
	stand.basis = Basis.looking_at(t.tangents[0].slide(Vector3.UP),Vector3.UP)
	var steps := BoxMesh.new()
	steps.size = Vector3(1.0,0.46,22.0)
	var parts: Array[Transform3D] = []
	for r in 5:
		parts.append(Transform3D(Basis.IDENTITY,Vector3(1.0+r*0.90,0.18+r*0.46,0)))
	_batch(stand,steps,parts,_mat(Color(0.29,0.32,0.35)))
	var roof := BoxMesh.new()
	roof.size = Vector3(5.6,0.15,23.0)
	_batch(stand,roof,[Transform3D(Basis.IDENTITY,Vector3(3,3.9,0))],_mat(Color(0.14,0.17,0.20),0.45,0.5))
	var column := BoxMesh.new()
	column.size = Vector3(0.16,3.8,0.16)
	var supports: Array[Transform3D] = []
	for z in [-10.0,0.0,10.0]:
		supports.append(Transform3D(Basis.IDENTITY,Vector3(0.32,1.9,z)))
		supports.append(Transform3D(Basis.IDENTITY,Vector3(5.62,1.9,z)))
	_batch(stand,column,supports,_mat(Color(0.50,0.54,0.59),0.48,0.5))
	var person := CapsuleMesh.new()
	person.radius = 0.16
	person.height = 0.58
	person.radial_segments = 6
	person.rings = 3
	var colours := [Color("#44576b"),Color("#bb543a"),Color("#e2d3ab"),Color("#687e5c"),Color("#2c303e")]
	for k in colours.size():
		var crowd: Array[Transform3D] = []
		for row in (3 if q == 0 else 5):
			for seat in range(k,28,colours.size()):
				var x := 1.0+row*0.9
				var y := 0.72+row*0.46
				crowd.append(Transform3D(Basis.IDENTITY,Vector3(x,y,-9.4+seat*0.68)))
		_batch(stand,person,crowd,_mat(colours[k]))
	var board := Label3D.new()
	board.text = "FK GAME  ·  SIS KORUSU GT"
	board.font_size = 72
	board.pixel_size = 0.009
	board.outline_size = 10
	board.position = Vector3(0.30,3.05,0)
	board.rotation.y = -PI*0.5
	board.modulate = Color(0.95,0.95,0.92)
	board.visibility_range_end = 140
	stand.add_child(board)
