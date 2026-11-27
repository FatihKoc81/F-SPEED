class_name CarVisual
extends RefCounted
## Prosedürel spor coupe: kesitlerden örülmüş (loft) pürüzsüz gövde, cam kabin, jantlar, farlar, spoiler.
## Araç ön yüzü +Z, sol taraf +X.

# z, yarı genişlik, alt, üst
const BODY := [
	[2.28, 0.70, 0.20, 0.40],
	[2.15, 0.86, 0.12, 0.50],
	[1.85, 0.95, 0.10, 0.58],
	[1.35, 0.9, 0.12, 0.64],
	[0.80, 0.98, 0.10, 0.69],
	[0.00, 0.97, 0.10, 0.70],
	[-0.80, 0.98, 0.10, 0.72],
	[-1.35, 0.92, 0.12, 0.74],
	[-1.90, 0.95, 0.12, 0.75],
	[-2.18, 0.90, 0.20, 0.72],
	[-2.26, 0.80, 0.28, 0.66],
]
# z, yarı genişlik, taban, tavan
const CABIN := [
	[0.95, 0.86, 0.64, 0.66],
	[0.55, 0.80, 0.66, 0.92],
	[0.15, 0.72, 0.68, 1.10],
	[-0.25, 0.70, 0.69, 1.14],
	[-0.70, 0.70, 0.70, 1.12],
	[-1.15, 0.74, 0.71, 0.98],
	[-1.65, 0.82, 0.72, 0.78],
	[-1.85, 0.86, 0.73, 0.74],
]

static func paint_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.3
	m.roughness = 0.28
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.04
	m.metallic_specular = 0.7
	return m

static func _ring(st: SurfaceTool, z: float, hw: float, y0: float, y1: float, seg: int, expo: float, top_only: bool) -> void:
	var cy := (y0 + y1) * 0.5
	var hh := (y1 - y0) * 0.5
	var cnt := seg + 1 if top_only else seg
	for k in cnt:
		var a := TAU * k / seg
		if top_only:
			a = PI * k / seg
		var c := cos(a)
		var s := sin(a)
		var x := hw * signf(c) * pow(absf(c), 2.0 / expo)
		var y: float
		if top_only:
			y = y0 + (y1 - y0) * signf(s) * pow(absf(s), 2.0 / expo)
		else:
			y = cy + hh * signf(s) * pow(absf(s), 2.0 / expo)
		st.set_uv(Vector2(float(k) / seg, z))
		st.add_vertex(Vector3(x, y, z))

