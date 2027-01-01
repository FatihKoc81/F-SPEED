class_name Track
extends Node3D
## Kapalı gece pisti: Catmull-Rom merkez hattından yol, şeritler, bordür, bariyer, aydınlatma ve şehir üretir.
## Yapay zekâ ve ilerleme takibi için örnek noktaları (2 m aralık) ve viraj hız sınırlarını sağlar.

const ROAD_WIDTH := 16.0
const LANES := 4
const CURB_WIDTH := 1.3
const WALL_OFFSET := 11.2
const SPACING := 2.0
const CHUNK := 40

## 3.0: pistler. Hepsi (0,0)'dan -Z yönünde başlayan düzlükle açılır (grid ve ay/güneş görünümü için).
## theme: city (şehir), coast (kıyı: bir yanda deniz), harbor (liman: konteyner yığınları, vinçler, deniz), airport (havalimanı)
const LAYOUTS := [
	{"id": "merkez", "name": "MERKEZ", "theme": "dunya", "dunya": "merkez", "points": [
		Vector2(0, 0), Vector2(0, -260), Vector2(40, -400), Vector2(160, -470), Vector2(300, -440),
		Vector2(370, -330), Vector2(340, -200), Vector2(250, -140), Vector2(230, -40), Vector2(300, 60),
		Vector2(330, 200), Vector2(250, 320), Vector2(110, 360), Vector2(-30, 330), Vector2(-120, 250),
		Vector2(-150, 130), Vector2(-80, 60)]},
	# 3.0: sahil yolu. Batı (-X) deniz, uzun sahil düzlüğü gün batımına doğru; uzakta köprü ve karşı kıyı
	{"id": "kiyi", "name": "KIYI", "theme": "dunya", "dunya": "kiyi", "sea_x": -40.0, "fog": 0.75, "points": [
		Vector2(0, 0), Vector2(0, -400), Vector2(30, -520), Vector2(120, -600), Vector2(240, -610),
		Vector2(330, -560), Vector2(350, -470), Vector2(300, -390), Vector2(310, -300), Vector2(390, -250),
		Vector2(420, -150), Vector2(390, -50), Vector2(310, 0), Vector2(230, -10), Vector2(160, 40),
		Vector2(140, 130), Vector2(80, 190), Vector2(10, 170), Vector2(-5, 90)]},
	# 3.0: konteyner limanı. Kuzey (-Z) deniz; rıhtım düzlüğü vinçlerin altından geçer, yanaşmış gemi
	{"id": "liman", "name": "LİMAN", "theme": "dunya", "dunya": "liman", "sea_z": -352.0, "fog": 0.9, "points": [
		Vector2(0, 0), Vector2(0, -190), Vector2(35, -285), Vector2(130, -320), Vector2(450, -320),
		Vector2(525, -290), Vector2(535, -215), Vector2(475, -165), Vector2(385, -160), Vector2(335, -100),
		Vector2(345, -15), Vector2(410, 50), Vector2(395, 150), Vector2(300, 180), Vector2(215, 130),
		Vector2(140, 140), Vector2(80, 190), Vector2(20, 160), Vector2(2, 80)]},
	# 3.3: havalimanı. Batıda uçak pisti; ana düzlük pistle paralel 650 m, iç sahada şikan
	{"id": "havalimani", "name": "HAVALİMANI", "theme": "dunya", "dunya": "havalimani", "runway_x": -150.0, "fog": 0.8, "points": [
		Vector2(0, 0), Vector2(0, -350), Vector2(10, -650), Vector2(60, -740), Vector2(150, -770),
		Vector2(230, -720), Vector2(250, -620), Vector2(200, -540), Vector2(190, -450), Vector2(260, -380),
		Vector2(330, -300), Vector2(340, -180), Vector2(280, -100), Vector2(290, 0), Vector2(250, 110),
		Vector2(150, 150), Vector2(60, 130), Vector2(5, 70)]},
	# 3.8: OTOBAN hız oval (sahip 2026-12-11: "hız 500'e kadar mümkün olsun"). İki 2 km düzlük, 260 m yarıçaplı virajlar;
	# yapay zekâ hız sınırı 82 yerine 140 m/s
	{"id": "otoban", "name": "OTOBAN", "theme": "dunya", "dunya": "otoban", "vmax": 140.0, "points": [
		Vector2(0, 0), Vector2(0, -500), Vector2(0, -1000), Vector2(76, -1184), Vector2(260, -1260), Vector2(444, -1184),
		Vector2(520, -1000), Vector2(520, -500), Vector2(520, 0), Vector2(520, 500), Vector2(520, 1000), Vector2(444, 1184),
		Vector2(260, 1260), Vector2(76, 1184), Vector2(0, 1000), Vector2(0, 500)]},
	# 8.6: gündüz pisti (sahip 2026-12-26: "Bu gibi olsun sürüş hissi, yol ve çevre grafikleri"). Veri araclar/dunya'dan
	{"id": "koru", "name": "KORU", "theme": "dunya", "dunya": "koru", "points": []},
	{"id": "daglar", "name": "DAĞ GEÇİDİ", "theme": "dunya", "dunya": "daglar", "points": []},
	# 8.8: Karadeniz kıyısı; pist çizgisi F-SPEED Chroma 9.6.0'dan, dünya araclar/dunya/pistler.py akcakoca
	{"id": "akcakoca", "name": "AKÇAKOCA", "theme": "dunya", "dunya": "akcakoca", "points": []},
	{"id": "samandere", "name": "SAMANDERE", "theme": "dunya", "dunya": "samandere", "points": []},
	# Preserve the sunny original and add a dedicated GT configuration of its fictional course.
	{"id": "gt_forest", "name": "SİS KORUSU GT", "theme": "dunya", "dunya": "samandere", "points": []},
	{"id": "nivalis", "name": "NİVALİS GEÇİDİ", "theme": "dunya", "dunya": "nivalis", "points": [
		Vector2(0,0), Vector2(0,-122), Vector2(30,-205), Vector2(74,-282), Vector2(86,-377),
		Vector2(54,-468), Vector2(69,-554), Vector2(151,-619), Vector2(282,-627), Vector2(380,-564),
		Vector2(391,-440), Vector2(499,-371), Vector2(588,-437), Vector2(666,-414), Vector2(682,-317),
		Vector2(593,-214), Vector2(426,-181), Vector2(362,-88), Vector2(430,4), Vector2(411,108),
		Vector2(292,177), Vector2(222,254), Vector2(93,284), Vector2(-9,222), Vector2(0,119)]},
	{"id": "sahil_sehri", "name": "SAHİL ŞEHRİ", "theme": "dunya", "dunya": "sahil_sehri", "points": []},
]
# Offline Quick Race sets this only when the sprint is selected.
var sprint_end := -1
var layout: Dictionary = LAYOUTS[0]
var CONTROL_POINTS: Array = LAYOUTS[0]["points"]

