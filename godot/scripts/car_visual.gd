class_name CarVisual
extends RefCounted
## Prosedürel spor coupe: kesitlerden örülmüş (loft) pürüzsüz gövde, cam kabin, jantlar, farlar, spoiler.
## Araç ön yüzü +Z, sol taraf +X.

# z, yarı genişlik, alt, üst
## Gerçek oranlar (2.2.0): çamurluk kavisleri tekerleğin üstünde (lastik ~%85 görünür), ön/arka çamurluk tümsekleri,
## geniş arka iz. Yarış içinde gövde görseli 5 cm aşağıda (VISUAL_DROP); tekerlek merkezi gövdeye göre ~0,29 m.
const BODY := [
	[2.33, 0.580, 0.24, 0.420],
	[2.25, 0.780, 0.15, 0.470],
	[2.08, 0.920, 0.13, 0.530],
	[1.88, 0.992, 0.16, 0.610],
	[1.70, 1.022, 0.50, 0.695],
	[1.52, 1.037, 0.64, 0.745],
	[1.38, 1.040, 0.67, 0.750],
	[1.24, 1.034, 0.65, 0.750],
	[1.06, 1.010, 0.49, 0.745],
	[0.88, 0.980, 0.14, 0.740],
	[0.50, 0.950, 0.12, 0.745],
	[0.00, 0.940, 0.12, 0.755],
	[-0.50, 0.960, 0.12, 0.770],
	[-0.86, 0.998, 0.14, 0.790],
	[-1.03, 1.028, 0.50, 0.810],
	[-1.19, 1.049, 0.65, 0.820],
	[-1.33, 1.052, 0.67, 0.825],
	[-1.47, 1.049, 0.65, 0.825],
	[-1.64, 1.028, 0.49, 0.820],
	[-1.86, 0.998, 0.18, 0.800],
	[-2.06, 0.950, 0.17, 0.780],
	[-2.20, 0.880, 0.21, 0.740],
	[-2.29, 0.780, 0.29, 0.680],
]
# z, yarı genişlik, taban, tavan
const CABIN := [
	[1.00, 0.84, 0.74, 0.755],
	[0.70, 0.80, 0.745, 0.92],
	[0.35, 0.74, 0.75, 1.07],
	[0.00, 0.69, 0.755, 1.15],
	[-0.40, 0.68, 0.765, 1.165],
	[-0.80, 0.70, 0.785, 1.135],
	[-1.20, 0.75, 0.81, 1.02],
	[-1.60, 0.82, 0.815, 0.88],
	[-1.90, 0.86, 0.795, 0.81],
]
const VISUAL_DROP := 0.05
## 4.4 LOD: bu mesafeden sonra rakip araçlarda düşük çözünürlüklü gövde
const LOD_FAR := 38.0
const STRIPE_X := [0.11, 0.27]

## 4.2 (sahip: "oyuncak arabaya benziyor"): kaput ve arka güverte ortası çamurluklardan alçak (gerçek spor araba
## gibi çamurluk tepeleri belirgin); xf kesitte yatay oran (0 orta, 1 kenar), h yükseklik oranı (PROFILE)
static func _valley(z: float, xf: float, h: float) -> float:
	var front := clampf((z - 1.0) / 0.45, 0.0, 1.0) * clampf((2.32 - z) / 0.4, 0.0, 1.0)
	var rear := clampf((-z - 1.05) / 0.45, 0.0, 1.0) * clampf((z + 2.3) / 0.45, 0.0, 1.0)
	return (0.055 * front + 0.03 * rear) * smoothstep(0.62, 0.96, h) * (1.0 - smoothstep(0.3, 0.82, xf))

## Süperelipsin üst yüzeyinde x yatay konumundaki yükseklik
static func _top_y(hw: float, y0: float, y1: float, x: float, expo: float, top_only: bool) -> float:
	var c := pow(clampf(absf(x) / hw, 0.0, 0.999), expo * 0.5)
	var sn := sqrt(maxf(0.0, 1.0 - c * c))
	var e := pow(sn, 2.0 / expo)
	if top_only:
		return y0 + (y1 - y0) * e
	return (y0 + y1) * 0.5 + (y1 - y0) * 0.5 * e

## Kaput, tavan ve bagaj üstünde çift yarış şeridi
static func _stripes(root: Node3D, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts := [[BODY, 3.2, false, 2.2, 0.95, 0.006], [CABIN, 3.0, true, 0.2, -0.95, 0.022], [BODY, 3.2, false, -1.95, -2.24, 0.006]]
	for part in parts:
		var secs: Array = part[0]
		var expo: float = part[1]
		var top: bool = part[2]
		var z_from: float = part[3]
		var z_to: float = part[4]
		var lift: float = part[5]
		var steps := 24
		for side: float in [-1.0, 1.0]:
			for k in steps:
				var za := lerpf(z_from, z_to, float(k) / steps)
				var zb := lerpf(z_from, z_to, float(k + 1) / steps)
				var qa := _section_at(secs, za)
				var qb := _section_at(secs, zb)
				var xi: float = STRIPE_X[0] * side
				var xo: float = STRIPE_X[1] * side
				var va := 0.0 if top else _valley(za, absf(xi) / qa[0], 1.0)
				var vb := 0.0 if top else _valley(zb, absf(xi) / qb[0], 1.0)
				var p1 := Vector3(xi, _top_y(qa[0], qa[1], qa[2], xi, expo, top) + lift - va, za)
				var p2 := Vector3(xo, _top_y(qa[0], qa[1], qa[2], xo, expo, top) + lift - (0.0 if top else _valley(za, absf(xo) / qa[0], 1.0)), za)
				var p3 := Vector3(xo, _top_y(qb[0], qb[1], qb[2], xo, expo, top) + lift - (0.0 if top else _valley(zb, absf(xo) / qb[0], 1.0)), zb)
				var p4 := Vector3(xi, _top_y(qb[0], qb[1], qb[2], xi, expo, top) + lift - vb, zb)
				if side > 0:
					st.add_vertex(p1); st.add_vertex(p3); st.add_vertex(p2)
					st.add_vertex(p1); st.add_vertex(p4); st.add_vertex(p3)
				else:
					st.add_vertex(p1); st.add_vertex(p2); st.add_vertex(p3)
					st.add_vertex(p1); st.add_vertex(p3); st.add_vertex(p4)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Stripes"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

## Kesit dizisinde z konumundaki (yarı genişlik, alt, üst) doğrusal ara değer
static func _section_at(secs: Array, z: float) -> Array:
	for i in secs.size() - 1:
		var a: Array = secs[i]
		var b: Array = secs[i + 1]
		if z <= a[0] and z >= b[0]:
			var t: float = (a[0] - z) / maxf(a[0] - b[0], 0.0001)
			return [lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t)]
	var l: Array = secs[0] if z > secs[0][0] else secs[secs.size() - 1]
	return [l[1], l[2], l[3]]

static var _paint_shader: Shader
static var _glass_shader: Shader

## 3.0: vernikli metalik boya gölgelendiricisi (metal pul, ıslaklık, göçük/çizik hasarı)
static func paint_material(color: Color) -> ShaderMaterial:
	if _paint_shader == null:
		_paint_shader = load("res://shaders/car_paint.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _paint_shader
	m.set_shader_parameter("base_color", color)
	var dents := PackedColorArray()
	dents.resize(8)
	m.set_shader_parameter("dents", dents)
	# Açık renklerde metal pul daha az (beyaz inci boya), koyularda daha çok
	m.set_shader_parameter("flake", 0.35 if color.get_luminance() > 0.6 else 0.6)
	return m

## Hasar almayan küçük boyalı parçalar (ayna, iç döşeme) için klasik malzeme
static func paint_plain(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.45
	m.roughness = 0.2
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.04
	m.metallic_specular = 0.7
	return m

## Gerçek spor araba kesiti (sahip 2026-12-04: "arabalar oyuncak gibi"): düz taban, içe çekik marşpiyel, en geniş yerde
## keskin omuz çizgisi, omuzdan içe kıvrılan yan cam altı ve basık üst. Sağ yarı (x/hw, yükseklik oranı), alttan üste.
const PROFILE := [[0.0, 0.0], [0.78, 0.0], [0.91, 0.03], [0.965, 0.14], [0.975, 0.36], [0.99, 0.52], [1.0, 0.6],
	[0.985, 0.66], [0.94, 0.74], [0.84, 0.83], [0.66, 0.91], [0.42, 0.965], [0.2, 0.99], [0.0, 1.0]]
static var _prof_cache := {}

## Kapalı kesit: PROFILE sağ+sol yarısı, yay uzunluğuna göre seg noktaya eşit örneklenir (tüm kesitlerde aynı topoloji)
static func _profile_points(seg: int) -> Array:
	if _prof_cache.has(seg):
		return _prof_cache[seg]
	var poly := []
	for p in PROFILE:
		poly.append(Vector2(p[0], p[1]))
	for i in range(PROFILE.size() - 2, 0, -1):
		poly.append(Vector2(-PROFILE[i][0], PROFILE[i][1]))
	# Eşit aralık: genişlik ≈ 2 × yükseklik
	var lens := [0.0]
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		lens.append(lens[i] + (Vector2(a.x * 2.0, a.y) - Vector2(b.x * 2.0, b.y)).length())
	var total: float = lens[poly.size()]
	var out := []
	var j := 0
	for k in seg:
		var d := total * k / seg
		while j < poly.size() - 1 and lens[j + 1] < d:
			j += 1
		var t: float = (d - lens[j]) / maxf(lens[j + 1] - lens[j], 0.0001)
		out.append((poly[j] as Vector2).lerp(poly[(j + 1) % poly.size()], t))
	_prof_cache[seg] = out
	return out

## PROFILE sağ yarısında h yükseklik oranındaki dış x oranı (alttan üste tek değerli)
static func _prof_x(h: float) -> float:
	for i in range(1, PROFILE.size()):
		var a: Array = PROFILE[i - 1]
		var b: Array = PROFILE[i]
		if b[1] > a[1] and h <= b[1]:
			return lerpf(a[0], b[0], clampf((h - a[1]) / (b[1] - a[1]), 0.0, 1.0))
	return 0.0

## Üst yüzeyde (omuzdan tavana) x oranındaki yükseklik oranı
static func _prof_h(xf: float, ex: float) -> float:
	var x := pow(clampf(xf, 0.0, 1.0), 1.0 / ex)
	for i in range(PROFILE.size() - 1, 6, -1):
		var a: Array = PROFILE[i]
		var b: Array = PROFILE[i - 1]
		if x <= b[0]:
			return lerpf(a[1], b[1], clampf((x - a[0]) / maxf(b[0] - a[0], 0.0001), 0.0, 1.0))
	return 0.6

## Gövde yüzeyine oturan yama (iki yanda simetrik): z0→z1 arası, h0→h1 yükseklik oranı, yüzeyden out kadar dışarıda
static func _patch(root: Node3D, secs: Array, ex: float, z0: float, z1: float, h0: float, h1: float, mat: Material, out := 0.005, steps := 10) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hs := 3
	for side: float in [-1.0, 1.0]:
		var grid := []
		for i in steps + 1:
			var z := lerpf(z0, z1, float(i) / steps)
			var sec := _section_at(secs, z)
			var row := []
			for j in hs + 1:
				var h := lerpf(h0, h1, float(j) / hs)
				var x: float = pow(_prof_x(h), ex) * sec[0] + out
				row.append(Vector3(side * x, sec[1] + (sec[2] - sec[1]) * h, z))
			grid.append(row)
		for i in steps:
			for j in hs:
				var a: Vector3 = grid[i][j]
				var b: Vector3 = grid[i + 1][j]
				var c: Vector3 = grid[i + 1][j + 1]
				var d: Vector3 = grid[i][j + 1]
				var outdir := Vector3(side, lerpf(h0, h1, float(j) / hs) - 0.5, 0.0)
				for tri in [[a, b, c], [a, c, d]]:
					var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0])
					if n.dot(outdir) > 0.0: # Godot: saat yönü ön yüz
						tri = [tri[0], tri[2], tri[1]]
					for v in tri:
						st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