static func _loft(sections: Array, seg: int, expo: float, top_only: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rows := sections.size()
	for r in rows:
		var sec: Array = sections[r]
		_ring(st, sec[0], sec[1], sec[2], sec[3], seg, expo, top_only)
	var w := seg + 1 if top_only else seg
	for r in rows - 1:
		for k in seg:
			var a := r * w + k
			var b := r * w + ((k + 1) % w if not top_only else k + 1)
			var c := a + w
			var d := b + w
			# Öndeki kesit büyük z: dışa bakan normal için sıralama
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(d); st.add_index(c)
	# Uç kapakları
	for cap: int in [0, rows - 1]:
		var sec: Array = sections[cap]
		var cy: float = (sec[2] + sec[3]) * 0.5 if not top_only else sec[2] + (sec[3] - sec[2]) * 0.3
		st.set_uv(Vector2(0.5, sec[0]))
		st.add_vertex(Vector3(0, cy, sec[0]))
	for cap: int in [0, rows - 1]:
		var center_i := rows * w + (0 if cap == 0 else 1)
		for k in seg:
			var a := cap * w + k
			var b := cap * w + ((k + 1) % w if not top_only else k + 1)
			if cap == 0:
				st.add_index(center_i); st.add_index(b); st.add_index(a)
			else:
				st.add_index(center_i); st.add_index(a); st.add_index(b)
	st.generate_normals()
	return st.commit()

static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m

## Gövdeyi kurar; dönen sözlükte fren lambası malzemesi, egzoz noktaları vb. vardır.
static func build(root: Node3D, color: Color, with_lights: bool) -> Dictionary:
	var paint := paint_material(color)
	var carbon := StandardMaterial3D.new()
	carbon.albedo_color = Color(0.035, 0.038, 0.045)
	carbon.roughness = 0.35
	carbon.metallic = 0.4
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.02, 0.03, 0.045)
	glass.metallic = 0.9
	glass.roughness = 0.04
	glass.clearcoat_enabled = true
	glass.clearcoat_roughness = 0.0
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.8, 0.82, 0.86)
	chrome.metallic = 1.0
	chrome.roughness = 0.12

	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _loft(BODY, 28, 3.2, false)
	body.material_override = paint
	root.add_child(body)
	var cabin := MeshInstance3D.new()
	cabin.name = "Cabin"
	cabin.mesh = _loft(CABIN, 20, 3.0, true)
	cabin.material_override = glass
	root.add_child(cabin)
	# Gövde renginde tavan paneli (A/C sütunları hissi)
	var roof_secs := []
	for sec in CABIN.slice(1, 7):
		roof_secs.append([sec[0] - 0.04, sec[1] * 0.86, sec[3] - 0.05, sec[3] + 0.012])
	var roof := MeshInstance3D.new()
	roof.mesh = _loft(roof_secs, 16, 3.0, true)
	roof.material_override = paint
	root.add_child(roof)

	# Ön tampon ayırıcı, arka difüzör, yan etekler
	_box(root, Vector3(1.6, 0.05, 0.3), Vector3(0, 0.12, 2.1), carbon)
	_box(root, Vector3(1.7, 0.16, 0.3), Vector3(0, 0.22, -2.14), carbon)
	for sx: float in [-1.0, 1.0]:
		_box(root, Vector3(0.08, 0.1, 2.3), Vector3(sx * 0.99, 0.16, -0.1), carbon)
		# Ayna
		_box(root, Vector3(0.16, 0.09, 0.2), Vector3(sx * 0.92, 0.8, 0.62), paint)
		# Yan hava girişi
		_box(root, Vector3(0.03, 0.08, 0.36), Vector3(sx * 0.985, 0.47, -0.55), carbon, Vector3.ZERO, false)
	# Spoiler
	for sx: float in [-0.55, 0.55]:
		_box(root, Vector3(0.05, 0.2, 0.1), Vector3(sx, 0.83, -2.0), carbon)
	_box(root, Vector3(1.7, 0.04, 0.28), Vector3(0, 0.94, -2.04), carbon, Vector3(deg_to_rad(-6), 0, 0))
	for sx: float in [-0.93, 0.93]:
		_box(root, Vector3(0.025, 0.12, 0.32), Vector3(sx * 0.92, 0.93, -2.04), carbon)
	# Kaput üstü hava kanalı
	_box(root, Vector3(0.5, 0.025, 0.55), Vector3(0, 0.695, 1.35), carbon, Vector3(deg_to_rad(3), 0, 0), false)

	# Farlar (ince, açılı LED şeritler) ve ön ızgara
	var head := _glow(Color(0.85, 0.93, 1.0), 6.0)
	for sx: float in [-1.0, 1.0]:
		_box(root, Vector3(0.46, 0.06, 0.08), Vector3(sx * 0.6, 0.47, 2.18), head, Vector3(0, sx * deg_to_rad(-14), 0), false)
		_box(root, Vector3(0.3, 0.025, 0.06), Vector3(sx * 0.62, 0.41, 2.2), _glow(Color(0.4, 0.8, 1.0), 4.0), Vector3(0, sx * deg_to_rad(-14), 0), false)
	_box(root, Vector3(0.9, 0.12, 0.04), Vector3(0, 0.3, 2.25), carbon, Vector3.ZERO, false)
	# Stop lambası: tam genişlik şerit
	var tail := _glow(Color(1.0, 0.04, 0.05), 2.5)
	_box(root, Vector3(1.62, 0.05, 0.04), Vector3(0, 0.6, -2.25), tail, Vector3.ZERO, false)
	for sx: float in [-1.0, 1.0]:
		_box(root, Vector3(0.34, 0.09, 0.05), Vector3(sx * 0.68, 0.6, -2.235), tail, Vector3.ZERO, false)
	# Egzoz çıkışları
	var exhausts: Array[Vector3] = []
	for sx: float in [-0.38, 0.38]:
		var ex := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.065
		cm.bottom_radius = 0.065
		cm.height = 0.18
		ex.mesh = cm
		ex.material_override = chrome
		ex.position = Vector3(sx, 0.24, -2.25)
		ex.rotation = Vector3(PI * 0.5, 0, 0)
		root.add_child(ex)
		exhausts.append(Vector3(sx, 0.24, -2.36))
	# Plaka
	var plate := Label3D.new()
	plate.text = "F-SPEED"
	plate.font_size = 64
	plate.pixel_size = 0.004
	plate.modulate = Color(0.08, 0.1, 0.14)
	plate.outline_size = 0
	plate.position = Vector3(0, 0.4, -2.27)
	plate.rotation = Vector3(0, PI, 0)
	root.add_child(plate)
	_box(root, Vector3(0.52, 0.12, 0.01), Vector3(0, 0.4, -2.262), Track.pbr(Color(0.92, 0.92, 0.88), 0.5), Vector3.ZERO, false)

	var lights := {}
	if with_lights:
		for sx: float in [-0.6, 0.6]:
			var sl := SpotLight3D.new()
			sl.light_color = Color(0.9, 0.95, 1.0)
			sl.light_energy = 7.0
			sl.spot_range = 60.0
			sl.spot_angle = 26.0
			sl.spot_attenuation = 0.8
			sl.shadow_enabled = false
			sl.position = Vector3(sx, 0.5, 2.25)
			sl.rotation = Vector3(deg_to_rad(-4), PI, 0)
			root.add_child(sl)
		var under := OmniLight3D.new()
		under.light_color = color.lightened(0.3)
		under.light_energy = 1.4
		under.omni_range = 4.0
		under.position = Vector3(0, 0.08, 0)
		under.shadow_enabled = false
		root.add_child(under)
		var rear := OmniLight3D.new()
		rear.light_color = Color(1, 0.05, 0.05)
		rear.light_energy = 0.0
		rear.omni_range = 5.0
		rear.position = Vector3(0, 0.6, -2.6)
		root.add_child(rear)
		lights["rear"] = rear
	return {"paint": paint, "tail": tail, "exhausts": exhausts, "lights": lights}