var points := PackedVector3Array()
var tangents := PackedVector3Array()
var rights := PackedVector3Array()
var radii := PackedFloat32Array()
var target_speed := PackedFloat32Array()
var length := 0.0
## 8.6 (dunya pistleri): yol genişliği, örnek başına bariyer uzaklığı ve bordür; boşsa eski sabitler geçerli
var road_w := ROAD_WIDTH
var wall_r := PackedFloat32Array()
var wall_l := PackedFloat32Array()
var kerb_r := PackedFloat32Array()
var kerb_l := PackedFloat32Array()
var ideal := PackedFloat32Array()
var lights_enabled := true
var building_count := 0

var _noise_tex: NoiseTexture2D
var _noise_nrm: NoiseTexture2D

var road_mat: ShaderMaterial
## 3.0: ıslak asfalt ışık yansımaları (sokak lambaları, reklam panoları, start kapısı)
var lamp_heads := PackedVector3Array()
var glow_spots: Array = []
var streak_mats: Array[ShaderMaterial] = []
var wet := 0.3

func build(quality: int = 2, layout_index: int = 0) -> void:
	layout = LAYOUTS[clampi(layout_index, 0, LAYOUTS.size() - 1)]
	CONTROL_POINTS = layout["points"]
	if is_alpine():
		_compute_samples()
		preload("res://scripts/nivalis.gd").build(self, 0 if GameState.low_gpu else quality)
		return
	if layout.has("dunya"):
		Dunya.yol_verisi(self)
		Dunya.kur(self, quality)
		return
	_compute_samples()
	_compute_speeds()
	_make_noise()
	_build_ground()
	_build_road()
	_build_curbs()
	_build_walls()
	_build_start_line()
	_build_lights(quality)
	_build_city(quality)
	match layout.get("theme", "city"):
		"coast":
			TrackThemes.build_coast(self, quality)
		"harbor":
			TrackThemes.build_harbor(self, quality)
		"airport":
			TrackThemes.build_airport(self, quality)
	_build_billboards()
	if quality >= 1 and not GameState.low_gpu:
		_build_reflections()

func count() -> int:
	return points.size()

func is_world() -> bool:
	return layout.has("dunya")

const DRY := 1.0
const WET := 0.86 # Moderate 14% reduction in available grip on wet pavement.
const SNOW := 0.48
const ICE := 0.23

func is_alpine() -> bool:
	return layout["id"] == "nivalis"

func on_ice(idx: int) -> bool:
	# Same centreline samples drive the road shader, tires and AI.
	return is_alpine() and idx >= 0 and idx >= ice_start and idx < ice_end

