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

## body: CarCatalog gövdesi (boşsa temel coupe). style: {wing 0/1/2, neon Color (a=0 yok)}.
## Kök düğüm L/W/H ile ölçeklenir; tekerlekler ayrı (VehicleWheel3D) olduğu için etkilenmez.
static func build(root: Node3D, color: Color, with_lights: bool, body: Dictionary = {}, style: Dictionary = {}) -> Dictionary:
	var paint := paint_material(color)
	var plain := paint_plain(color)
	var body_secs := body_sections(body)
	var cab_secs := cabin_sections(body)
	# 4.1 (sahip: NFS'teki spor arabalar gibi): daha keskin omuz ve köşeler
	var expo: float = maxf(float(body.get("expo", 3.2)) * 1.3, 3.6)
	var wing: int = int(style.get("wing", body.get("wing", 2)))
	var neon: Color = style.get("neon", Color(0, 0, 0, 0))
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

	# 3.3 kaplama: gövde kutusu kesitlerden
	var bb := Vector4(0.0, 99.0, -99.0, 0.0)
	for sec in body_secs:
		bb.x = maxf(bb.x, sec[1])
		bb.y = minf(bb.y, sec[2])
		bb.z = maxf(bb.z, sec[3])
		bb.w = maxf(bb.w, absf(sec[0]))
	paint.set_shader_parameter("body_box", bb)
	paint.set_shader_parameter("livery", int(style.get("livery", 0)))
	paint.set_shader_parameter("livery_color", style.get("lcolor", Color.WHITE))
	var body_mi := MeshInstance3D.new()
	body_mi.name = "Body"
	var hi := GameState.quality >= 3
	body_mi.mesh = _loft(body_secs, 48 if hi else 28, expo, false)
	body_mi.material_override = paint
	root.add_child(body_mi)
	var cabin := MeshInstance3D.new()
	cabin.name = "Cabin"
	cabin.mesh = _loft(cab_secs, 32 if hi else 20, 3.0, true)
	# 4.0: camlar ve gövde renginde sütunlar tek gölgelendiricide (UV.y = z)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/car_glass.gdshader")
	gm.set_shader_parameter("paint_color", color)
	gm.set_shader_parameter("z_front", cab_secs[0][0])
	gm.set_shader_parameter("z_rear", cab_secs[cab_secs.size() - 1][0])
	gm.set_shader_parameter("doors", float(body.get("doors", 2)))
	cabin.material_override = gm
	root.add_child(cabin)
	# 4.2: ayrı tavan paneli kaldırıldı (tavan zaten cam gölgelendiricisinde gövde renginde; panel ön camın üstünde şerit yapıyordu)

	# 3.6 (sahip: "gerçek spor arabalara benzesin, oyuncak gibi değil"): farlar, stoplar, hava girişleri gövde yüzeyine
	# oturan ince yamalar (kutu değil); aynalar ayaklı damla gövde; ön/arka yüz panelleri düz kapakla aynı hizada.
	var ex := clampf(3.2 / maxf(expo, 1.0), 0.6, 1.5)
	var front: Array = body_secs[0]
	var back: Array = body_secs[body_secs.size() - 1]
	# Ön ayırıcı (burnun altında), yan etekler
	_box(root, Vector3(1.5, 0.035, 0.34), Vector3(0, front[2] - 0.08, front[0] - 0.2), carbon)
	for sx: float in [-1.0, 1.0]:
		var sk := _section_at(body_secs, 0.0)
		_box(root, Vector3(0.04, 0.06, 1.7), Vector3(sx * sk[0] * 0.9, sk[1] + 0.035, 0.0), carbon)
		# Ayna: kapı üstünde ayak + damla gövde
		var mz: float = 0.66 + float(body.get("cab", 0.0))
		var bsec := _section_at(body_secs, mz)
		var csec := _section_at(cab_secs, mz)
		var mx: float = csec[0] + 0.17
		var my: float = bsec[1] + (bsec[2] - bsec[1]) * _prof_h(mx / maxf(bsec[0], 0.01), ex)
		_box(root, Vector3(0.1, 0.06, 0.04), Vector3(sx * (mx - 0.05), my + 0.03, mz), carbon, Vector3(0, 0, sx * 0.3), false)
		var mirror := MeshInstance3D.new()
		var mm := SphereMesh.new()
		mm.radius = 0.075
		mm.height = 0.11
		mm.radial_segments = 16
		mm.rings = 8
		mirror.mesh = mm
		mirror.material_override = plain
		mirror.scale = Vector3(1.25, 0.75, 1.0)
		mirror.position = Vector3(sx * (mx + 0.03), my + 0.08, mz - 0.03)
		mirror.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mirror)
	# Arka yan hava girişleri (kapı arkasında), ön köşe girişleri
	_patch(root, body_secs, ex, -0.6, -0.97, 0.26, 0.5, carbon, 0.004)
	_patch(root, body_secs, ex, front[0] - 0.36, front[0] - 0.02, 0.04, 0.4, carbon, 0.004)
	# Spoiler: 0 yok, 1 bagaj üstü dudak, 2 büyük yarış kanadı (ince profil, uç plakaları)
	var trunk_y: float = body_secs[body_secs.size() - 3][3]
	if wing == 2:
		for sx: float in [-0.5, 0.5]:
			_box(root, Vector3(0.03, 0.22, 0.12), Vector3(sx, trunk_y + 0.1, -2.02), carbon, Vector3(deg_to_rad(-10), 0, 0))
		_box(root, Vector3(1.72, 0.025, 0.3), Vector3(0, trunk_y + 0.22, -2.06), carbon, Vector3(deg_to_rad(-7), 0, 0))
		_box(root, Vector3(1.72, 0.02, 0.08), Vector3(0, trunk_y + 0.255, -2.2), carbon, Vector3(deg_to_rad(-25), 0, 0))
		for sx: float in [-1.0, 1.0]:
			_box(root, Vector3(0.012, 0.14, 0.36), Vector3(sx * 0.865, trunk_y + 0.21, -2.07), carbon)
	elif wing == 1:
		var lip := _section_at(body_secs, -2.12)
		_box(root, Vector3(lip[0] * 1.5, 0.02, 0.16), Vector3(0, lip[2] + 0.015, -2.12), carbon, Vector3(deg_to_rad(-12), 0, 0))

	# Farlar: ön köşelere doğru geriye kıvrılan LED yaması + üstünde gündüz farı çizgisi
	var head := _glow(Color(0.85, 0.93, 1.0), 6.0)
	var drl := _glow(Color(0.55, 0.85, 1.0), 5.0)
	var lens_m := StandardMaterial3D.new()
	lens_m.albedo_color = Color(0.03, 0.035, 0.045)
	lens_m.metallic = 0.6
	lens_m.roughness = 0.08
	_patch(root, body_secs, ex, front[0] - 0.56, front[0] - 0.04, 0.48, 0.8, lens_m, 0.004)
	_patch(root, body_secs, ex, front[0] - 0.22, front[0] - 0.07, 0.55, 0.68, head, 0.007)
	_patch(root, body_secs, ex, front[0] - 0.4, front[0] - 0.26, 0.55, 0.68, head, 0.007)
	_patch(root, body_secs, ex, front[0] - 0.54, front[0] - 0.08, 0.72, 0.755, drl, 0.008)
	# Ön yüz (düz burun kapağı): ızgara paneli, kapakla aynı hizada
	var fw: float = front[1] * pow(_prof_x(0.5), ex)
	# 4.2: büyük koyu alt hava girişi (ızgara çıtalı) + iki yan giriş: burun tek renk sabun kalıbı gibi görünmesin
	var nh: float = front[3] - front[2]
	var grille := StandardMaterial3D.new()
	grille.albedo_color = Color(0.012, 0.012, 0.014)
	grille.roughness = 0.6
	_box(root, Vector3(fw * 1.25, nh * 0.6, 0.012), Vector3(0, front[2] + nh * 0.36, front[0] + 0.004), grille, Vector3.ZERO, false)
	for k in 3:
		_box(root, Vector3(fw * 1.22, 0.008, 0.016), Vector3(0, front[2] + nh * (0.17 + 0.13 * k), front[0] + 0.008), carbon, Vector3.ZERO, false)
	_box(root, Vector3(fw * 1.29, 0.012, 0.014), Vector3(0, front[2] + nh * 0.67, front[0] + 0.009), chrome, Vector3.ZERO, false)
	# Stop lambaları: arka köşe yamaları + kapak üstünde tam genişlik şerit
	# 4.1: koyu füme lens bandı + içinde parlak LED çizgileri (kırmızı boyada da seçilir)
	var tail := _glow(Color(1.0, 0.02, 0.02), 7.0)
	_patch(root, body_secs, ex, back[0] + 0.46, back[0] + 0.02, 0.58, 0.86, lens_m, 0.006)
	_patch(root, body_secs, ex, back[0] + 0.4, back[0] + 0.03, 0.66, 0.74, tail, 0.01)
	var bh: float = back[3] - back[2]
	var bw: float = back[1] * pow(_prof_x(0.78), ex)
	_box(root, Vector3(bw * 2.0, bh * 0.2, 0.01), Vector3(0, back[2] + bh * 0.72, back[0] - 0.004), lens_m, Vector3.ZERO, false)
	_box(root, Vector3(bw * 2.0, 0.035, 0.01), Vector3(0, back[2] + bh * 0.72, back[0] - 0.01), tail, Vector3.ZERO, false)
	_box(root, Vector3(bw * 2.0, bh * 0.3, 0.008), Vector3(0, back[2] + bh * 0.2, back[0] - 0.003), carbon, Vector3.ZERO, false)
	# Egzoz çıkışları (difüzör içinde, kısa)
	var exhausts: Array[Vector3] = []
	var dark_hole := _glow(Color(0.02, 0.01, 0.01), 0.0)
	for sx: float in [-0.46, -0.32, 0.32, 0.46]:
		var exm := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.05
		cm.height = 0.08
		exm.mesh = cm
		exm.material_override = chrome
		var ey: float = back[2] + bh * 0.16
		exm.position = Vector3(sx, ey, back[0] - 0.02)
		exm.rotation = Vector3(PI * 0.5, 0, 0)
		root.add_child(exm)
		_box(root, Vector3(0.07, 0.07, 0.01), Vector3(sx, ey, back[0] - 0.062), dark_hole, Vector3.ZERO, false)
		exhausts.append(Vector3(sx, ey, back[0] - 0.1))
	# Plaka
	_box(root, Vector3(0.5, 0.11, 0.008), Vector3(0, back[2] + bh * 0.5, back[0] - 0.006), Track.pbr(Color(0.92, 0.92, 0.88), 0.5), Vector3.ZERO, false)

	# Yarış şeritleri (açık renkte siyah, koyu renkte beyaz)
	var stripe_col := Color(0.05, 0.05, 0.06) if color.get_luminance() > 0.6 else Color(0.93, 0.94, 0.96)
	var stripe := StandardMaterial3D.new()
	stripe.albedo_color = stripe_col
	stripe.roughness = 0.22
	stripe.metallic = 0.2
	stripe.clearcoat_enabled = true
	stripe.clearcoat_roughness = 0.04
	# Yarış şeritleri yalnız büyük kanatlı (yarış) gövdede; sokak araçları sade boya (oyuncak görünümünü azaltır)
	if wing == 2 and bool(style.get("stripes", false)):
		_stripes(root, stripe)
	# Arka difüzör kanatçıkları
	for k in 5:
		_box(root, Vector3(0.02, 0.09, 0.3), Vector3(-0.5 + k * 0.25, back[2] - 0.02, back[0] + 0.14), carbon, Vector3.ZERO, false)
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
	# Gerçekçilik ayrıntıları: koyu çamurluk içleri, kapı çizgileri ve kolları
	var liner := StandardMaterial3D.new()
	liner.albedo_color = Color(0.015, 0.015, 0.018)
	liner.roughness = 0.95
	for wp: Vector3 in [Vector3(0.8, 0.35, 1.38), Vector3(-0.8, 0.35, 1.38), Vector3(0.82, 0.35, -1.33), Vector3(-0.82, 0.35, -1.33)]:
		var arch := MeshInstance3D.new()
		var am := CylinderMesh.new()
		var lr := clampf(_section_at(body_secs, wp.z)[2] - wp.y - 0.04, 0.24, 0.41)
		am.top_radius = lr
		am.bottom_radius = lr
		am.height = 0.16
		am.radial_segments = 24
		arch.mesh = am
		arch.material_override = liner
		arch.rotation = Vector3(0, 0, PI * 0.5)
		arch.position = wp
		arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(arch)
	var seam := StandardMaterial3D.new()
	seam.albedo_color = Color(0.02, 0.02, 0.025)
	var cab_shift: float = body.get("cab", 0.0)
	for sx: float in [-1.0, 1.0]:
		var seams: Array = [0.95 + cab_shift, -0.72 + cab_shift]
		if int(body.get("doors", 2)) == 4:
			seams = [1.0 + cab_shift, 0.02 + cab_shift, -0.95 + cab_shift]
			var fh := _section_at(body_secs, 0.5 + cab_shift)
			_box(root, Vector3(0.025, 0.035, 0.18), Vector3(sx * (fh[0] + 0.01), fh[2] - 0.12, 0.5 + cab_shift), chrome, Vector3.ZERO, false)
		for zz: float in seams:
			var sec := _section_at(body_secs, zz)
			_box(root, Vector3(0.012, maxf(sec[2] - sec[1] - 0.12, 0.1), 0.012), Vector3(sx * (sec[0] + 0.002), (sec[1] + sec[2]) * 0.5 + 0.03, zz), seam, Vector3.ZERO, false)
		var hs := _section_at(body_secs, -0.45 + cab_shift)
		_box(root, Vector3(0.025, 0.035, 0.18), Vector3(sx * (hs[0] + 0.01), hs[2] - 0.12, -0.45 + cab_shift), chrome, Vector3.ZERO, false)
	var interior := {}
	if with_lights:
		interior = build_interior(root, body_secs, cab_secs, body, plain)
	var lights := {}
	if with_lights:
		for sx: float in [-0.6, 0.6]:
			var sl := SpotLight3D.new()
			sl.light_color = Color(0.9, 0.95, 1.0)
			sl.light_energy = 9.0
			sl.spot_range = 60.0
			sl.spot_angle = 26.0
			sl.spot_attenuation = 0.8
			sl.shadow_enabled = GameState.quality >= 2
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
	# 3.8: gövde en az 0,95 yükseklikte (daha alçakta lastiğin üstü çamurluktan çıkıyordu); alçaklık kabinle verilir
	var hs: float = body.get("H", 1.0)
	root.scale = Vector3(body.get("W", 1.0), maxf(hs, 0.95), body.get("L", 1.0))
	var sc := root.scale
	var ex_scaled: Array[Vector3] = []
	for e in exhausts:
		ex_scaled.append(e * sc)
	return {"paint": paint, "tail": tail, "exhausts": ex_scaled, "lights": lights, "steering_wheel": interior.get("wheel")}

