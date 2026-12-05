class_name TrackThemes
extends RefCounted
## 3.0 pist temaları (kodla üretilir, çoğu MultiMesh → mobilde az çizim çağrısı):
## KIYI: deniz, sahil duvarı ve korkuluk, palmiyeler, körfezin öte yanında ışıklı şehir, LED ışıklı asma köprü.
## LİMAN: rıhtım, konteyner sahası, rıhtım düzlüğünün üstünden geçen köprü vinçleri, yanaşmış konteyner gemisi,
## projektör direkleri. Hiçbiri pist duvarlarının içine girmez (çarpışma gerekmez).

const YARD_RANGE := 165.0
const CONTAINER := Vector3(12.2, 2.6, 2.44)
const PALETTE := [Color(0.55, 0.14, 0.08), Color(0.1, 0.22, 0.45), Color(0.12, 0.35, 0.2), Color(0.78, 0.36, 0.08),
	Color(0.45, 0.47, 0.5), Color(0.75, 0.76, 0.78), Color(0.7, 0.55, 0.1), Color(0.08, 0.38, 0.42), Color(0.35, 0.08, 0.1)]
const NEON := [Color(1.0, 0.2, 0.5), Color(0.2, 0.9, 1.0), Color(1.0, 0.55, 0.1), Color(0.6, 0.3, 1.0)]

static var _wave: NoiseTexture2D
static var _cube: BoxMesh

# ---------------------------------------------------------------- yardımcılar

static func cube() -> BoxMesh:
	if _cube == null:
		_cube = BoxMesh.new()
		_cube.size = Vector3.ONE
	return _cube

static func box(size: Vector3, pos: Vector3) -> Transform3D:
	return Transform3D(Basis().scaled(size), pos)

## a→b arası kiriş: birim küp boyuna uzatılır
static func beam(a: Vector3, b: Vector3, thick: float) -> Transform3D:
	var d := b - a
	var l := d.length()
	var z := d / l
	var up := Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT
	var x := up.cross(z).normalized()
	var y := z.cross(x)
	return Transform3D(Basis(x * thick, y * thick, z * l), (a + b) * 0.5)