static func _ring(st: SurfaceTool, z: float, hw: float, y0: float, y1: float, seg: int, expo: float, top_only: bool) -> void:
	if not top_only:
		var pts := _profile_points(seg)
		# expo: yüksek = daha köşeli (muscle), düşük = daha yuvarlak
		var ex := clampf(3.2 / maxf(expo, 1.0), 0.6, 1.5)
		for k in seg:
			var q: Vector2 = pts[k]
			st.set_uv(Vector2(float(k) / seg, z))
			var xf := pow(absf(q.x), ex)
			st.add_vertex(Vector3(signf(q.x) * xf * hw, y0 + (y1 - y0) * q.y - _valley(z, xf, q.y), z))
		return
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

const Z_TAIL_SAMPLE := -1.95

## 6.0: uç yüzeyini izleyen şerit (x0..x1, y0..y1), dışa doğru `out` kadar taşar
static func _end_strip(root: Node3D, cb: CarBody, x0: float, x1: float, y0: float, y1: float, front: bool, mat: Material, out: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	var dir := 1.0 if front else -1.0
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		for y: float in [y0, y1]:
			var p := cb.end_point(absf(x), y, front)
			var q := cb.end_point(absf(x) + 0.02, y, front)
			# yüzey normali (plan görünüşünde): uç yüzeyine dik
			var tng := Vector2(q.x - p.x, q.z - p.z).normalized()
			var nrm := Vector2(tng.y, -tng.x) * (-dir)
			if nrm.y * dir < 0.0:
				nrm = -nrm
			var sx := signf(x) if absf(x) > 1e-4 else 1.0
			st.add_vertex(Vector3(sx * (p.x + nrm.x * out), y, p.z + nrm.y * out))
	for i in n:
		var a := i * 2
		if front:
			st.add_index(a); st.add_index(a + 1); st.add_index(a + 2)
			st.add_index(a + 1); st.add_index(a + 3); st.add_index(a + 2)
		else:
			st.add_index(a); st.add_index(a + 2); st.add_index(a + 1)
			st.add_index(a + 1); st.add_index(a + 2); st.add_index(a + 3)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	if mat is StandardMaterial3D:
		(mat as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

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

## 6.0: Blender'da üretilen 3B model (tools/make_cars.py → assets/cars/<id>.glb). Yoksa eski kod gövdesi kullanılır.
static func model_path(_body: Dictionary) -> String:
	# All cars use FK GAME's new original body forms. Legacy licensed files remain archived.
	return ""

static var _mat_cache := {}

static func _std(c: Color, metal: float, rough: float, coat := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	if coat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = coat
		m.clearcoat_roughness = 0.03
	return m

## Modelin paylaşılan (renksiz) malzemeleri: her araçta aynı nesne, çizim çağrıları birleşebilir
static func _shared_mat(name: String) -> Material:
	if _mat_cache.has(name):
		return _mat_cache[name]
	var m: Material
	match name:
		"black":
			m = _std(Color(0.012, 0.012, 0.014), 0.3, 0.12, 1.0)
		"carbon":
			m = _std(Color(0.035, 0.037, 0.042), 0.5, 0.28, 0.8)
		"mesh":
			var mm := _std(Color(0.008, 0.008, 0.009), 0.0, 0.7)
			m = mm
		"chrome":
			m = _std(Color(0.86, 0.87, 0.9), 1.0, 0.08)
		"housing":
			m = _std(Color(0.03, 0.032, 0.038), 0.9, 0.08, 1.0)
		"led":
			m = _glow(Color(1.0, 0.98, 0.95), 5.0)
		"drl":
			m = _glow(Color(0.82, 0.92, 1.0), 6.0)
		"lens":
			m = _std(Color(0.22, 0.008, 0.01), 0.4, 0.06, 1.0)
		"liner", "under":
			m = _std(Color(0.012, 0.012, 0.014), 0.0, 0.95)
		"interior":
			m = _std(Color(0.035, 0.035, 0.04), 0.0, 0.7)
		"seat":
			m = _std(Color(0.06, 0.055, 0.055), 0.0, 0.85)
		"accent":
			m = _std(Color(0.6, 0.08, 0.05), 0.0, 0.6)
		"screen":
			m = _glow(Color(0.04, 0.10, 0.17), 0.7)
		"glow":
			m = _glow(Color(1.0, 0.08, 0.04), 2.2)
		# 7.0: yeni gövde üreticisinin parçaları
		"trim", "tonneau":
			m = _std(Color(0.02, 0.02, 0.022), 0.0, 0.6)
		"tyre":
			m = _std(Color(0.03, 0.03, 0.03), 0.0, 0.9)
		"amber":
			m = _glow(Color(1.0, 0.45, 0.03), 1.2)
		"plate":
			m = _std(Color(0.85, 0.86, 0.85), 0.0, 0.4)
		"plateb":
			m = _std(Color(0.03, 0.12, 0.6), 0.0, 0.4)
		# 8.7: içe aktarılan gövdelerin parçaları (araclar/arac/ithal.py)
		"clear":
			var cl := _std(Color(0.75, 0.8, 0.86, 0.16), 0.0, 0.03, 1.0)
			cl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m = cl
		"satin":
			m = _std(Color(0.55, 0.56, 0.58), 1.0, 0.32)
		"krem":
			m = _std(Color(0.52, 0.40, 0.27), 0.0, 0.55)
		_:
			m = _std(Color(0.1, 0.1, 0.1), 0.0, 0.6)
	_mat_cache[name] = m
	return m

static func _glass_mat(see_through: bool) -> StandardMaterial3D:
	var key := "glass_t" if see_through else "glass_o"
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := _std(Color(0.015, 0.02, 0.026), 0.0, 0.03, 1.0)
	m.metallic_specular = 0.5  # 8.6: 0.9'da stüdyo ışığı düz camı gri boyuyordu
	if see_through:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = 0.8
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_cache[key] = m
	return m

## 8.7: gövde dosyasına ek parça (uydurma plaka, içi karartan kutu): assets/cars/ek/ek_<id>.glb
static func _ek_parca(scene: Node3D, id: String) -> void:
	var p := "res://assets/cars/ek/ek_%s.glb" % id
	if id == "" or not ResourceLoader.exists(p):
		return
	var n := (load(p) as PackedScene).instantiate()
	for q in n.find_children("*", "MeshInstance3D", true, false):
		q.owner = null
		q.get_parent().remove_child(q)
		q.name = "Ek"
		scene.add_child(q)
	n.free()

static func build_model(root: Node3D, scene: Node3D, color: Color, with_lights: bool, body: Dictionary, style: Dictionary) -> Dictionary:
	root.add_child(scene)
	_ek_parca(scene, String(body.get("model", "")))
	var paint := paint_material(color)
	var with_int: bool = with_lights or bool(style.get("interior", false))
	var lod: bool = style.get("lod", false)
	var wing: int = int(style.get("wing", body.get("wing", 1)))
	var tail_mat := _glow(Color(0.88, 0.0, 0.015), 1.0)  # 8.7: 2.4'te ton eşleme kırmızıyı turuncuya çeviriyordu
	var glass := _glass_mat(with_int)
	var aabb := AABB()
	var exhausts: Array[Vector3] = []
	var eye := Vector3.ZERO
	var sw_pos := Vector3.ZERO
	var sw_mesh: MeshInstance3D = null
	# Gövde adını GLB içindeki mesh boyutuna göre çöz; adlandırma farklıysa
	# en büyük geçerli araç ağını Body kabul et.
	var body_mesh: MeshInstance3D = null
	var body_volume := 0.0
	for candidate in scene.find_children("*", "MeshInstance3D", true, false):
		var cm := candidate as MeshInstance3D
		if cm.mesh == null:
			continue
		var cb := cm.mesh.get_aabb()
		var volume := cb.size.x * cb.size.y * cb.size.z
		if cb.size.x > 0.5 and cb.size.y > 0.15 and cb.size.z > 1.0 and volume > body_volume:
			body_volume = volume
			body_mesh = cm
	if body_mesh != null:
		body_mesh.name = "Body"
	for n in scene.find_children("*", "", true, false):
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				mi.visible = false
				continue
			mi.visible = true
			var nm := String(mi.name)
			if nm.begins_with("Wing"):
				mi.visible = (nm == "Wing1" and wing == 1) or (nm == "Wing2" and wing == 2)
			if nm == "Interior" and not with_int:
				mi.queue_free()
				continue
			if nm == "SteeringWheel":
				if not with_int:
					mi.queue_free()
					continue
				sw_mesh = mi
			for i in mi.mesh.get_surface_count():
				var sm := mi.mesh.surface_get_material(i)
				var mn := String(sm.resource_name) if sm else ""
				var m: Material
				match mn:
					"paint":
						m = paint
					"glass", "glassd":
						m = glass if mn == "glass" else _glass_mat(false)
					"tail":
						m = tail_mat
					_:
						m = _shared_mat(mn)
				mi.set_surface_override_material(i, m)
			if nm == "Body":
				aabb = mi.mesh.get_aabb()
				if lod:
					mi.lod_bias = 0.6
			elif lod and nm != "Body":
				mi.visibility_range_end = LOD_FAR
				mi.visibility_range_end_margin = 4.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if nm == "Body" or nm.begins_with("Wing") \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif n is Node3D:
			var nm2 := String(n.name)
			if nm2.begins_with("EX_"):
				exhausts.append((n as Node3D).position)
			elif nm2 == "Eye":
				eye = (n as Node3D).position
			elif nm2 == "SteeringPivot":
				sw_pos = (n as Node3D).position
	paint.set_shader_parameter("body_box", Vector4(aabb.size.x * 0.5, aabb.position.y + 0.05, aabb.end.y, aabb.end.z))
	paint.set_shader_parameter("livery", int(style.get("livery", 0)))
	paint.set_shader_parameter("livery_color", style.get("lcolor", Color.WHITE))
	paint.set_shader_parameter("detailed", false)
	var steering: Node3D = null
	if sw_mesh:
		var tilt := Node3D.new()
		tilt.position = sw_pos
		tilt.rotation = Vector3(-1.1, 0, 0)
		scene.add_child(tilt)
		steering = Node3D.new()
		tilt.add_child(steering)
		sw_mesh.get_parent().remove_child(sw_mesh)
		steering.add_child(sw_mesh)
		sw_mesh.transform = Transform3D.IDENTITY
	var neon: Color = style.get("neon", Color(0, 0, 0, 0))
	if neon.a > 0.0:
		var nm3 := _glow(neon, 5.0)
		for sx: float in [-1.0, 1.0]:
			_box(root, Vector3(0.04, 0.03, 3.4), Vector3(sx * 0.82, 0.1, 0.0), nm3, Vector3.ZERO, false)
		var nl := OmniLight3D.new()
		nl.light_color = neon
		nl.light_energy = 2.6
		nl.omni_range = 4.5
		nl.position = Vector3(0, 0.05, 0)
		nl.shadow_enabled = false
		root.add_child(nl)
	var lights := {}
	if with_lights:
		for sx: float in [-0.6, 0.6]:
			var sl := SpotLight3D.new()
			sl.light_color = Color(0.9, 0.95, 1.0)
			sl.light_energy = 16.0
			sl.spot_range = 85.0
			sl.spot_angle = 30.0
			sl.spot_attenuation = 0.8
			sl.shadow_enabled = false  # 8.8: ışık gövdenin içinde kalıp kendi gölgesinde sönüyordu
			sl.position = Vector3(sx, 1.3, aabb.end.z + 0.05)  # 8.8: yola daha dik vursun
			sl.rotation = Vector3(deg_to_rad(-7), PI, 0)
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
		rear.position = Vector3(0, 0.6, aabb.position.z - 0.3)
		root.add_child(rear)
		lights["rear"] = rear
	root.scale = Vector3.ONE
	return {"paint": paint, "glass": glass, "tail": tail_mat, "exhausts": exhausts, "lights": lights, "steering_wheel": steering,
		"eye": eye, "model": true}

static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m

## Gövdeyi kurar; dönen sözlükte fren lambası malzemesi, egzoz noktaları vb. vardır.
## Katalogdaki gövde ayarına göre kesitler: burun basıklığı, kuyruk kalkıklığı, kabin kayması/yüksekliği.
static func body_sections(body: Dictionary) -> Array:
	var nose: float = body.get("nose", 0.0)
	var tail: float = body.get("tail", 0.0)
	var out := []
	for sec in BODY:
		var z: float = sec[0]
		var y1: float = sec[3]
		if z > 1.0:
			y1 -= nose * (z - 1.0) / 1.3 * 0.55
		elif z < -1.0:
			y1 += tail * (-z - 1.0) / 1.3
		out.append([z, sec[1], sec[2], maxf(y1, sec[2] + 0.16)])
	return out

static func cabin_sections(body: Dictionary) -> Array:
	var shift: float = body.get("cab", 0.0)
	var ch: float = body.get("cab_h", 1.0)
	var out := []
	var bs := body_sections(body)
	var z_min: float = bs[bs.size() - 1][0] + 0.3
	for sec in CABIN:
		# Dar, basık cam kabin (tumblehome): gövdeden belirgin daha dar
		var z: float = sec[0] * float(body.get("cab_len", 1.0)) + shift
		if z < z_min:
			continue
		var b := _section_at(bs, z)
		out.append([z, minf(sec[1] * 0.92, b[0] * 0.85), sec[2], sec[2] + (sec[3] - sec[2]) * ch * 0.94])
	return out

## body: CarCatalog gövdesi (boşsa temel coupe). style: {wing 0/1/2, neon Color (a=0 yok), livery, lcolor}.
## 4.3: gövde tek parça CarBody ağı; camlar/farlar/stoplar/girişler boya gölgelendiricisinde yüzeye çizilir.
## Kök düğüm L/W/H ile ölçeklenir; tekerlekler ayrı (VehicleWheel3D) olduğu için etkilenmez.
static func _has_valid_model_body(scene: Node) -> bool:
	if scene == null:
		return false
	# GLB üreticileri gövde ağını bazen "Body" yerine "CarBody", "body_mesh"
	# veya otomatik isimle dışa aktarır. İsim uyuşmazlığı yüzünden gerçek modeli
	# sessizce prosedürel araca düşürmeyelim.
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var bounds := mi.mesh.get_aabb()
		if bounds.size.x > 0.5 and bounds.size.y > 0.15 and bounds.size.z > 1.0:
			return true
	return false

static var _body_cache := {}
static func _mesh_for(cb: CarBody, body: Dictionary, rings: int, decks: int, part:=0) -> ArrayMesh:
	var k := "%s:%d:%d:%d" % [str(hash(body)),rings,decks,part]
	if not _body_cache.has(k):
		if _body_cache.size()>=48:
			_body_cache.clear()
		_body_cache[k]=cb.build_mesh(rings,decks,part)
	return _body_cache[k]

static func _finish_material(m: ShaderMaterial, style: Dictionary) -> void:
	var finish := clampi(int(style.get("finish",1)),0,2)
	m.set_shader_parameter("finish_type",finish)
	m.set_shader_parameter("metallic",[0.22,0.68,0.49][finish])
	m.set_shader_parameter("roughness",[0.19,0.135,0.155][finish])
	m.set_shader_parameter("flake",[0.03,0.30,0.12][finish])
	m.set_shader_parameter("quality_level",mini(2,_q()))

static func build(root: Node3D, color: Color, with_lights: bool, body: Dictionary = {}, style: Dictionary = {}) -> Dictionary:
	body = CarBody.quality_body(body)
	var mp := model_path(body)
	if mp != "":
		var packed := load(mp) as PackedScene
		if packed != null:
			var scene := packed.instantiate() as Node3D
			if _has_valid_model_body(scene):
				return build_model(root, scene, color, with_lights, body, style)
			if scene != null:
				scene.free()
			push_warning("Araç GLB içinde geçerli Body mesh'i yok; prosedürel gövde kullanılacak: %s" % mp)
		else:
			push_warning("Araç GLB yüklenemedi, prosedürel gövde kullanılacak: %s" % mp)
	var paint := paint_material(color)
	_finish_material(paint,style)
	var plain := paint_plain(color)
	var cb := CarBody.new(body)
	var wing: int = int(style.get("wing", body.get("wing", 2)))
	var neon: Color = style.get("neon", Color(0, 0, 0, 0))
	var carbon := StandardMaterial3D.new()
	carbon.albedo_color = Color(0.03, 0.032, 0.038)
	carbon.roughness = 0.32
	carbon.metallic = 0.4
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.8, 0.82, 0.86)
	chrome.metallic = 1.0
	chrome.roughness = 0.12
	var q := mini(2,_q())
	var lod: bool = style.get("lod",false)
	var mirror_only: bool = style.get("reflection_only",false)
	var full_int: bool = with_lights or bool(style.get("interior",false))
	var with_int := not mirror_only and (full_int or (lod and q>=1))
	var near_end: float = [18.0,29.0,42.0][q]
	var mid_end: float = [45.0,75.0,106.0][q]
	var body_mi := MeshInstance3D.new()
	body_mi.name = "Body"
	var rings: int = [70,96,132][q] if not lod else [42,64,84][q]
	var dn: int = [16,22,32][q] if not lod else [12,16,22][q]
	if mirror_only:
		rings=44
		dn=12
	body_mi.mesh = _mesh_for(cb,body,rings,dn,1 if with_int else 0)
	body_mi.material_override = paint
	root.add_child(body_mi)
	var mid: MeshInstance3D
	var far: MeshInstance3D
	if lod:
		body_mi.visibility_range_end=near_end
		body_mi.visibility_range_end_margin=1.0
		mid=MeshInstance3D.new()
		mid.name="BodyMid"
		mid.mesh=_mesh_for(cb,body,34 if q==0 else 48,10 if q==0 else 14)
		mid.material_override=paint
		mid.visibility_range_begin=near_end
		mid.visibility_range_end=mid_end
		mid.visibility_range_begin_margin=1.0
		mid.visibility_range_end_margin=2.0
		mid.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mid)
		far=MeshInstance3D.new()
		far.name="BodyLow"
		far.mesh=_mesh_for(cb,body,20,7)
		far.visibility_range_begin=mid_end
		far.visibility_range_begin_margin=2.0
		far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(far)
	# Gölgelendirici ayrıntıları
	var roof_top := 0.0
	for i in 20:
		roof_top = maxf(roof_top, cb.roof_y(lerpf(cb.zb, cb.ze, i / 19.0)))
	paint.set_shader_parameter("body_box", Vector4(cb.half_width(-1.33), 0.13, roof_top, 2.3))
	paint.set_shader_parameter("livery", int(style.get("livery", 0)))
	paint.set_shader_parameter("livery_color", style.get("lcolor", Color.WHITE))
	paint.set_shader_parameter("detailed", true)
	paint.set_shader_parameter("z_ws", cb.zb)
	paint.set_shader_parameter("z_cab_end", cb.ze)
	paint.set_shader_parameter("z_front", CarBody.Z_F)
	paint.set_shader_parameter("z_rear", CarBody.Z_R)
	var hy := cb.top_at(2.0, cb.half_width(2.0) * 0.62).x
	paint.set_shader_parameter("head_y", Vector2(hy - 0.085, hy - 0.012))
	paint.set_shader_parameter("tail_y", cb.top_at(-2.12, 0.5).x)
	paint.set_shader_parameter("intake_y", cb.bottom_y(2.15) + 0.17)
	paint.set_shader_parameter("sill_y", 0.135)
	var df := minf(cb.zb - 0.02, 0.97)
	var dr := maxf(df - 1.3 * float(body.get("cab_len", 1.0)), -0.88)
	var four := int(body.get("doors", 2)) == 4
	paint.set_shader_parameter("door_z", Vector3(df, (df + dr) * 0.5 + 0.05 if four else 9.0, dr))
	paint.set_shader_parameter("vent_z", Vector2(dr + 0.18, -0.98))
	paint.set_shader_parameter("louvres", cb.cab > 0.15)
	paint.set_shader_parameter("head_style", int(body.get("head", 0)))
	paint.set_shader_parameter("rear_style", int(body.get("rear", 0)))
	paint.set_shader_parameter("grille_style", int(body.get("grille", 0)))
	paint.set_shader_parameter("hood_vents", bool(body.get("vents", false)))
	if far:
		var cheap := paint.duplicate() as ShaderMaterial
		cheap.set_shader_parameter("detailed",false)
		cheap.set_shader_parameter("cheap_cabin",true)
		cheap.set_shader_parameter("quality_level",0)
		cheap.set_shader_parameter("flake",0.0)
		far.material_override=cheap
	var glass_mat: ShaderMaterial = null
	if with_int:
		glass_mat = paint.duplicate() as ShaderMaterial
		if _glass_shader == null:
			_glass_shader = load("res://shaders/car_paint_glass.gdshader")
		glass_mat.shader = _glass_shader
		var cab_mi := MeshInstance3D.new()
		cab_mi.name = "Cabin"
		cab_mi.mesh = _mesh_for(cb,body,rings,dn,2)
		cab_mi.material_override = glass_mat
		cab_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(cab_mi)

	# 6.0: uçlarda gerçek ışık geometrisi (yüzeyi saran, hafif taşan şeritler): arka tam genişlik LED stop çubuğu,
	# altında parlak siyah panel; önde farın üst kenarında ince LED gündüz ışığı. Stop malzemesi "tail": frende parlar.
	var tail_mat := _glow(Color(1.0, 0.025, 0.015), 1.25)
	var drl_edge := _glow(Color(0.86,0.94,1.0),2.5)
	var housing := _std(Color(0.02,0.025,0.038),0.42,0.14,0.75)
	var head_z := CarBody.Z_F-0.18
	var hz_height := cb.top_at(head_z,cb.half_width(head_z)*0.62).x
	var fhw := cb.outline_x(head_z,hz_height-0.043)
	if fhw>0.24:
		for sd: float in [-1.0,1.0]:
			var x0:=fhw*0.50
			var x1:=fhw*0.94
			_end_strip(root,cb,x0 if sd>0 else -x1,x1 if sd>0 else -x0,hz_height-0.065,hz_height-0.012,true,housing,0.012)
			_end_strip(root,cb,x0 if sd>0 else -x1,x1 if sd>0 else -x0,hz_height-0.023,hz_height-0.012,true,drl_edge,0.018)
	var ty: float = cb.top_at(-2.12, 0.5).x - 0.05
	var rhw := cb.outline_x(Z_TAIL_SAMPLE, ty)
	if rhw > 0.3:
		_end_strip(root, cb, -rhw * 0.97, rhw * 0.97, ty - 0.012, ty + 0.012, false, tail_mat, 0.012)
		var gloss := StandardMaterial3D.new()
		gloss.albedo_color = Color(0.01, 0.01, 0.012)
		gloss.metallic = 0.6
		gloss.roughness = 0.08
		_end_strip(root, cb, -rhw * 0.7, rhw * 0.7, ty - 0.085, ty - 0.02, false, gloss, 0.006)
	var drl := _glow(Color(0.85, 0.93, 1.0), 3.2)
	var hy1: float = hy - 0.012
	for sd: float in [-1.0, 1.0]:
		var fx := cb.outline_x(CarBody.Z_F - 0.35, hy1)
		if fx > 0.4:
			var a := fx * 0.5
			var b := fx * 0.93
			_end_strip(root, cb, sd * a if sd > 0 else -b, sd * b if sd > 0 else -a, hy1 - 0.007, hy1 + 0.007, true, drl, 0.01)
	# Aynalar: ön cam tabanının hemen arkasında, kapı omzunda ayak + damla gövde
	for sx: float in [-1.0, 1.0]:
		var mz: float = cb.zb - 0.16
		var mx: float = cb.half_width(mz) * 0.86
		var my: float = cb.top_at(mz, mx).x
		_box(root, Vector3(0.1, 0.03, 0.05), Vector3(sx * (mx + 0.03), my + 0.03, mz), carbon, Vector3(0, 0, sx * 0.25), false)
		var mirror := MeshInstance3D.new()
		var mm := SphereMesh.new()
		mm.radius = 0.062
		mm.height = 0.09
		mm.radial_segments = 16
		mm.rings = 8
		mirror.mesh = mm
		mirror.material_override = plain
		mirror.scale = Vector3(1.3, 0.72, 0.9)
		mirror.position = Vector3(sx * (mx + 0.1), my + 0.06, mz - 0.02)
		mirror.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mirror)
		# Yan etek (karbon), aks arası
		_box(root, Vector3(0.05, 0.045, 1.75), Vector3(sx * (cb.half_width(0.0) * 0.9), 0.13, 0.03), carbon, Vector3.ZERO, false)
	# Ön ayırıcı (splitter) ve arka difüzör kanatçıkları
	var nb := cb.bottom_y(2.1)
	var spl := float(body.get("splitter", 0.3))
	if spl > 0.05:
		var sd := 0.3 + spl * 0.12
		var sf := 2.17 + spl * 0.05
		_box(root, Vector3(1.48, 0.018, sd), Vector3(0, nb - 0.004, sf - sd * 0.5), carbon, Vector3.ZERO, false)
		for sx: float in [-0.66, 0.66]:
			_box(root, Vector3(0.012, 0.045, sd * 0.8), Vector3(sx, nb + 0.016, sf - sd * 0.45), carbon, Vector3.ZERO, false)
	var fins := int(body.get("fins", 5))
	for k in fins:
		var fx := 0.0 if fins == 1 else -0.62 + k * 1.24 / float(fins - 1)
		_box(root, Vector3(0.014, 0.075, 0.3), Vector3(fx, cb.bottom_y(-2.1) + 0.012, -2.06), carbon, Vector3.ZERO, false)
	# Köpek balığı yüzgeci (tavandan arka güverteye) ve tavan hava alığı
	var roof_mid := cb.roof_y((cb.zb + cb.ze) * 0.5)
	if body.get("fin", false):
		# ince, yumuşak profilli tek parça plaka (çift yüzlü)
		var fz0 := (cb.zb + cb.ze) * 0.5 - 0.15
		var fz1 := -2.08
		var fst := SurfaceTool.new()
		fst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var steps := 14
		for k in steps + 1:
			var t := float(k) / steps
			var z := lerpf(fz0, fz1, t)
			var yb := maxf(cb.top_at(z, 0.0).x, cb.deck_center(z)) - 0.02
			var h := 0.2 * sin(PI * clampf(t * 1.15, 0.0, 1.0) * 0.5) * (1.0 - 0.25 * t)
			fst.add_vertex(Vector3(0, yb, z))
			fst.add_vertex(Vector3(0, yb + h, z))
		for k in steps:
			var i := k * 2
			fst.add_index(i); fst.add_index(i + 1); fst.add_index(i + 2)
			fst.add_index(i + 1); fst.add_index(i + 3); fst.add_index(i + 2)
		fst.generate_normals()
		var finm := plain.duplicate() as StandardMaterial3D
		finm.cull_mode = BaseMaterial3D.CULL_DISABLED
		var fmi := MeshInstance3D.new()
		fmi.mesh = fst.commit()
		fmi.material_override = finm
		root.add_child(fmi)
	if body.get("scoop", false):
		var sz := (cb.zb + cb.ze) * 0.5
		_box(root, Vector3(0.34, 0.08, 0.5), Vector3(0, roof_mid + 0.015, sz - 0.05), plain)
		_box(root, Vector3(0.28, 0.07, 0.02), Vector3(0, roof_mid + 0.05, sz + 0.2), carbon, Vector3.ZERO, false)
	# Spoiler: 0 yok (gövde ördek kuyruğu), 1 bagaj dudağı, 2 büyük yarış kanadı (kuğu boynu ayaklar, uç plakaları)
	var deck_y := cb.deck_center(-2.0)
	if wing == 2:
		for sx: float in [-0.42, 0.42]:
			_box(root, Vector3(0.025, 0.3, 0.1), Vector3(sx, deck_y + 0.12, -1.98), carbon, Vector3(deg_to_rad(-18), 0, 0))
		_box(root, Vector3(1.78, 0.025, 0.32), Vector3(0, deg_to_rad(0) + deck_y + 0.27, -2.1), carbon, Vector3(deg_to_rad(-8), 0, 0))
		_box(root, Vector3(1.78, 0.018, 0.09), Vector3(0, deck_y + 0.3, -2.26), carbon, Vector3(deg_to_rad(-28), 0, 0))
		for sx: float in [-1.0, 1.0]:
			_box(root, Vector3(0.012, 0.16, 0.4), Vector3(sx * 0.895, deck_y + 0.26, -2.12), carbon)
	elif wing == 1:
		var ly := cb.deck_center(-2.2)
		_box(root, Vector3(1.5, 0.018, 0.16), Vector3(0, ly + 0.012, -2.17), carbon, Vector3(deg_to_rad(-14), 0, 0))
	# Egzoz çıkışları (difüzör üstünde, ortada ikili)
	var exhausts: Array[Vector3] = []
	var ex := int(body.get("ex", 0))
	var ey := cb.bottom_y(-2.2) + 0.09
	var epos: Array[Vector3] = []
	var er := 0.052
	match ex:
		1:
			for sx: float in [-0.62, -0.5, 0.5, 0.62]:
				epos.append(Vector3(sx, ey - 0.01, -2.2))
			er = 0.042
		2:
			var hy2 := cb.deck_center(-2.22) - 0.13
			for sx: float in [-0.09, 0.09]:
				epos.append(Vector3(sx, hy2, -2.2))
			er = 0.06
		3:
			pass
		4:
			for sx: float in [-0.22, -0.08, 0.08, 0.22]:
				epos.append(Vector3(sx, ey, -2.2))
			er = 0.045
		_:
			for sx: float in [-0.13, 0.13]:
				epos.append(Vector3(sx, ey, -2.2))
	for ep in epos:
		var exm := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = er
		cm.bottom_radius = er
		cm.height = 0.16
		cm.radial_segments = 16
		exm.mesh = cm
		exm.material_override = chrome
		exm.position = ep
		exm.rotation = Vector3(PI * 0.5, 0, 0)
		if lod:
			exm.visibility_range_end = LOD_FAR
		root.add_child(exm)
		var hole := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = er * 0.77
		hm.bottom_radius = er * 0.77
		hm.height = 0.01
		hm.radial_segments = 16
		hole.mesh = hm
		hole.material_override = _glow(Color(0.02, 0.01, 0.01), 0.0)
		hole.position = ep + Vector3(0, 0, -0.081)
		hole.rotation = Vector3(PI * 0.5, 0, 0)
		if lod:
			hole.visibility_range_end = LOD_FAR
		root.add_child(hole)
		exhausts.append(ep + Vector3(0, 0, -0.12))
	if exhausts.is_empty():
		# elektrikli: nitro alevi difüzörün ortasından
		exhausts.append(Vector3(0, ey, -2.32))
	# Koyu çamurluk içleri (tekerlek arkasında gövde içi görünmesin)
	var liner := StandardMaterial3D.new()
	liner.albedo_color = Color(0.012, 0.012, 0.014)
	liner.roughness = 0.95
	for axle in CarCatalog.wheel_specs(body):
		var wp:=Vector3(float(axle[0])*0.86,0,float(axle[1])/cb.L)
		var arch := MeshInstance3D.new()
		var am := CylinderMesh.new()
		am.top_radius = CarCatalog.wheel_r(body)+0.04
		am.bottom_radius = am.top_radius
		am.height = 0.2
		am.radial_segments = 24
		arch.mesh = am
		arch.material_override = liner
		arch.rotation = Vector3(0, 0, PI * 0.5)
		arch.position = Vector3(wp.x, cb.yc, wp.z)
		arch.scale = Vector3(1.0 / cb.hs, 1.0, 1.0 / cb.L)
		arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(arch)
	# Neon alt ışık (garajdan seçilir)
	if neon.a > 0.0:
		var nm := _glow(neon, 5.0)
		for sx: float in [-1.0, 1.0]:
			_box(root, Vector3(0.04, 0.03, 3.4), Vector3(sx * 0.82, 0.1, 0.0), nm, Vector3.ZERO, false)
		_box(root, Vector3(1.5, 0.03, 0.04), Vector3(0, 0.1, 1.9), nm, Vector3.ZERO, false)
		_box(root, Vector3(1.5, 0.03, 0.04), Vector3(0, 0.1, -1.9), nm, Vector3.ZERO, false)
		var nl := OmniLight3D.new()
		nl.light_color = neon
		nl.light_energy = 2.6
		nl.omni_range = 4.5
		nl.position = Vector3(0, 0.05, 0)
		nl.shadow_enabled = false
		root.add_child(nl)
	var interior := {}
	if full_int and with_int:
		interior = build_cabin(root, cb, body, color)
	elif with_int:
		_simple_cabin(root,cb,body)
	var lights := {}
	if with_lights:
		for sx: float in [-0.6, 0.6]:
			var sl := SpotLight3D.new()
			sl.light_color = Color(0.9, 0.95, 1.0)
			sl.light_energy = 16.0
			sl.spot_range = 85.0
			sl.spot_angle = 30.0
			sl.spot_attenuation = 0.8
			sl.shadow_enabled = false  # 8.8: ışık gövdenin içinde kalıp kendi gölgesinde sönüyordu
			sl.position = Vector3(sx, 1.3, 2.3)
			sl.rotation = Vector3(deg_to_rad(-7), PI, 0)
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
	# Physical decals are original designs and follow the same surface as the body.
	if style.has("gt_number"):
		_gt_decals(root, cb, int(style["gt_number"]), str(style.get("gt_sponsor", "FK GAME")))
		paint.set_shader_parameter("gt_forest", true)
		if int(style.get("finish",1)) == 1:
			paint.set_shader_parameter("roughness", 0.115)
		# far material uses original livery as well, without per-pixel canopy approximation.
		if glass_mat:
			glass_mat.set_shader_parameter("gt_forest", true)
	root.scale = Vector3(body.get("W", 1.0), cb.hs, body.get("L", 1.0))
	if lod:
		for child in root.find_children("*","GeometryInstance3D",true,false):
			if child not in [body_mi,mid,far]:
				var existing: float = child.visibility_range_end
				child.visibility_range_end=near_end if existing<=0.0 else minf(existing,near_end)
				child.visibility_range_end_margin=1.0
				child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sc := root.scale
	var ex_scaled: Array[Vector3] = []
	for e in exhausts:
		ex_scaled.append(e * sc)
	return {"paint": paint, "glass": glass_mat, "tail": tail_mat, "exhausts": ex_scaled, "lights": lights, "steering_wheel": interior.get("wheel")}