var ice_start := -1
var ice_end := -1

func grip_at(idx: int, weather: int) -> float:
	if on_ice(idx):
		return ICE
	if is_alpine() or weather == GameState.WEATHER_SNOW:
		return SNOW
	return WET if weather == GameState.WEATHER_RAIN else DRY

func is_coast() -> bool:
	return layout["id"] == "sahil_sehri"

func half_width_at(idx: int) -> float:
	return wall_at(idx, 1.0) - 0.52 if is_coast() else road_w * 0.5

## Örnekteki bariyer uzaklığı (side: +1 sağ, -1 sol)
func wall_at(idx: int, side: float) -> float:
	if wall_r.is_empty():
		return WALL_OFFSET
	return wall_r[widx(idx)] if side >= 0.0 else wall_l[widx(idx)]

## Tekerin altındaki yüzey: 0 asfalt, 1 bordür, 2 çim/çakıl
func surface_at(idx: int, lat: float) -> int:
	if wall_r.is_empty():
		return 0
	var a := absf(lat) - half_width_at(idx)
	if a < 0.0:
		return 0
	var k := kerb_r if lat > 0.0 else kerb_l
	if a < 1.35 and k[widx(idx)] > 0.5:
		return 1
	return 2 if a > 0.25 else 0

## Noktanın piste kabaca uzaklığı (her 20 örnekte bir)
func kaba_uzaklik(p: Vector3) -> float:
	var b := INF
	for i in range(0, points.size(), 20):
		b = minf(b, _flat_dist2(points[i], p))
	return sqrt(b)

func widx(i: int) -> int:
	var n := points.size()
	return ((i % n) + n) % n

## Konuma en yakın örnek; ipucu verilirse yalnızca çevresinde arar (hızlı).
func nearest_index(pos: Vector3, hint: int = -1, window: int = 40) -> int:
	var n := points.size()
	var best := 0
	var best_d := INF
	if hint < 0:
		for i in range(0, n, 2):
			var d := _flat_dist2(points[i], pos)
			if d < best_d:
				best_d = d
				best = i
		hint = best
		window = 4
	for k in range(-window, window + 1):
		var i := widx(hint + k)
		var d := _flat_dist2(points[i], pos)
		if d < best_d:
			best_d = d
			best = i
	return best

func lateral_offset(pos: Vector3, idx: int) -> float:
	return (pos - points[idx]).dot(rights[idx])

func transform_at(idx: int, lateral: float = 0.0, height: float = 0.0) -> Transform3D:
	idx = widx(idx)
	var t := tangents[idx]
	var basis := Basis.looking_at(-t, Vector3.UP) # araç ön yüzü +Z
	return Transform3D(basis, points[idx] + rights[idx] * lateral + Vector3.UP * height)

func _flat_dist2(a: Vector3, b: Vector3) -> float:
	var dx := a.x - b.x
	var dz := a.z - b.z
	return dx * dx + dz * dz

# ---------------------------------------------------------------- merkez hattı

func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)

func _compute_samples() -> void:
	var dense: Array[Vector2] = []
	var n := CONTROL_POINTS.size()
	for i in n:
		var p0: Vector2 = CONTROL_POINTS[(i - 1 + n) % n]
		var p1: Vector2 = CONTROL_POINTS[i]
		var p2: Vector2 = CONTROL_POINTS[(i + 1) % n]
		var p3: Vector2 = CONTROL_POINTS[(i + 2) % n]
		for k in 80:
			dense.append(_catmull(p0, p1, p2, p3, k / 80.0))
	# Yay uzunluğuna göre eşit aralıklı yeniden örnekleme
	var total := 0.0
	var cum: Array[float] = [0.0]
	for i in range(1, dense.size() + 1):
		total += dense[i % dense.size()].distance_to(dense[i - 1])
		cum.append(total)
	length = total
	var count_samples := int(round(total / SPACING))
	var step := total / count_samples
	var j := 0
	points.resize(count_samples)
	for s in count_samples:
		var target := s * step
		while j < dense.size() - 1 and cum[j + 1] < target:
			j += 1
		var a := dense[j]
		var b := dense[(j + 1) % dense.size()]
		var seg := cum[j + 1] - cum[j]
		var f := 0.0 if seg <= 0.0001 else (target - cum[j]) / seg
		var p := a.lerp(b, f)
		points[s] = Vector3(p.x, 0.0, p.y)
	tangents.resize(count_samples)
	rights.resize(count_samples)
	for s in count_samples:
		var t := (points[widx(s + 1)] - points[widx(s - 1)]).normalized()
		tangents[s] = t
		rights[s] = t.cross(Vector3.UP).normalized()