## Araç içi (yalnız oyuncu): torpido, gösterge ışığı, dönen direksiyon simidi, A sütunları, tavan döşemesi, kapılar, koltuklar.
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
static func build_wheel(wheel: Node3D, radius: float, left: bool, rim_color: Color) -> void:
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.028, 0.028, 0.032)
	rubber.roughness = 0.85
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
	var rr := radius * 0.79  # 4.0: büyük jant, ince yanak (alçak profil lastik)
	var segs := 40 if GameState.quality >= 2 else 28
	# Lastik: kesit (eksen x, yarıçap r) etrafında döndürülür
	var prof := [Vector2(w * 0.5, rr), Vector2(w * 0.5, radius - 0.045), Vector2(w * 0.47, radius - 0.016),
		Vector2(w * 0.4, radius - 0.002), Vector2(-w * 0.4, radius - 0.002), Vector2(-w * 0.47, radius - 0.016),
		Vector2(-w * 0.5, radius - 0.045), Vector2(-w * 0.5, rr)]
	wheel.add_child(_lathe(prof, segs, rubber))
	# Jant namlusu (içi koyu) ve dış dudak
	wheel.add_child(_lathe([Vector2(w * 0.46, rr), Vector2(-w * 0.46, rr)], segs, barrel, true))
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
	# Fren diski + kaliper (jant kollarının arkasında görünür)
	var disc_m := StandardMaterial3D.new()
	disc_m.albedo_color = Color(0.42, 0.43, 0.45)
	disc_m.metallic = 0.85
	disc_m.roughness = 0.32
	var brake := MeshInstance3D.new()
	var bdm := CylinderMesh.new()
	bdm.top_radius = rr * 0.86
	bdm.bottom_radius = rr * 0.86
	bdm.height = 0.028
	bdm.radial_segments = 24
	brake.mesh = bdm
	brake.material_override = disc_m
	brake.rotation = Vector3(0, 0, PI * 0.5)
	brake.position = Vector3(side * 0.02, 0, 0)
	wheel.add_child(brake)
	var cal := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(0.07, rr * 0.5, 0.11)
	cal.mesh = cbm
	cal.material_override = _glow(Color(0.85, 0.08, 0.05), 0.25)
	cal.position = Vector3(side * 0.05, rr * 0.62, -rr * 0.2)
	cal.rotation = Vector3(-0.3, 0, 0)
	cal.name = "Caliper"
	wheel.add_child(cal)
	# Jant yüzü: 5 çift kol (10), göbekten dudağa, dışa doğru incelen çukur yüz
	var face_x := side * (w * 0.5 - 0.035)
	for k in 10:
		var spoke := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.028, rr * 0.82, 0.032)
		spoke.mesh = sm
		spoke.material_override = rim
		var ang := TAU * float(k / 2) / 5.0 + (0.12 if k % 2 == 0 else -0.12)
		spoke.position = Vector3(face_x - side * 0.012, cos(ang) * rr * 0.5, sin(ang) * rr * 0.5)
		spoke.rotation = Vector3(ang, 0, 0)
		wheel.add_child(spoke)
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