## Tekerlek görseli (lastik + jant + kaliper); VehicleWheel3D'nin çocuğu olarak döner.
static func build_wheel(wheel: Node3D, radius: float, left: bool, rim_color: Color) -> void:
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.03, 0.03, 0.035)
	rubber.roughness = 0.88
	var rim := StandardMaterial3D.new()
	rim.albedo_color = rim_color
	rim.metallic = 1.0
	rim.roughness = 0.18
	var tire := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = radius
	tm.bottom_radius = radius
	tm.height = 0.27
	tm.radial_segments = 32
	tire.mesh = tm
	tire.material_override = rubber
	tire.rotation = Vector3(0, 0, PI * 0.5)
	wheel.add_child(tire)
	var side := 1.0 if left else -1.0
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = radius * 0.68
	dm.bottom_radius = radius * 0.68
	dm.height = 0.02
	dm.radial_segments = 32
	disc.mesh = dm
	disc.material_override = rubber
	disc.rotation = Vector3(0, 0, PI * 0.5)
	disc.position = Vector3(side * 0.13, 0, 0)
	wheel.add_child(disc)
	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.06
	hm.bottom_radius = 0.07
	hm.height = 0.05
	hub.mesh = hm
	hub.material_override = rim
	hub.rotation = Vector3(0, 0, PI * 0.5)
	hub.position = Vector3(side * 0.145, 0, 0)
	wheel.add_child(hub)
	for k in 5:
		var spoke := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.03, radius * 0.62, 0.055)
		spoke.mesh = sm
		spoke.material_override = rim
		var a := TAU * k / 5.0
		spoke.position = Vector3(side * 0.142, cos(a) * radius * 0.33, sin(a) * radius * 0.33)
		spoke.rotation = Vector3(-a, 0, 0)
		wheel.add_child(spoke)
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = radius * 0.62
	rm.outer_radius = radius * 0.7
	rm.rings = 32
	ring.mesh = rm
	ring.material_override = rim
	ring.rotation = Vector3(0, 0, PI * 0.5)
	ring.position = Vector3(side * 0.138, 0, 0)
	wheel.add_child(ring)