## 6.0: iç mekân yeni gövdeden (CarBody) ölçülür: taban, torpido (cam tabanına oturur), gösterge ve orta ekran,
## orta konsol, kenar destekli iki kova koltuk (4 kapılıda arka kanepe), kapı panelleri, arka bölme, tavan döşemesi,
## dönen direksiyon. Saydam camdan dışarıdan da görünür. Sürücü solda (+X).
static func build_cabin(root: Node3D, cb: CarBody, body: Dictionary, color: Color) -> Dictionary:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.031, 0.035)
	dark.roughness = 0.8
	var soft := StandardMaterial3D.new()
	soft.albedo_color = Color(0.055, 0.05, 0.05)
	soft.roughness = 0.9
	var leather := StandardMaterial3D.new()
	var lc := Color(0.07, 0.065, 0.065) if color.get_luminance() < 0.5 else Color(0.32, 0.12, 0.08)
	leather.albedo_color = lc
	leather.roughness = 0.55
	var accent := StandardMaterial3D.new()
	accent.albedo_color = color
	accent.metallic = 0.3
	accent.roughness = 0.35
	var alu := StandardMaterial3D.new()
	alu.albedo_color = Color(0.6, 0.62, 0.66)
	alu.metallic = 0.9
	alu.roughness = 0.3
	var four := int(body.get("doors", 2)) == 4 or cb.box > 0.5
	var zb := cb.zb
	var ze := cb.ze
	var belt := cb.deck_center(zb - 0.3)
	var floor_y := 0.17
	var hw := cb.half_width(zb - 0.9) * 0.9
	var seat_z := zb - 1.05
	var back_z := seat_z - 0.3
	var bulk_z := (ze + 0.4) if four else (back_z - 0.2)
	var dw := cb.half_width(zb - 0.3) * 1.62
	# Taban ve ön bölme (dışarıdan bakınca yer görünmesin)
	_box(root, Vector3(hw * 2.0, 0.03, zb - bulk_z), Vector3(0, floor_y, (zb + bulk_z) * 0.5), soft, Vector3.ZERO, false)
	_box(root, Vector3(dw, belt - floor_y - 0.05, 0.03), Vector3(0, (belt + floor_y) * 0.5 - 0.03, zb - 0.1), dark, Vector3.ZERO, false)
	# Arka bölme: tavana kadar; arkasında koyu motor/bagaj örtüsü
	var rb := cb.roof_y(clampf(bulk_z, ze, zb))
	var bulk_top := (rb - 0.09) if rb > 0.0 else belt
	_box(root, Vector3(hw * 1.8, belt - floor_y, 0.03), Vector3(0, (belt + floor_y) * 0.5, bulk_z), dark, Vector3.ZERO, false)
	if bulk_top > belt + 0.05:
		_box(root, Vector3(cb.roof_half(bulk_z) * 1.25, bulk_top - belt, 0.03), Vector3(0, (bulk_top + belt) * 0.5, bulk_z), dark, Vector3.ZERO, false)
	if bulk_z - 0.05 > ze:
		_box(root, Vector3(hw * 1.8, 0.02, bulk_z - ze), Vector3(0, cb.deck_center((bulk_z + ze) * 0.5) - 0.06, (bulk_z + ze) * 0.5), dark, Vector3.ZERO, false)
	# Torpido: cam tabanından içeri doğru, üstü koyu; ortada iki ekran
	var dash_y := belt - 0.04
	_box(root, Vector3(dw, 0.16, 0.5), Vector3(0, dash_y - 0.07, zb - 0.32), dark, Vector3(deg_to_rad(-6), 0, 0), false)
	_box(root, Vector3(dw * 0.96, 0.025, 0.07), Vector3(0, dash_y - 0.1, zb - 0.56), accent, Vector3.ZERO, false)
	_box(root, Vector3(0.34, 0.12, 0.02), Vector3(hw * 0.42, dash_y + 0.07, zb - 0.5), _glow(Color(0.06, 0.2, 0.34), 0.6), Vector3(deg_to_rad(-18), 0, 0), false)
	_box(root, Vector3(0.24, 0.15, 0.02), Vector3(0.0, dash_y + 0.03, zb - 0.52), _glow(Color(0.05, 0.08, 0.14), 0.5), Vector3(deg_to_rad(-25), 0, 0), false)
	# Orta konsol
	_box(root, Vector3(0.24, 0.16, zb - 0.6 - back_z), Vector3(0, floor_y + 0.1, (zb - 0.6 + back_z) * 0.5), dark, Vector3.ZERO, false)
	_box(root, Vector3(0.05, 0.06, 0.08), Vector3(0, floor_y + 0.2, seat_z + 0.25), alu, Vector3.ZERO, false)
	# Kova koltuklar: oturak, sırt, kenar destekleri, kafalık
	var sx_list: Array[float] = [hw * 0.45, -hw * 0.45]
	for sx in sx_list:
		_box(root, Vector3(0.46, 0.1, 0.5), Vector3(sx, floor_y + 0.13, seat_z), leather, Vector3(deg_to_rad(-6), 0, 0), false)
		for bx: float in [-0.21, 0.21]:
			_box(root, Vector3(0.06, 0.14, 0.48), Vector3(sx + bx, floor_y + 0.19, seat_z), leather, Vector3(deg_to_rad(-6), 0, 0), false)
		var rbz := cb.roof_y(back_z - 0.08)
		var bt := minf(belt + 0.12, (rbz if rbz > 0.0 else belt + 0.3) - 0.26)
		var bh := bt - (floor_y + 0.12)
		_box(root, Vector3(0.46, bh, 0.1), Vector3(sx, floor_y + 0.12 + bh * 0.5, back_z), leather, Vector3(deg_to_rad(16), 0, 0), false)
		for bx: float in [-0.21, 0.21]:
			_box(root, Vector3(0.07, bh * 0.8, 0.14), Vector3(sx + bx, floor_y + 0.12 + bh * 0.45, back_z + 0.04), leather, Vector3(deg_to_rad(16), 0, 0), false)
		_box(root, Vector3(0.24, 0.16, 0.09), Vector3(sx, bt + 0.1, back_z - 0.08), leather, Vector3(deg_to_rad(16), 0, 0), false)
		_box(root, Vector3(0.36, 0.02, 0.012), Vector3(sx, floor_y + 0.12 + bh * 0.7, back_z + 0.06), accent, Vector3(deg_to_rad(16), 0, 0), false)
	if four:
		var rz := bulk_z + 0.4
		_box(root, Vector3(hw * 1.6, 0.12, 0.5), Vector3(0, floor_y + 0.16, rz), leather, Vector3.ZERO, false)
		_box(root, Vector3(hw * 1.6, belt + 0.05 - floor_y, 0.1), Vector3(0, (belt + 0.05 + floor_y) * 0.5 + 0.08, bulk_z + 0.12), leather, Vector3(deg_to_rad(12), 0, 0), false)
	# Kapı panelleri (iki yan), üstte boya renginde şerit
	var dz0 := zb - 0.25
	var dz1 := bulk_z + 0.05
	for sd: float in [-1.0, 1.0]:
		var dx := cb.half_width((dz0 + dz1) * 0.5) * 0.83
		var dy0 := floor_y + 0.12
		_box(root, Vector3(0.04, belt - dy0 - 0.02, dz0 - dz1), Vector3(sd * dx, (belt + dy0) * 0.5 - 0.01, (dz0 + dz1) * 0.5), soft, Vector3.ZERO, false)
		_box(root, Vector3(0.05, 0.03, dz0 - dz1), Vector3(sd * (dx - 0.01), belt - 0.03, (dz0 + dz1) * 0.5), accent, Vector3.ZERO, false)
	# Tavan içi: kabin ağı iki yüzlü çizilir (içeriden tavan boyası görünür)
	# Direksiyon: kolon eğimli; "Turn" düğümü direksiyonla döner
	var column := Node3D.new()
	column.position = Vector3(hw * 0.45, dash_y - 0.02, zb - 0.62)
	column.rotation = Vector3(deg_to_rad(68), 0, 0)
	root.add_child(column)
	var turn := Node3D.new()
	turn.name = "Turn"
	column.add_child(turn)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.15
	tm.outer_radius = 0.18
	tm.rings = 32
	rim.mesh = tm
	rim.material_override = leather
	turn.add_child(rim)
	for a2: float in [0.0, PI * 0.5, PI]:
		var sp := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(0.15, 0.02, 0.035)
		sp.mesh = sbm
		sp.material_override = alu
		sp.position = Vector3(cos(a2) * 0.085, 0, sin(a2) * 0.085)
		sp.rotation = Vector3(0, -a2, 0)
		turn.add_child(sp)
	var hub := MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 0.055
	hc.bottom_radius = 0.055
	hc.height = 0.04
	hub.mesh = hc
	hub.material_override = dark
	turn.add_child(hub)
	return {"wheel": turn}