static func multi(t: Node3D, mesh: Mesh, items: Array, mat: Material, node_name: String, colors := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = items.size()
	for k in items.size():
		mm.set_instance_transform(k, items[k][0])
		if colors:
			mm.set_instance_color(k, items[k][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(mmi)
	return mmi

static func color_mat(rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	m.metallic = metal
	return m

static func glow_mat(energy: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/glow_color.gdshader")
	m.set_shader_parameter("energy", energy)
	return m

## Bina cephesi gölgelendiricisiyle (pencereler) kutular; örnek verisi: ton, doluluk, tohum
static func windowed(t: Node3D, boxes: Array, node_name: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = cube()
	mm.instance_count = boxes.size()
	for k in boxes.size():
		mm.set_instance_transform(k, boxes[k][0])
		mm.set_instance_custom_data(k, boxes[k][1])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/building.gdshader")
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(mmi)

static func water(t: Node3D, center: Vector3, size: Vector2) -> void:
	if _wave == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.03
		n.fractal_octaves = 3
		_wave = NoiseTexture2D.new()
		_wave.width = 256
		_wave.height = 256
		_wave.seamless = true
		_wave.as_normal_map = true
		_wave.bump_strength = 5.0
		_wave.noise = n
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	m.set_shader_parameter("wave_nrm", _wave)
	var mi := MeshInstance3D.new()
	mi.name = "Sea"
	var plane := PlaneMesh.new()
	plane.size = size
	mi.mesh = plane
	mi.position = center
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(mi)

## Uzak ışıkların suda titreyen uzun yansımaları (light_streak, su seviyesinde)
static func water_streaks(t: Node3D, spots: Array, sea_y: float) -> void:
	if spots.is_empty() or GameState.quality < 1 or GameState.low_gpu:
		return
	var m := FX.streak_material(Color.WHITE, 1.0, 0.45, 2.4, 0.55)
	m.set_shader_parameter("ground_y", sea_y + 0.04)
	m.set_shader_parameter("fade_far", 1500.0)
	var items: Array = []
	for s: Array in spots:
		items.append([Transform3D(Basis(), s[0]), s[1]])
	var mmi := multi(t, FX.streak_mesh(), items, m, "WaterReflections", true)
	mmi.custom_aabb = AABB(Vector3(-2500, -10, -2500), Vector3(5000, 200, 5000))

# ---------------------------------------------------------------- KIYI

static func build_coast(t: Track, quality: int) -> void:
	var sx: float = t.layout["sea_x"]
	var sea_y := -0.9
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	water(t, Vector3(sx - 1400.0, sea_y, -60.0), Vector2(2800, 3200))
	var concrete := Track.pbr(Color(0.15, 0.15, 0.16), 0.85)
	multi(t, cube(), [[box(Vector3(1.0, 1.7, 2600), Vector3(sx - 0.5, -0.8, -60)), Color.WHITE],
		[box(Vector3(1.8, 0.24, 2600), Vector3(sx + 0.2, 0.1, -60)), Color.WHITE]], concrete, "SeaWall")
	# Korkuluk
	var posts: Array = [[box(Vector3(0.09, 0.09, 2600), Vector3(sx + 0.6, 1.08, -60)), Color.WHITE],
		[box(Vector3(0.06, 0.06, 2600), Vector3(sx + 0.6, 0.62, -60)), Color.WHITE]]
	var z := -1360.0
	while z < 1240.0:
		posts.append([box(Vector3(0.07, 1.0, 0.07), Vector3(sx + 0.6, 0.6, z)), Color.WHITE])
		z += 2.6
	multi(t, cube(), posts, Track.pbr(Color(0.2, 0.22, 0.25), 0.35, 0.8), "Railing")
	# Sahil bandı palmiyeleri
	var trunks: Array = []
	var leaves: Array = []
	z = -720.0
	while z < 260.0:
		var p := Vector3(sx + 9.0 + rng.randf_range(-1.5, 1.5), 0, z + rng.randf_range(-3, 3))
		if t._min_track_dist(p) > 15.5:
			_palm(p, rng, trunks, leaves)
		z += 21.0
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.15
	trunk_mesh.bottom_radius = 0.27
	trunk_mesh.height = 1.0
	trunk_mesh.radial_segments = 6
	trunk_mesh.rings = 1
	multi(t, trunk_mesh, trunks, Track.pbr(Color(0.16, 0.12, 0.09), 0.9), "PalmTrunks")
	var leaf := BoxMesh.new()
	leaf.size = Vector3(0.7, 0.05, 4.2)
	multi(t, leaf, leaves, Track.pbr(Color(0.05, 0.13, 0.07), 0.75), "PalmLeaves")
	# Karşı kıyı: kara, kıyı duvarı ve ışıklı şehir silueti
	var far_x := sx - 430.0
	var land := MeshInstance3D.new()
	var lp := PlaneMesh.new()
	lp.size = Vector2(1300, 3200)
	land.mesh = lp
	land.position = Vector3(far_x - 650.0, -0.02, -60)
	land.material_override = Track.pbr(Color(0.035, 0.04, 0.05), 0.95)
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(land)
	multi(t, cube(), [[box(Vector3(1.0, 1.7, 3200), Vector3(far_x + 0.5, -0.8, -60)), Color.WHITE]], concrete, "FarWall")
	var spots: Array = []
	if quality >= 1 and not GameState.low_gpu:
		_skyline(t, far_x, rng, spots)
	_bridge(t, sx, far_x, -800.0, sea_y, spots)
	water_streaks(t, spots, sea_y)

static func _palm(p: Vector3, rng: RandomNumberGenerator, trunks: Array, leaves: Array) -> void:
	var h := rng.randf_range(7.5, 10.5)
	var tilt := Basis(Vector3.FORWARD, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
	trunks.append([Transform3D(tilt * Basis().scaled(Vector3(1, h, 1)), p + tilt.y * h * 0.5), Color.WHITE])
	var top := p + tilt.y * h
	for k in 9:
		var b := Basis(Vector3.UP, k * TAU / 9.0 + rng.randf_range(-0.2, 0.2)) * Basis(Vector3.RIGHT, rng.randf_range(0.35, 0.75))
		leaves.append([Transform3D(b, top + b.z * 2.0), Color.WHITE])

static func _skyline(t: Node3D, far_x: float, rng: RandomNumberGenerator, spots: Array) -> void:
	var boxes: Array = []
	var neon: Array = []
	var x := far_x - 30.0
	while x > far_x - 330.0:
		var z := -1350.0
		while z < 800.0:
			if rng.randf() < 0.62:
				var w := rng.randf_range(16, 30)
				var d := rng.randf_range(16, 30)
				var downtown := clampf(1.0 - absf(z + 450.0) / 700.0, 0.0, 1.0)
				var h := rng.randf_range(14, 40) + downtown * rng.randf_range(20, 120)
				var p := Vector3(x + rng.randf_range(-5, 5), 0, z + rng.randf_range(-5, 5))
				boxes.append([box(Vector3(w, h, d), p + Vector3.UP * h * 0.5), Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())])
				if h > 70.0:
					var tip := p + Vector3.UP * (h + 0.6)
					neon.append([box(Vector3(0.9, 0.9, 0.9), tip), Color(1, 0.05, 0.05)])
				elif rng.randf() < 0.35:
					var col: Color = NEON[rng.randi() % NEON.size()]
					neon.append([box(Vector3(w + 0.3, 0.4, d + 0.3), p + Vector3.UP * (h - 0.7)), col])
					if x > far_x - 70.0 and rng.randf() < 0.5:
						spots.append([p + Vector3(w * 0.5, h - 0.7, 0), col])
			z += 36.0
		x -= 36.0
	windowed(t, boxes, "FarCity")
	multi(t, cube(), neon, glow_mat(3.2), "FarCityNeon", true)

## Asma köprü: iki kule, parabol ana kablolar, askılar, LED kablo ışıkları, tabliye kenar şeritleri
static func _bridge(t: Node3D, near_x: float, far_x: float, zb: float, sea_y: float, spots: Array) -> void:
	var deck_y := 36.0
	var top_y := 96.0
	var ta := near_x - 75.0
	var tb := far_x + 75.0
	var xm := (ta + tb) * 0.5
	var half := (ta - tb) * 0.5
	var end_a := near_x + 30.0
	var end_b := far_x - 30.0
	var steel: Array = []
	var lights: Array = []
	var grey := Color(0.3, 0.32, 0.35)
	steel.append([box(Vector3(end_a - end_b, 2.0, 24.0), Vector3((end_a + end_b) * 0.5, deck_y, zb)), grey])
	for ex: float in [end_a, end_b]:
		steel.append([box(Vector3(10.0, deck_y, 26.0), Vector3(ex, deck_y * 0.5 - 0.5, zb)), Color(0.18, 0.18, 0.2)])
	for tx: float in [ta, tb]:
		for side: float in [-1.0, 1.0]:
			steel.append([box(Vector3(3.4, top_y - sea_y + 1.0, 3.4), Vector3(tx, (top_y + sea_y) * 0.5, zb + side * 12.5)), grey])
			var tip := Vector3(tx, top_y + 1.2, zb + side * 12.5)
			lights.append([box(Vector3(1.3, 1.3, 1.3), tip), Color(1.0, 0.08, 0.05)])
			spots.append([tip, Color(1.0, 0.2, 0.15)])
		for cy: float in [deck_y - 1.8, 68.0, top_y - 2.0]:
			steel.append([box(Vector3(3.0, 3.4, 28.0), Vector3(tx, cy, zb)), grey])
	var cable := Color(0.5, 0.52, 0.56)
	for side: float in [-1.0, 1.0]:
		var zc := zb + side * 12.0
		var pts: Array[Vector3] = [Vector3(end_a, deck_y + 1.0, zc)]
		for k in 17:
			var x := lerpf(ta, tb, k / 16.0)
			pts.append(Vector3(x, _cable_y(x, ta, tb, xm, half, deck_y, top_y, end_a, end_b), zc))
		pts.append(Vector3(end_b, deck_y + 1.0, zc))
		for k in pts.size() - 1:
			steel.append([beam(pts[k], pts[k + 1], 0.9), cable])
		for k in range(2, 17):
			var p: Vector3 = pts[k]
			steel.append([beam(Vector3(p.x, deck_y + 1.0, zc), p, 0.25), cable])
		# LED'ler kablo boyunca (mor → mavi), her üçüncüsü suya yansır
		var x2 := end_b
		var n := 0
		while x2 <= end_a:
			var y := _cable_y(x2, ta, tb, xm, half, deck_y, top_y, end_a, end_b) + 0.6
			var u := clampf((x2 - end_b) / (end_a - end_b), 0.0, 1.0)
			var col := Color(0.62, 0.38, 1.0).lerp(Color(0.3, 0.78, 1.0), u)
			lights.append([box(Vector3(0.8, 0.8, 0.8), Vector3(x2, y, zc)), col])
			if n % 3 == 0:
				spots.append([Vector3(x2, y, zc), col])
			x2 += 9.0
			n += 1
		# Tabliye kenarı LED şeridi ve yol lambaları
		lights.append([box(Vector3(end_a - end_b, 0.35, 0.35), Vector3((end_a + end_b) * 0.5, deck_y - 0.6, zb + side * 12.1)), Color(1.0, 0.78, 0.5)])
		var lx := end_b + 6.0
		var m := 0
		while lx < end_a:
			var lamp := Vector3(lx, deck_y + 3.2, zb + side * 10.8)
			lights.append([box(Vector3(0.7, 0.3, 0.7), lamp), Color(1.0, 0.7, 0.4)])
			if m % 3 == 1:
				spots.append([lamp, Color(1.0, 0.7, 0.4)])
			lx += 15.0
			m += 1
	multi(t, cube(), steel, color_mat(0.5, 0.6), "Bridge", true)
	multi(t, cube(), lights, glow_mat(4.0), "BridgeLights", true)

static func _cable_y(x: float, ta: float, tb: float, xm: float, half: float, deck_y: float, top_y: float, end_a: float, end_b: float) -> float:
	if x > ta:
		return lerpf(top_y, deck_y + 1.0, (x - ta) / (end_a - ta))
	if x < tb:
		return lerpf(top_y, deck_y + 1.0, (tb - x) / (tb - end_b))
	var u := (x - xm) / half
	return deck_y + 4.0 + (top_y - deck_y - 4.0) * u * u

# ---------------------------------------------------------------- LİMAN

static func build_harbor(t: Track, quality: int) -> void:
	var sz: float = t.layout["sea_z"]
	var sea_y := -1.4
	var rng := RandomNumberGenerator.new()
	rng.seed = 9090
	water(t, Vector3(100.0, sea_y, sz - 1400.0), Vector2(3200, 2800))
	var concrete := Track.pbr(Color(0.17, 0.17, 0.18), 0.85)
	multi(t, cube(), [[box(Vector3(2600, 2.2, 1.0), Vector3(100, -1.05, sz - 0.5)), Color.WHITE],
		[box(Vector3(2600, 0.24, 1.6), Vector3(100, 0.1, sz + 0.2)), Color.WHITE]], concrete, "QuayWall")
	multi(t, cube(), [[box(Vector3(2600, 0.04, 0.3), Vector3(100, 0.24, sz + 1.4)), Color.WHITE]], Track.pbr(Color(0.85, 0.62, 0.08), 0.6), "QuayLine")
	var bollards: Array = []
	var bx := -1100.0
	while bx < 1300.0:
		bollards.append([Transform3D(Basis(), Vector3(bx, 0.35, sz + 0.6)), Color.WHITE])
		bx += 16.0
	var bm := CylinderMesh.new()
	bm.top_radius = 0.22
	bm.bottom_radius = 0.3
	bm.height = 0.7
	bm.radial_segments = 8
	bm.rings = 1
	multi(t, bm, bollards, Track.pbr(Color(0.08, 0.08, 0.09), 0.5, 0.6), "Bollards")
	var items: Array = []
	_yard(t, rng, sz, items, quality)
	var spots: Array = []
	_cranes(t, sz, spots)
	_ship(t, rng, sz, sea_y, items, spots)
	var cmesh := BoxMesh.new()
	cmesh.size = CONTAINER
	var cmat := ShaderMaterial.new()
	cmat.shader = load("res://shaders/container.gdshader")
	multi(t, cmesh, items, cmat, "Containers", true)
	_floodlights(t)
	water_streaks(t, spots, sea_y)

## Konteyner sahası: pistin 33 m dışından itibaren bloklar (2 sütun × 5 sıra, 0-4 kat)
static func _yard(t: Track, rng: RandomNumberGenerator, sz: float, items: Array, quality: int) -> void:
	var reach := YARD_RANGE if quality >= 1 and not GameState.low_gpu else 105.0
	var x := -280.0
	while x <= 820.0:
		var z := sz + 26.0
		while z <= 430.0:
			var c := Vector3(x + rng.randf_range(-2, 2), 0, z + rng.randf_range(-2, 2))
			var roll := rng.randf()
			var dist := t._min_track_dist(c)
			if dist > 33.0 and dist < reach and roll < 0.84:
				var base_col: Color = PALETTE[rng.randi() % PALETTE.size()]
				for col in 2:
					for row in 5:
						var h := rng.randi_range(0, 4)
						for lvl in h:
							var tint: Color = base_col if rng.randf() < 0.45 else PALETTE[rng.randi() % PALETTE.size()]
							var pos := c + Vector3((col - 0.5) * 13.0, CONTAINER.y * (lvl + 0.5) + 0.01 * lvl, (row - 2) * 2.75)
							items.append([Transform3D(Basis(), pos), tint * rng.randf_range(0.82, 1.08)])
			z += 30.0
		x += 30.0

## Köprü vinçleri: bacaklar rıhtım düzlüğünün iki yanında (duvarların dışında), portal pistin üstünden geçer,
## bom gemiye ve denize uzanır
static func _cranes(t: Node3D, sz: float, spots: Array) -> void:
	var steel: Array = []
	var lamps: Array = []
	var z_in := sz + 54.0
	var z_out := sz + 8.0
	var zc := (z_in + z_out) * 0.5
	var top := 40.0
	var dark := Color(0.2, 0.21, 0.23)
	var white := Color(0.86, 0.87, 0.9)
	var k := 0
	for cx: float in [175.0, 250.0, 325.0, 400.0]:
		var col := Color(0.72, 0.15, 0.08) if k % 2 == 0 else Color(0.78, 0.79, 0.82)
		k += 1
		for lx: float in [-9.0, 9.0]:
			for lz: float in [z_in, z_out]:
				steel.append([box(Vector3(1.8, top, 1.8), Vector3(cx + lx, top * 0.5, lz)), col])
			steel.append([box(Vector3(1.8, 2.4, z_in - z_out + 1.8), Vector3(cx + lx, top, zc)), col])
			steel.append([box(Vector3(1.3, 1.5, z_in - z_out), Vector3(cx + lx, 16.0, zc)), col])
		for lz: float in [z_in, z_out]:
			steel.append([box(Vector3(19.8, 1.6, 1.6), Vector3(cx, 1.6, lz)), col])
		var boom_back := z_in + 22.0
		var boom_tip := sz - 105.0
		steel.append([box(Vector3(3.0, 3.6, boom_back - boom_tip), Vector3(cx, top + 3.0, (boom_back + boom_tip) * 0.5)), col])
		var apex := Vector3(cx, top + 27.0, zc - 4.0)
		for lx: float in [-9.0, 9.0]:
			for lz: float in [z_in, z_out]:
				steel.append([beam(Vector3(cx + lx, top + 1.0, lz), apex, 1.1), col])
		steel.append([beam(apex, Vector3(cx, top + 4.8, boom_tip + 2.0), 0.45), dark])
		steel.append([beam(apex, Vector3(cx, top + 4.8, boom_back - 2.0), 0.45), dark])
		steel.append([box(Vector3(7.0, 5.0, 11.0), Vector3(cx, top + 7.3, boom_back - 7.0)), white])
		steel.append([box(Vector3(3.0, 2.6, 3.2), Vector3(cx + 2.4, top - 0.4, sz - 8.0)), white])
		var zz := z_out + 4.0
		while zz > boom_tip + 4.0:
			lamps.append([box(Vector3(1.4, 0.3, 0.7), Vector3(cx, top + 1.0, zz)), Color(1.0, 0.93, 0.8)])
			zz -= 18.0
		lamps.append([box(Vector3(2.2, 1.2, 0.2), Vector3(cx + 2.4, top - 0.4, sz - 9.65)), Color(1.0, 0.85, 0.55)])
		for p: Vector3 in [apex + Vector3.UP * 0.8, Vector3(cx, top + 5.4, boom_tip + 0.8)]:
			lamps.append([box(Vector3(0.9, 0.9, 0.9), p), Color(1.0, 0.06, 0.04)])
			spots.append([p, Color(1.0, 0.15, 0.1)])
		spots.append([Vector3(cx, top + 1.0, sz - 60.0), Color(1.0, 0.85, 0.6)])
	multi(t, cube(), steel, color_mat(0.5, 0.55), "Cranes", true)
	multi(t, cube(), lamps, glow_mat(4.0), "CraneLights", true)

## Yanaşmış konteyner gemisi: pruvası gün batımına (batı), güvertede konteyner sıraları, kıçta köşk
static func _ship(t: Node3D, rng: RandomNumberGenerator, sz: float, sea_y: float, items: Array, spots: Array) -> void:
	var zc := sz - 36.0
	var hw := 16.0
	var x0 := 110.0
	var x1 := 345.0
	var deck := 12.0
	var outline := [Vector2(x1, zc - hw), Vector2(x1, zc + hw), Vector2(165.0, zc + hw), Vector2(128.0, zc + 8.0),
		Vector2(x0, zc), Vector2(128.0, zc - 8.0), Vector2(165.0, zc - hw)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := outline.size()
	for i in n:
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % n]
		_hull_quad(st, a, b, sea_y - 4.0, sea_y + 1.6, Color(0.42, 0.07, 0.05))
		_hull_quad(st, a, b, sea_y + 1.6, deck, Color(0.05, 0.07, 0.11))
	var ctr := Vector2((x0 + x1) * 0.5, zc)
	for i in n:
		for v: Vector2 in [ctr, outline[i], outline[(i + 1) % n]]:
			st.set_color(Color(0.16, 0.17, 0.19))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(v.x, deck, v.y))
	var hull := MeshInstance3D.new()
	hull.name = "ShipHull"
	hull.mesh = st.commit()
	var hm := color_mat(0.45, 0.35)
	hm.cull_mode = BaseMaterial3D.CULL_DISABLED
	hull.material_override = hm
	hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(hull)
	# Güverte konteynerleri
	var bay := 176.0
	while bay < 300.0:
		var base_col: Color = PALETTE[rng.randi() % PALETTE.size()]
		for row in 12:
			var tiers := rng.randi_range(3, 6) if row > 1 and row < 10 else rng.randi_range(2, 4)
			for lvl in tiers:
				var tint: Color = base_col if rng.randf() < 0.55 else PALETTE[rng.randi() % PALETTE.size()]
				var pos := Vector3(bay, deck + CONTAINER.y * (lvl + 0.5) + 0.01 * lvl, zc + (row - 5.5) * 2.5)
				items.append([Transform3D(Basis(), pos), tint * rng.randf_range(0.82, 1.08)])
		bay += 13.0
	# Kıç köşkü (pencereli), köprü kanatları, baca
	windowed(t, [[box(Vector3(16, 26, 30), Vector3(322, deck + 13.0, zc)), Color(0.9, 0.7, 0.3, 0.6)]], "ShipBridge")
	var parts: Array = [[box(Vector3(6, 2.2, 38), Vector3(317, deck + 27.1, zc)), Color(0.86, 0.87, 0.9)],
		[box(Vector3(7, 11, 9), Vector3(336, deck + 31.5, zc)), Color(0.1, 0.1, 0.12)],
		[box(Vector3(7.1, 2.0, 9.1), Vector3(336, deck + 33.0, zc)), Color(0.85, 0.4, 0.08)],
		[box(Vector3(0.8, 22, 0.8), Vector3(122, deck + 11.0, zc)), Color(0.8, 0.8, 0.82)]]
	multi(t, cube(), parts, color_mat(0.5, 0.4), "ShipParts", true)
	var lamps: Array = []
	for p: Array in [[Vector3(317, deck + 28.6, zc + 19.2), Color(1.0, 0.08, 0.05)], [Vector3(317, deck + 28.6, zc - 19.2), Color(0.1, 1.0, 0.3)],
			[Vector3(122, deck + 22.4, zc), Color(1.0, 0.95, 0.85)], [Vector3(336, deck + 37.4, zc), Color(1.0, 0.95, 0.85)]]:
		lamps.append([box(Vector3(0.9, 0.9, 0.9), p[0]), p[1]])
		spots.append(p)
	var lx := 150.0
	while lx < 340.0:
		for side: float in [-1.0, 1.0]:
			lamps.append([box(Vector3(0.6, 0.3, 0.6), Vector3(lx, deck + 0.6, zc + side * (hw - 0.6))), Color(1.0, 0.78, 0.5)])
		lx += 12.0
	multi(t, cube(), lamps, glow_mat(4.0), "ShipLights", true)
	var name_lbl := Label3D.new()
	name_lbl.text = "KARAYEL"
	name_lbl.font_size = 300
	name_lbl.pixel_size = 0.02
	name_lbl.modulate = Color(0.85, 0.86, 0.9)
	name_lbl.position = Vector3(175, 8.0, zc + hw + 0.06)
	t.add_child(name_lbl)

static func _hull_quad(st: SurfaceTool, a: Vector2, b: Vector2, y0: float, y1: float, c: Color) -> void:
	var d := (b - a).normalized()
	var nrm := Vector3(d.y, 0, -d.x)
	for v: Vector3 in [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y0, a.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]:
		st.set_color(c)
		st.set_normal(nrm)
		st.add_vertex(v)

## Projektör direkleri pist boyunca (duvar ile konteynerler arasında), ışıkları ıslak asfaltta yansır
static func _floodlights(t: Track) -> void:
	var poles: Array = []
	var heads: Array = []
	var side := 1.0
	for i in range(30, t.points.size(), 80):
		var p: Vector3 = t.points[i] + t.rights[i] * side * (Track.WALL_OFFSET + 3.6)
		poles.append([Transform3D(Basis().scaled(Vector3(1, 28, 1)), p + Vector3.UP * 14.0), Color.WHITE])
		var head := p + Vector3.UP * 28.4 - t.rights[i] * side * 1.2
		heads.append([Transform3D(Basis.looking_at(-t.rights[i] * side, Vector3.UP) * Basis().scaled(Vector3(5.0, 1.4, 0.5)), head), Color(1.0, 0.86, 0.62)])
		t.glow_spots.append([head, Color(1.0, 0.8, 0.55), 1.3])
		side = -side
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.25
	pole_mesh.bottom_radius = 0.45
	pole_mesh.height = 1.0
	pole_mesh.radial_segments = 6
	pole_mesh.rings = 1
	multi(t, pole_mesh, poles, Track.pbr(Color(0.14, 0.15, 0.17), 0.5, 0.6), "FloodPoles")
	multi(t, cube(), heads, glow_mat(5.0), "FloodHeads", true)