func _compute_speeds() -> void:
	var n := points.size()
	radii.resize(n)
	target_speed.resize(n)
	for i in n:
		var a := points[widx(i - 4)]
		var b := points[i]
		var c := points[widx(i + 4)]
		var ab := a.distance_to(b)
		var bc := b.distance_to(c)
		var ca := c.distance_to(a)
		var s := (ab + bc + ca) * 0.5
		var area := sqrt(maxf(0.0, s * (s - ab) * (s - bc) * (s - ca)))
		radii[i] = 9999.0 if area < 0.001 else ab * bc * ca / (4.0 * area)
		target_speed[i] = minf(sqrt(15.0 * radii[i]), float(layout.get("vmax", 82.0)))
	# Fren mesafesi: virajdan geriye doğru yavaşlama yayılır
	for pass_i in 2:
		for k in range(n * 2, 0, -1):
			var i := widx(k)
			var nxt := target_speed[widx(i + 1)]
			target_speed[i] = minf(target_speed[i], sqrt(nxt * nxt + 2.0 * 13.0 * SPACING))

# ---------------------------------------------------------------- malzemeler

func _make_noise() -> void:
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 5
	_noise_tex = NoiseTexture2D.new()
	_noise_tex.width = 512
	_noise_tex.height = 512
	_noise_tex.seamless = true
	_noise_tex.noise = fn
	_noise_tex.generate_mipmaps = true
	var fn2 := FastNoiseLite.new()
	fn2.noise_type = FastNoiseLite.TYPE_CELLULAR
	fn2.frequency = 0.05
	_noise_nrm = NoiseTexture2D.new()
	_noise_nrm.width = 512
	_noise_nrm.height = 512
	_noise_nrm.seamless = true
	_noise_nrm.as_normal_map = true
	_noise_nrm.bump_strength = 6.0
	_noise_nrm.noise = fn2
	_noise_nrm.generate_mipmaps = true

static func pbr(color: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m

static func glow(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m

# ---------------------------------------------------------------- geometri

func _build_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3000, 2, 3000)
	shape.shape = box
	shape.position = Vector3(100, -1, -60)
	body.add_child(shape)
	add_child(body)
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2400, 2400)
	mi.mesh = plane
	mi.position = Vector3(100, -0.02, -60)
	# Kıyı/liman: kara deniz kenarında biter (deniz TrackThemes'te)
	if layout.has("sea_x"):
		plane.size = Vector2(1500, 2600)
		mi.position = Vector3(float(layout["sea_x"]) + 750.0, -0.02, -60)
	elif layout["id"] == "otoban":
		box.size = Vector3(3000, 2, 3600)
		plane.size = Vector2(2400, 3200)
		mi.position = Vector3(260, -0.02, 0)
		shape.position = Vector3(260, -1, 0)
	elif layout.has("sea_z"):
		plane.size = Vector2(2600, 1500)
		mi.position = Vector3(100, -0.02, float(layout["sea_z"]) + 750.0)
	var m := pbr(Color(0.045, 0.05, 0.06), 0.95)
	m.albedo_texture = _noise_tex
	m.uv1_scale = Vector3(60, 60, 1)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Yan bantları parçalara bölerek üretir (mobil renderer ışık sınırı nesne başına uygulanır).
func _strip(from_off: float, to_off: float, y0: float, y1: float, mat: Material, uv_across := Vector2(0, 1), name_prefix := "Strip") -> void:
	var n := points.size()
	var start := 0
	while start < n:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var end := mini(start + CHUNK, n)
		for i in range(start, end):
			var i2 := widx(i + 1)
			var v0 := i * SPACING
			var v1 := (i + 1) * SPACING
			var a0 := points[i] + rights[i] * from_off + Vector3.UP * y0
			var b0 := points[i] + rights[i] * to_off + Vector3.UP * y1
			var a1 := points[i2] + rights[i2] * from_off + Vector3.UP * y0
			var b1 := points[i2] + rights[i2] * to_off + Vector3.UP * y1
			_quad(st, a0, b0, b1, a1, Vector2(uv_across.x, v0), Vector2(uv_across.y, v0), Vector2(uv_across.y, v1), Vector2(uv_across.x, v1))
		st.generate_normals()
		st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.name = "%s%d" % [name_prefix, start / CHUNK]
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		start = end

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	# a-b-c-d saat yönünün tersi (yukarıdan bakınca), normal yukarı/dışarı
	st.set_uv(ua); st.add_vertex(a)
	st.set_uv(uc); st.add_vertex(c)
	st.set_uv(ub); st.add_vertex(b)
	st.set_uv(ua); st.add_vertex(a)
	st.set_uv(ud); st.add_vertex(d)
	st.set_uv(uc); st.add_vertex(c)