## Araç içi (eski, 5.x): torpido, gösterge ışığı, dönen direksiyon simidi, A sütunları, tavan döşemesi, kapılar, koltuklar.
## Sürücü solda (+X). Kabin camı dışa dönük olduğu için içeriden şeffaf görünür.
static func build_interior(root: Node3D, body_secs: Array, cab_secs: Array, body: Dictionary, paint: Material) -> Dictionary:
	var cs: float = body.get("cab", 0.0)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.035, 0.036, 0.04)
	dark.roughness = 0.75
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.08, 0.06, 0.055)
	leather.roughness = 0.6
	var alu := StandardMaterial3D.new()
	alu.albedo_color = Color(0.6, 0.62, 0.66)
	alu.metallic = 0.9
	alu.roughness = 0.3
	var base_y: float = _section_at(body_secs, 0.6 + cs)[2]
	# Torpido ve gösterge
	_box(root, Vector3(1.62, 0.2, 0.5), Vector3(0, base_y - 0.02, 0.62 + cs), dark, Vector3(deg_to_rad(-8), 0, 0), false)
	_box(root, Vector3(0.44, 0.13, 0.04), Vector3(0.38, base_y + 0.09, 0.45 + cs), _glow(Color(0.05, 0.18, 0.3), 0.5), Vector3(deg_to_rad(-20), 0, 0), false)
	_box(root, Vector3(0.12, 0.07, 0.03), Vector3(0.38, base_y + 0.1, 0.43 + cs), _glow(Color(1.0, 0.45, 0.12), 0.9), Vector3(deg_to_rad(-20), 0, 0), false)
	_box(root, Vector3(0.26, 0.14, 0.03), Vector3(0.0, base_y + 0.03, 0.5 + cs), _glow(Color(0.04, 0.06, 0.1), 0.4), Vector3(deg_to_rad(-25), 0, 0), false)
	# Orta konsol, koltuklar, kapı panelleri
	_box(root, Vector3(0.22, 0.2, 1.1), Vector3(0, base_y - 0.22, -0.05 + cs), dark, Vector3.ZERO, false)
	for sx: float in [0.38, -0.38]:
		_box(root, Vector3(0.5, 0.12, 0.55), Vector3(sx, base_y - 0.3, -0.35 + cs), leather, Vector3.ZERO, false)
		_box(root, Vector3(0.5, 0.65, 0.12), Vector3(sx, base_y + 0.03, -0.66 + cs), leather, Vector3(deg_to_rad(12), 0, 0), false)
	for sx: float in [-1.0, 1.0]:
		var ds := _section_at(body_secs, -0.1 + cs)
		_box(root, Vector3(0.05, 0.32, 1.5), Vector3(sx * (ds[0] - 0.1), base_y - 0.12, -0.1 + cs), dark, Vector3.ZERO, false)
	# A sütunları (gövde renginde) ve tavan döşemesi
	var front_z: float = cab_secs[1][0]
	var top_z: float = cab_secs[3][0]
	var fs := _section_at(cab_secs, front_z)
	var ts := _section_at(cab_secs, top_z)
	for sx: float in [-1.0, 1.0]:
		var a := Vector3(sx * fs[0] * 0.98, fs[1] + 0.02, front_z)
		var b := Vector3(sx * ts[0] * 0.95, ts[2] - 0.03, top_z)
		var pillar := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.05, 0.04, a.distance_to(b))
		pillar.mesh = pm
		pillar.material_override = dark
		root.add_child(pillar)
		pillar.position = (a + b) * 0.5
		pillar.look_at_from_position(pillar.position, b, Vector3.UP)
	var roof_y: float = _section_at(cab_secs, -0.4 + cs)[2] - 0.035
	_box(root, Vector3(1.25, 0.025, 1.3), Vector3(0, roof_y, -0.5 + cs), dark, Vector3.ZERO, false)
	_box(root, Vector3(0.26, 0.06, 0.03), Vector3(0, roof_y - 0.06, top_z + 0.02), dark, Vector3.ZERO, false)
	# Direksiyon simidi: kolon eğimli; "Turn" düğümü direksiyonla döner
	var column := Node3D.new()
	column.position = Vector3(0.38, base_y + 0.06, 0.3 + cs)
	column.rotation = Vector3(deg_to_rad(68), 0, 0)
	root.add_child(column)
	var turn := Node3D.new()
	turn.name = "Turn"
	column.add_child(turn)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.165
	tm.outer_radius = 0.195
	tm.rings = 32
	rim.mesh = tm
	rim.material_override = leather
	turn.add_child(rim)
	for a2: float in [0.0, PI * 0.5, PI]:
		var sp := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.16, 0.02, 0.035)
		sp.mesh = sb
		sp.material_override = alu
		sp.position = Vector3(cos(a2) * 0.09, 0, sin(a2) * 0.09)
		sp.rotation = Vector3(0, -a2, 0)
		turn.add_child(sp)
	var hub := MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 0.06
	hc.bottom_radius = 0.06
	hc.height = 0.04
	hub.mesh = hc
	hub.material_override = dark
	turn.add_child(hub)
	return {"wheel": turn}

## Tekerlek görseli; VehicleWheel3D'nin çocuğu olarak döner. 3.6: alçak profilli yuvarlak omuzlu lastik (döndürülmüş kesit),
## büyük çok kollu jant (çukur yüz, dış dudak), fren diski ve renkli kaliper (kaliper dönmez: tekerleğin dönen düğümüne
## değil, ayrı "Caliper" düğümüne konur; RaceCar bulamazsa birlikte döner, görsel fark küçük).
## 8.8: aracın ve lastiklerin yere değdiği yerde yumuşak koyuluk (F-SPEED Chroma 9.6.0'dan)
static var _temas := {}
static func temas_golgesi(root: Node3D, body: Dictionary, y: float) -> MeshInstance3D:
	var key := str(CarCatalog.wheel_specs(body)) + str(body.get("W", 1.0))
	if not _temas.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/temas_golgesi.gdshader")
		m.render_priority = 3
		m.set_shader_parameter("radius", CarCatalog.wheel_r(body))
		var ad := ["axle_a", "axle_b", "axle_c"]
		var k := 0
		for spec in CarCatalog.wheel_specs(body):
			if float(spec[0]) > 0.0 and k < 3:
				m.set_shader_parameter(ad[k], Vector2(float(spec[0]) * float(body.get("W", 1.0)), float(spec[1])))
				k += 1
		_temas[key] = m
	var pm := PlaneMesh.new()
	pm.size = Vector2(float(body.get("W", 1.0)) * 3.03, float(body.get("L", 1.0)) * 5.96)
	var mi := MeshInstance3D.new()
	mi.name = "Temas"
	mi.mesh = pm
	mi.material_override = _temas[key]
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi

static func build_wheel(wheel: Node3D, radius: float, left: bool, rim_color: Color, design := 0, body := {}, distance_lod:=false) -> void:
	var q := mini(_q(),2)
	var rubber := ShaderMaterial.new()
	rubber.shader=load("res://shaders/car_tire_quality.gdshader")
	rubber.set_shader_parameter("radius",radius)
	rubber.set_shader_parameter("lettering",q>=1)
	rubber.set_shader_parameter("sidewall",_sidewall_texture())
	var rim := StandardMaterial3D.new()
	rim.albedo_color = rim_color
	rim.metallic = 1.0
	rim.roughness = 0.16
	var barrel := StandardMaterial3D.new()
	barrel.albedo_color = rim_color.darkened(0.6)
	barrel.metallic = 0.8
	barrel.roughness = 0.4
	var side := 1.0 if left else -1.0
	var w := 0.26
	# 8.7: gerçek jant modeli (body.jant); jr = jant / lastik yarıçapı. Yoksa eski çizilmiş kollar
	var jant := _jant_mesh(String(body.get("jant", "")))
	var rr := radius * clampf(float(body.get("jr",0.79)),0.68,0.87)
	var segs: int = [32,44,64][q] if not distance_lod else [24,32,44][q]
	# Lastik: kesit (eksen x, yarıçap r) etrafında döndürülür
	var ym := (rr + radius) * 0.5  # yanağın en şişkin yeri
	var prof := [Vector2(w * 0.46, rr), Vector2(w * 0.505, lerpf(rr, ym, 0.6)), Vector2(w * 0.5, lerpf(ym, radius, 0.45)), Vector2(w * 0.47, radius - 0.014),
		Vector2(w * 0.41, radius - 0.002)]
	if _q() >= 1:  # sırttaki su kanalları
		for gx: float in [0.26, 0.09, -0.09, -0.26]:
			prof.append_array([Vector2(w * (gx + 0.028), radius), Vector2(w * (gx + 0.02), radius - 0.009), Vector2(w * (gx - 0.02), radius - 0.009), Vector2(w * (gx - 0.028), radius)])
	prof.append_array([Vector2(-w * 0.41, radius - 0.002), Vector2(-w * 0.47, radius - 0.014), Vector2(-w * 0.5, lerpf(ym, radius, 0.45)), Vector2(-w * 0.505, lerpf(rr, ym, 0.6)), Vector2(-w * 0.46, rr)])
	var tire := _lathe(prof,segs,rubber)
	tire.name="Tire"
	wheel.add_child(tire)
	# Jant namlusu (içi koyu) ve dış dudak
	wheel.add_child(_lathe([Vector2(w * 0.46, rr), Vector2(-w * 0.46, rr)], segs, barrel, true))
	if jant:
		var jm := MeshInstance3D.new()
		jm.name = "Jant"
		jm.mesh = jant
		jm.material_override = rim
		# model dışa +x bakar; sağ tekerde yarım tur döner
		jm.transform = Transform3D(Basis(Vector3.UP, 0.0 if left else PI) * Basis.from_scale(Vector3(w * 0.5 / 0.37, radius, radius)), Vector3.ZERO)
		wheel.add_child(jm)
		_fren(wheel, rr, side, 0.085)
		return
	var lip := MeshInstance3D.new()
	var lm := TorusMesh.new()
	lm.inner_radius = rr - 0.018
	lm.outer_radius = rr + 0.006
	lm.rings = segs
	lm.ring_segments = 8
	lip.mesh = lm
	lip.material_override = rim
	lip.rotation = Vector3(0, 0, PI * 0.5)
	lip.position = Vector3(side * w * 0.45, 0, 0)
	wheel.add_child(lip)
	_fren(wheel, rr, side)
	# Jant yüzü (4.4: araca özgü tasarım). Kollar tek ağda birleştirilir (tek çizim çağrısı).
	var face_x := side * (w * 0.5 - 0.035)
	var spokes := MeshInstance3D.new()
	spokes.name="DetailedSpokes"
	spokes.mesh = _rim_face(design, rr, side, face_x - side * 0.012)
	spokes.material_override = rim
	wheel.add_child(spokes)
	if design == 4:
		# yarış tipi tek merkez somun
		var nut := MeshInstance3D.new()
		var nm := CylinderMesh.new()
		nm.top_radius = rr * 0.13
		nm.bottom_radius = rr * 0.13
		nm.height = 0.07
		nm.radial_segments = 6
		nut.mesh = nm
		nut.material_override = _glow(Color(0.85, 0.08, 0.05), 0.2)
		nut.rotation = Vector3(0, 0, PI * 0.5)
		nut.position = Vector3(face_x + side * 0.01, 0, 0)
		wheel.add_child(nut)
	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = rr * 0.24
	hm.bottom_radius = rr * 0.3
	hm.height = 0.05
	hm.radial_segments = 20
	hub.mesh = hm
	hub.material_override = rim
	hub.rotation = Vector3(0, 0, PI * 0.5 * side)
	hub.position = Vector3(face_x - side * 0.02, 0, 0)
	wheel.add_child(hub)
	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rr * 0.12
	cm.bottom_radius = rr * 0.12
	cm.height = 0.012
	cm.radial_segments = 16
	cap.mesh = cm
	cap.material_override = barrel
	cap.rotation = Vector3(0, 0, PI * 0.5)
	cap.position = Vector3(face_x + side * 0.006, 0, 0)
	wheel.add_child(cap)
	if q>=1 and design!=4:
		var studs := SurfaceTool.new()
		studs.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nut := CylinderMesh.new()
		nut.top_radius=rr*0.038
		nut.bottom_radius=rr*0.045
		nut.height=0.018
		nut.radial_segments=6
		for i in 5:
			var a:=TAU*i/5.0
			studs.append_from(nut,0,Transform3D(Basis(Vector3.BACK,PI*0.5),Vector3(face_x+side*0.018,cos(a)*rr*0.18,sin(a)*rr*0.18)))
		var bolts:=MeshInstance3D.new()
		bolts.name="RimBolts"
		bolts.mesh=studs.commit()
		bolts.material_override=rim
		wheel.add_child(bolts)
	if distance_lod:
		var near_end:float=[18.0,29.0,42.0][q]
		for child in wheel.find_children("*","MeshInstance3D",true,false):
			if child != tire:
				child.visibility_range_end=near_end
				child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mid:=MeshInstance3D.new()
		mid.name="WheelMid"
		var disc:=CylinderMesh.new()
		disc.top_radius=rr*0.98
		disc.bottom_radius=rr*0.98
		disc.height=0.025
		disc.radial_segments=16
		mid.mesh=disc
		mid.material_override=rim
		mid.rotation.z=PI*0.5
		mid.position.x=side*0.10
		mid.visibility_range_begin=near_end
		mid.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wheel.add_child(mid)