func _build_road() -> void:
	var mat := ShaderMaterial.new()
	road_mat = mat
	mat.shader = load("res://shaders/road.gdshader")
	mat.set_shader_parameter("noise_tex", _noise_tex)
	mat.set_shader_parameter("noise_normal", _noise_nrm)
	mat.set_shader_parameter("lanes", float(LANES))
	mat.set_shader_parameter("lamp_spacing", float(int(42.0 / SPACING)) * SPACING)
	mat.set_shader_parameter("lamp_x", (WALL_OFFSET + 0.7 - 2.3) / ROAD_WIDTH)
	mat.set_shader_parameter("road_width", ROAD_WIDTH)
	# Gerçek nokta ışığı her lambada varsa (YÜKSEK+, Vulkan) havuz yarı güçte; yoksa tam güç
	mat.set_shader_parameter("pool_strength", 0.55 if (GameState.quality >= 2 and not GameState.low_gpu) else 1.0)
	_strip(-ROAD_WIDTH * 0.5, ROAD_WIDTH * 0.5, 0.012, 0.012, mat, Vector2(0, 1), "Road")

func _build_curbs() -> void:
	var red := pbr(Color(0.42, 0.05, 0.05), 0.6)
	var white := pbr(Color(0.62, 0.63, 0.64), 0.6)
	var n := points.size()
	for side: float in [-1.0, 1.0]:
		var st_r := SurfaceTool.new()
		var st_w := SurfaceTool.new()
		st_r.begin(Mesh.PRIMITIVE_TRIANGLES)
		st_w.begin(Mesh.PRIMITIVE_TRIANGLES)
		var inner := side * ROAD_WIDTH * 0.5
		var outer := side * (ROAD_WIDTH * 0.5 + CURB_WIDTH)
		for i in n:
			var i2 := widx(i + 1)
			var a0 := points[i] + rights[i] * inner + Vector3.UP * 0.02
			var b0 := points[i] + rights[i] * outer + Vector3.UP * 0.09
			var a1 := points[i2] + rights[i2] * inner + Vector3.UP * 0.02
			var b1 := points[i2] + rights[i2] * outer + Vector3.UP * 0.09
			var st := st_r if (i / 2) % 2 == 0 else st_w
			if side > 0:
				_quad(st, a0, b0, b1, a1, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
			else:
				_quad(st, b0, a0, a1, b1, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
		for pair in [[st_r, red], [st_w, white]]:
			var st2: SurfaceTool = pair[0]
			st2.generate_normals()
			var mi := MeshInstance3D.new()
			mi.mesh = st2.commit()
			mi.material_override = pair[1]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
	# Kaldırım (bordür ile bariyer arası)
	var walk := pbr(Color(0.16, 0.165, 0.18), 0.85)
	walk.albedo_texture = _noise_tex
	walk.uv1_scale = Vector3(0.5, 0.05, 1)
	_strip(ROAD_WIDTH * 0.5 + CURB_WIDTH, WALL_OFFSET, 0.09, 0.09, walk, Vector2(0, 1), "WalkR")
	_strip(-WALL_OFFSET, -ROAD_WIDTH * 0.5 - CURB_WIDTH, 0.09, 0.09, walk, Vector2(0, 1), "WalkL")

func _build_walls() -> void:
	var concrete := pbr(Color(0.27, 0.265, 0.26), 0.8)
	concrete.albedo_texture = _noise_tex
	concrete.uv1_scale = Vector3(0.2, 0.2, 1)
	var neon_colors := [Color(1.0, 0.33, 0.12), Color(0.2, 0.85, 1.0)]
	var n := points.size()
	var h := 1.15
	for side: float in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var neon := SurfaceTool.new()
		neon.begin(Mesh.PRIMITIVE_TRIANGLES)
		var faces := PackedVector3Array()
		var off := side * WALL_OFFSET
		var th := side * 0.45
		for i in n:
			var i2 := widx(i + 1)
			var r0 := rights[i]
			var r1 := rights[i2]
			var p0 := points[i] + r0 * off
			var p1 := points[i2] + r1 * off
			var u0 := i * SPACING * 0.25
			var u1 := (i + 1) * SPACING * 0.25
			# İç yüz (yola bakan) ve üst yüz
			var a := p0
			var b := p0 + Vector3.UP * h
			var c := p1 + Vector3.UP * h
			var d := p1
			var a2 := p0 + r0 * th + Vector3.UP * h
			var d2 := p1 + r1 * th + Vector3.UP * h
			if side > 0:
				_quad(st, a, b, c, d, Vector2(u0, 1), Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1))
				_quad(st, b, a2, d2, c, Vector2(u0, 0), Vector2(u0, 0.2), Vector2(u1, 0.2), Vector2(u1, 0))
			else:
				_quad(st, d, c, b, a, Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0), Vector2(u0, 1))
				_quad(st, c, d2, a2, b, Vector2(u1, 0), Vector2(u1, 0.2), Vector2(u0, 0.2), Vector2(u0, 0))
			faces.append_array([a, b, c, a, c, d])
			# Neon şerit (bariyer üstü, yola bakan kenar)
			var nb := points[i] + r0 * (off + side * 0.02) + Vector3.UP * (h - 0.06)
			var nc := points[i2] + r1 * (off + side * 0.02) + Vector3.UP * (h - 0.06)
			var nb2: Vector3 = nb + Vector3.UP * 0.07
			var nc2: Vector3 = nc + Vector3.UP * 0.07
			if side > 0:
				_quad(neon, nb, nb2, nc2, nc, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
			else:
				_quad(neon, nc, nc2, nb2, nb, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = concrete
		add_child(mi)
		var nmi := MeshInstance3D.new()
		nmi.mesh = neon.commit()
		nmi.material_override = glow(neon_colors[0 if side > 0 else 1], 4.0)
		nmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nmi)
		var body := StaticBody3D.new()
		body.name = "Wall%s" % ("R" if side > 0 else "L")
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		body.physics_material_override = PhysicsMaterial.new()
		body.physics_material_override.friction = 0.25
		body.physics_material_override.bounce = 0.15
		add_child(body)

func _build_start_line() -> void:
	var t := transform_at(0)
	# Damalı çizgi
	var checker := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvoid fragment(){ vec2 c = floor(UV * vec2(16.0, 2.0)); float k = mod(c.x + c.y, 2.0); ALBEDO = vec3(mix(0.03, 0.9, k)); ROUGHNESS = 0.5; }"
	checker.shader = sh
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(ROAD_WIDTH, 2.0)
	q.mesh = pm
	q.material_override = checker
	q.transform = t
	q.position += Vector3.UP * 0.02
	add_child(q)
	# Başlangıç kapısı
	var dark := pbr(Color(0.08, 0.09, 0.11), 0.35, 0.8)
	for side: float in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.9, 8.5, 0.9)
		pillar.mesh = bm
		pillar.material_override = dark
		pillar.transform = t
		pillar.position += t.basis.x * side * (WALL_OFFSET + 0.8) + Vector3.UP * 4.25
		add_child(pillar)
	var beam := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(WALL_OFFSET * 2 + 2.5, 1.6, 0.8)
	beam.mesh = bb
	beam.material_override = dark
	beam.transform = t
	beam.position += Vector3.UP * 8.0
	add_child(beam)
	var strip := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(WALL_OFFSET * 2 + 2.5, 0.12, 0.85)
	strip.mesh = sb
	strip.material_override = glow(Color(1.0, 0.35, 0.12), 5.0)
	strip.transform = t
	strip.position += Vector3.UP * 7.15
	add_child(strip)
	glow_spots.append([strip.position, Color(1.0, 0.35, 0.12), 1.6])
	for face: float in [1.0, -1.0]:
		var lbl := Label3D.new()
		lbl.text = GameState.GAME_NAME + "  ·  " + ("AKŞAM YARIŞI" if GameState.race_tod() == GameState.TOD_DUSK else "GECE YARIŞI")
		lbl.font_size = 160
		lbl.pixel_size = 0.006
		lbl.modulate = Color(1.0, 0.9, 0.8)
		var lb := t.basis if face > 0 else t.basis.rotated(Vector3.UP, PI)
		lbl.transform = Transform3D(lb, t.origin + Vector3.UP * 8.0 + lb.z * 0.42)
		lbl.double_sided = false
		add_child(lbl)