## Fren diski ve kaliper (jant kollarının arkasında görünür)
static func _fren(wheel: Node3D, rr: float, side: float, geri := 0.0) -> void:
	var disc_m := ShaderMaterial.new()
	disc_m.shader=load("res://shaders/car_brake_quality.gdshader")
	disc_m.set_shader_parameter("disc_radius",rr*0.86)
	var brake := MeshInstance3D.new()
	var bdm := CylinderMesh.new()
	bdm.top_radius = rr * 0.86
	bdm.bottom_radius = rr * 0.86
	bdm.height = 0.028
	bdm.radial_segments = 24
	brake.name="BrakeDisc"
	brake.mesh = bdm
	brake.material_override = disc_m
	brake.rotation = Vector3(0, 0, PI * 0.5)
	brake.position = Vector3(side * (0.02 - geri), 0, 0)
	wheel.add_child(brake)
	var cal := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(0.07 if geri == 0.0 else 0.05, rr * 0.42, 0.10)
	cal.mesh = cbm
	cal.material_override = _std(Color(0.73,0.055,0.027),0.30,0.34,0.42)
	cal.position = Vector3(side * (0.05 - geri), rr * 0.62, -rr * 0.2)
	cal.rotation = Vector3(-0.3, 0, 0)
	cal.name = "Caliper"
	wheel.add_child(cal)