func _build_lights(quality: int) -> void:
	var pole_mat := pbr(Color(0.1, 0.11, 0.13), 0.4, 0.7)
	var lamp_mat := glow(Color(1.0, 0.82, 0.58), 6.0)
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.09
	pole_mesh.bottom_radius = 0.14
	pole_mesh.height = 9.0
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(2.6, 0.12, 0.14)
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.9, 0.12, 0.38)
	var poles := MultiMesh.new()
	poles.transform_format = MultiMesh.TRANSFORM_3D
	poles.mesh = pole_mesh
	var arms := MultiMesh.new()
	arms.transform_format = MultiMesh.TRANSFORM_3D
	arms.mesh = arm_mesh
	var heads := MultiMesh.new()
	heads.transform_format = MultiMesh.TRANSFORM_3D
	heads.mesh = head_mesh
	var every := int(42.0 / SPACING)
	var list: Array[Transform3D] = []
	var sides: Array[float] = []
	var side := 1.0
	for i in range(0, points.size(), every):
		var t := transform_at(i)
		var base := points[i] + rights[i] * side * (WALL_OFFSET + 0.7)
		var tr := Transform3D(t.basis, base)
		list.append(tr)
		sides.append(side)
		side = -side
	poles.instance_count = list.size()
	arms.instance_count = list.size()
	heads.instance_count = list.size()
	# GLES TV'lerde dinamik noktasal ışıklar pahalıdır; emissive lamba geometrileri görünümü korur.
	var light_every := 4 if GameState.low_gpu else (1 if quality >= 2 else 2)
	for k in list.size():
		var tr := list[k]
		var right_dir := tr.basis.x * sides[k]
		poles.set_instance_transform(k, Transform3D(tr.basis, tr.origin + Vector3.UP * 4.5))
		arms.set_instance_transform(k, Transform3D(tr.basis, tr.origin + right_dir * 1.2 + Vector3.UP * 8.9))
		var head_pos := tr.origin + right_dir * 2.3 + Vector3.UP * 8.78
		heads.set_instance_transform(k, Transform3D(tr.basis, head_pos))
		lamp_heads.append(head_pos)
		if lights_enabled and k % light_every == 0:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.8, 0.58)
			l.light_energy = 2.4
			l.omni_range = 24.0
			l.omni_attenuation = 1.2
			l.shadow_enabled = false
			l.distance_fade_enabled = true
			l.distance_fade_begin = 140.0
			l.distance_fade_length = 40.0
			l.position = head_pos - Vector3.UP * 0.6
			add_child(l)
	for pair in [[poles, pole_mat], [arms, pole_mat], [heads, lamp_mat]]:
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = pair[0]
		mmi.material_override = pair[1]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)