static var _jant_cache := {}

## 8.7: assets/cars/jant/jant_<ad>.glb içindeki jant ağı (lastik yarıçapı 1, dış yüz +x); yoksa null
static func _jant_mesh(_ad: String) -> Mesh:
	return null

static var _rim_cache := {}

## Grafik kalitesi (GameState otomatik yüklemesi yoksa, ör. geliştirici araçları: 2)
static func _q() -> int:
	var gs: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameState")
	return int(gs.get("quality")) if gs else 2

## Jant kolları: 0 beş çift kol, 1 örgü, 2 türbin kanatları, 3 çok kollu, 4 yarış (10 düz kol), 5 aero disk
static func _rim_face(design: int, rr: float, side: float, fx: float) -> ArrayMesh:
	var key := "%d_%.3f_%d" % [design, rr, int(side)]
	if _rim_cache.has(key):
		return _rim_cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(size: Vector3, ang: float, twist: float, rad: float) -> void:
		var bm := BoxMesh.new()
		bm.size = size
		var basis := Basis(Vector3.RIGHT, ang) * Basis(Vector3.UP, twist)
		var t := Transform3D(basis, Vector3(fx, cos(ang) * rad, sin(ang) * rad))
		st.append_from(bm, 0, t)
	match design:
		1:
			for k in 10:
				var a := TAU * k / 10.0
				add.call(Vector3(0.016, rr * 0.86, 0.02), a + 0.22, 0.0, rr * 0.5)
				add.call(Vector3(0.016, rr * 0.86, 0.02), a - 0.22, 0.0, rr * 0.5)
		2:
			for k in 12:
				var a := TAU * k / 12.0
				add.call(Vector3(0.022, rr * 0.8, 0.05), a, 0.55, rr * 0.52)
		3:
			for k in 15:
				var a := TAU * k / 15.0
				add.call(Vector3(0.02, rr * 0.82, 0.018), a, 0.0, rr * 0.52)
		4:
			for k in 10:
				var a := TAU * k / 10.0
				add.call(Vector3(0.026, rr * 0.84, 0.026), a, 0.0, rr * 0.5)
		5:
			var cm := CylinderMesh.new()
			cm.top_radius = rr * 0.95
			cm.bottom_radius = rr * 0.95
			cm.height = 0.012
			cm.radial_segments = 32
			st.append_from(cm, 0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(fx, 0, 0)))
			for k in 5:
				var a := TAU * k / 5.0
				add.call(Vector3(0.02, rr * 0.5, 0.05), a, 0.9, rr * 0.55)
		_:
			for k in 10:
				var a := TAU * float(k / 2) / 5.0 + (0.12 if k % 2 == 0 else -0.12)
				add.call(Vector3(0.028, rr * 0.82, 0.032), a, 0.0, rr * 0.5)
	var m := st.commit()
	_rim_cache[key] = m
	return m

## Kesit noktalarını (x ekseni boyunca konum, yarıçap) x ekseni etrafında döndürüp kabuk üretir
static func _lathe(prof: Array, segs: int, mat: Material, inward := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for k in segs + 1:
		var a := TAU * k / segs
		for p: Vector2 in prof:
			st.add_vertex(Vector3(p.x, cos(a) * p.y, sin(a) * p.y))
	var n := prof.size()
	for k in segs:
		for i in n - 1:
			var a0 := k * n + i
			var b0 := a0 + n
			# Godot: saat yönü ön yüz
			if not inward:
				st.add_index(a0); st.add_index(b0); st.add_index(a0 + 1)
				st.add_index(a0 + 1); st.add_index(b0); st.add_index(b0 + 1)
			else:
				st.add_index(a0); st.add_index(a0 + 1); st.add_index(b0)
				st.add_index(a0 + 1); st.add_index(b0 + 1); st.add_index(b0)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi

## 8.9: original sponsor and grid numbers (shared OFL font, no external image).
static func _gt_decal(root: Node3D, text: String, pos: Vector3, rot: Vector3, size: float, shade: Color) -> void:
	var sign := Label3D.new()
	sign.text = text
	sign.font_size = 64
	sign.font = load("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")
	sign.pixel_size = size / 64.0
	sign.outline_size = 5
	sign.outline_modulate = Color(0.025, 0.03, 0.035, 0.96)
	sign.modulate = shade
	sign.position = pos
	sign.rotation = rot
	sign.shaded = true
	sign.double_sided = false
	sign.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign.visibility_range_end = 48.0
	root.add_child(sign)

static func _gt_decals(root: Node3D, cb: CarBody, number: int, sponsor: String) -> void:
	var z := 1.42
	var hood_y := cb.top_at(z, 0.0).x + 0.018
	var slope := atan2(cb.top_at(z+0.09, 0.0).x-cb.top_at(z-0.09, 0.0).x, 0.18)
	_gt_decal(root, "%02d" % number, Vector3(0.0, hood_y, z), Vector3(-PI*0.5-slope, 0, PI), 0.36, Color.WHITE)
	_gt_decal(root, sponsor, Vector3(0, cb.deck_center(-2.14)-0.16, -2.295), Vector3(0, PI, 0), 0.10, Color.WHITE)
	_gt_decal(root, "%02d" % number, Vector3(0.58, cb.deck_center(-2.14)-0.12, -2.29), Vector3(0, PI, 0), 0.13, Color(1, 0.87, 0.36))


static var _tire_print: Texture2D
static func _sidewall_texture() -> Texture2D:
	if _tire_print:
		return _tire_print
	var im:=Image.create(256,256,false,Image.FORMAT_L8)
	im.fill(Color.BLACK)
	var fonts:={"K":["10001","10010","10100","11000","10100","10010","10001"],
		"E":["11111","10000","10000","11110","10000","10000","11111"],
		"L":["10000","10000","10000","10000","10000","10000","11111"],
		"V":["10001","10001","10001","10001","10001","01010","00100"],
		"I":["11111","00100","00100","00100","00100","00100","11111"],
		"O":["01110","10001","10001","10001","10001","10001","01110"],
		"N":["10001","11001","10101","10011","10001","10001","10001"]}
	var word:="KELVION"
	for half in 2:
		for i in word.length():
			var glyph:Array=fonts[word[i]]
			for y in 7:
				for x in 5:
					if glyph[y][x]!="1":
						continue
					var theta:float=(float(i*6+x)-20.5)*0.029+half*PI
					var r:float=117.5-y*2.0
					var loc:=Vector2i(roundi(128+sin(theta)*r),roundi(128-cos(theta)*r))
					im.fill_rect(Rect2i(loc-Vector2i.ONE,Vector2i(3,3)).intersection(Rect2i(0,0,256,256)),Color(0.85,0.85,0.85))
	im.generate_mipmaps()
	_tire_print=ImageTexture.create_from_image(im)
	return _tire_print

static func _simple_cabin(root: Node3D, cb: CarBody, _body: Dictionary) -> void:
	var dark:=_std(Color(0.038,0.045,0.052),0.04,0.75)
	var seat:=_std(Color(0.10,0.105,0.12),0.08,0.72)
	var iz:=cb.zb-1.0
	var height:=cb.roof_y(iz)
	var shoulder:=cb.deck_center(iz)
	_box(root,Vector3(1.52,0.08,0.82),Vector3(0,shoulder-0.17,iz),dark,Vector3.ZERO,false)
	for x:float in [-0.39,0.39]:
		_box(root,Vector3(0.40,0.30,0.12),Vector3(x,shoulder+0.04,iz-0.22),seat,Vector3(0.16,0,0),false)
	var helmet:=MeshInstance3D.new()
	helmet.name="DriverSilhouette"
	var sphere:=SphereMesh.new()
	sphere.radius=0.12
	sphere.height=0.25
	sphere.radial_segments=12
	sphere.rings=7
	helmet.mesh=sphere
	helmet.material_override=_std(Color(0.22,0.25,0.27),0.35,0.48)
	helmet.position=Vector3(0.39,minf(height-0.16,shoulder+0.25),iz)
	helmet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(helmet)