func _min_track_dist(p: Vector3) -> float:
	var best := INF
	for i in range(0, points.size(), 3):
		best = minf(best, _flat_dist2(points[i], p))
	return sqrt(best)

## Tema kuralı: denizde bina yok; limanda pistin yakını konteyner sahası
func _city_allowed(p: Vector3, w: float, d: float, dist: float) -> bool:
	if layout.has("sea_x") and p.x - w * 0.5 < float(layout["sea_x"]) + 6.0:
		return false
	if layout.has("sea_z") and p.z - d * 0.5 < float(layout["sea_z"]) + 6.0:
		return false
	if layout.get("theme", "city") == "harbor" and dist < TrackThemes.YARD_RANGE + 14.0:
		return false
	if layout.has("runway_x") and p.x + w * 0.5 > float(layout["runway_x"]) - 40.0 and p.x - w * 0.5 < float(layout["runway_x"]) + 190.0:
		return false
	return true

func _build_city(quality: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/building.gdshader")
	var boxes: Array = []
	var cell := 34.0
	var x := -420.0
	while x <= 640.0:
		var z := -760.0
		while z <= 640.0:
			var p := Vector3(x + rng.randf_range(-6, 6), 0, z + rng.randf_range(-6, 6))
			var w := rng.randf_range(16, 28)
			var d := rng.randf_range(16, 28)
			var dist := _min_track_dist(p)
			var clear := sqrt(w * w + d * d) * 0.5 + WALL_OFFSET + 5.0
			if dist > clear and dist < 330.0 and _city_allowed(p, w, d, dist):
				var near := clampf(1.0 - (dist - clear) / 240.0, 0.0, 1.0)
				var h := rng.randf_range(14, 40) + near * rng.randf_range(10, 90) * (1.0 if rng.randf() > 0.35 else 0.35)
				boxes.append([p, Vector3(w, h, d), rng.randf(), rng.randf()])
			z += cell
		x += cell
	if quality <= 0:
		boxes = boxes.filter(func(b): return _min_track_dist(b[0]) < (125.0 if GameState.low_gpu else 160.0))
	building_count = boxes.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	mm.mesh = cube
	mm.instance_count = boxes.size()
	var neon := MultiMesh.new()
	neon.transform_format = MultiMesh.TRANSFORM_3D
	neon.use_colors = true
	neon.mesh = cube
	var neon_list: Array = []
	var palette := [Color(1.0, 0.2, 0.5), Color(0.2, 0.9, 1.0), Color(1.0, 0.55, 0.1), Color(0.6, 0.3, 1.0), Color(0.3, 1.0, 0.5)]
	for k in boxes.size():
		var b: Array = boxes[k]
		var pos: Vector3 = b[0]
		var size: Vector3 = b[1]
		var basis := Basis().scaled(size)
		mm.set_instance_transform(k, Transform3D(basis, pos + Vector3.UP * size.y * 0.5))
		mm.set_instance_custom_data(k, Color(b[2], rng.randf(), rng.randf(), rng.randf()))
		# Çatı kenarı neon şeridi veya kırmızı uçak ikaz lambası
		if rng.randf() < 0.45:
			var col: Color = palette[rng.randi() % palette.size()]
			neon_list.append([Transform3D(Basis().scaled(Vector3(size.x + 0.3, 0.35, size.z + 0.3)), pos + Vector3.UP * (size.y - 0.6)), col])
		if size.y > 60.0:
			neon_list.append([Transform3D(Basis().scaled(Vector3(0.6, 0.6, 0.6)), pos + Vector3.UP * (size.y + 0.5)), Color(1, 0.05, 0.05)])
	neon.instance_count = neon_list.size()
	for k in neon_list.size():
		neon.set_instance_transform(k, neon_list[k][0])
		neon.set_instance_color(k, neon_list[k][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "City"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	var nm := ShaderMaterial.new()
	nm.shader = load("res://shaders/glow_color.gdshader")
	nm.set_shader_parameter("energy", 3.2)
	var nmi := MultiMeshInstance3D.new()
	nmi.name = "CityNeon"
	nmi.multimesh = neon
	nmi.material_override = nm
	nmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nmi)

func _build_billboards() -> void:
	var texts := ["NİTRO", "HIZ SINIRI YOK", GameState.GAME_NAME, "GECE KRALI", "DRIFT BÖLGESİ", "TURBO"]
	var colors := [Color(1.0, 0.3, 0.12), Color(0.2, 0.85, 1.0), Color(1.0, 0.85, 0.2), Color(0.85, 0.3, 1.0)]
	var frame := pbr(Color(0.05, 0.055, 0.07), 0.4, 0.6)
	var k := 0
	for i in range(60, points.size(), 150):
		var side := 1.0 if k % 2 == 0 else -1.0
		var t := transform_at(i)
		var pos := points[i] + rights[i] * side * (WALL_OFFSET + 5.0) + Vector3.UP * 9.0
		var col: Color = colors[k % colors.size()]
		var board := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(14.0, 4.2, 0.4)
		board.mesh = bm
		board.material_override = frame
		var face := Basis.looking_at(-(rights[i] * -side * 0.8 - tangents[i] * 0.6).normalized(), Vector3.UP)
		board.transform = Transform3D(face, pos)
		add_child(board)
		var edge := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(14.4, 4.6, 0.3)
		edge.mesh = em
		edge.material_override = glow(col, 3.0)
		edge.transform = Transform3D(face, pos - face.z * 0.12)
		add_child(edge)
		glow_spots.append([pos - Vector3.UP * 1.5, col, 2.6])
		var lbl := Label3D.new()
		lbl.text = texts[k % texts.size()]
		lbl.font_size = 220
		lbl.pixel_size = 0.012
		lbl.modulate = col.lightened(0.35)
		lbl.transform = Transform3D(face, pos + face.z * 0.22)
		add_child(lbl)
		for leg: float in [-4.5, 4.5]:
			var post := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.35, 7.0, 0.35)
			post.mesh = pm
			post.material_override = frame
			post.transform = Transform3D(face, pos + face.x * leg - Vector3.UP * 5.6)
			add_child(post)
		k += 1

## Islak asfalt yansımaları: her ışığın tabanından kameraya doğru uzayan şerit (yağmurda uzun ve parlak)
func _build_reflections() -> void:
	var lamp_mat := FX.streak_material(Color(1.0, 0.78, 0.52), wet, 1.0, 1.6, 0.75)
	streak_mats.append(lamp_mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = FX.streak_mesh()
	mm.instance_count = lamp_heads.size()
	for k in lamp_heads.size():
		mm.set_instance_transform(k, Transform3D(Basis(), lamp_heads[k]))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "LampReflections"
	mmi.multimesh = mm
	mmi.material_override = lamp_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-2000, -10, -2000), Vector3(4000, 40, 4000))
	add_child(mmi)
	var neon_mat := FX.streak_material(Color.WHITE, wet, 0.9, 1.0, 1.0)
	streak_mats.append(neon_mat)
	var nm := MultiMesh.new()
	nm.transform_format = MultiMesh.TRANSFORM_3D
	nm.use_colors = true
	nm.mesh = FX.streak_mesh()
	nm.instance_count = glow_spots.size()
	for k in glow_spots.size():
		var g: Array = glow_spots[k]
		nm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * float(g[2])), g[0]))
		nm.set_instance_color(k, g[1])
	var nmi := MultiMeshInstance3D.new()
	nmi.name = "NeonReflections"
	nmi.multimesh = nm
	nmi.material_override = neon_mat
	nmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nmi.custom_aabb = AABB(Vector3(-2000, -10, -2000), Vector3(4000, 40, 4000))
	add_child(nmi)

## Yol ıslaklığı (0 kuru … 1 yağmur): yansıma şeritlerinin uzunluğu/parlaklığı
func set_wet(w: float) -> void:
	wet = w
	for m in streak_mats:
		m.set_shader_parameter("wet", w)
