class_name CarVisual
extends RefCounted
## Prosedürel spor coupe: kesitlerden örülmüş (loft) pürüzsüz gövde, cam kabin, jantlar, farlar, spoiler.
## Araç ön yüzü +Z, sol taraf +X.

# z, yarı genişlik, alt, üst
## Gerçek oranlar (2.2.0): çamurluk kavisleri tekerleğin üstünde (lastik ~%85 görünür), ön/arka çamurluk tümsekleri,
## geniş arka iz. Yarış içinde gövde görseli 5 cm aşağıda (VISUAL_DROP); tekerlek merkezi gövdeye göre ~0,29 m.
const BODY := [
	[2.31, 0.62, 0.22, 0.40],
	[2.24, 0.80, 0.14, 0.47],
	[2.08, 0.92, 0.12, 0.55],
	[1.88, 1.00, 0.16, 0.64],
	[1.70, 1.05, 0.50, 0.71],
	[1.52, 1.075, 0.64, 0.745],
	[1.38, 1.08, 0.67, 0.75],
	[1.24, 1.07, 0.645, 0.75],
	[1.06, 1.03, 0.495, 0.745],
	[0.88, 0.98, 0.14, 0.74],
	[0.50, 0.95, 0.12, 0.745],
	[0.00, 0.94, 0.12, 0.755],
	[-0.50, 0.96, 0.12, 0.77],
	[-0.86, 1.01, 0.14, 0.79],
	[-1.03, 1.06, 0.50, 0.81],
	[-1.19, 1.095, 0.645, 0.82],
	[-1.33, 1.10, 0.67, 0.825],
	[-1.47, 1.095, 0.645, 0.825],
	[-1.64, 1.06, 0.49, 0.82],
	[-1.86, 1.01, 0.18, 0.80],
	[-2.06, 0.95, 0.17, 0.78],
	[-2.20, 0.88, 0.21, 0.74],
	[-2.29, 0.78, 0.29, 0.68],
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
				var p1 := Vector3(xi, _top_y(qa[0], qa[1], qa[2], xi, expo, top) + lift, za)
				var p2 := Vector3(xo, _top_y(qa[0], qa[1], qa[2], xo, expo, top) + lift, za)
				var p3 := Vector3(xo, _top_y(qb[0], qb[1], qb[2], xo, expo, top) + lift, zb)
				var p4 := Vector3(xi, _top_y(qb[0], qb[1], qb[2], xi, expo, top) + lift, zb)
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

static func _ring(st: SurfaceTool, z: float, hw: float, y0: float, y1: float, seg: int, expo: float, top_only: bool) -> void:
	if not top_only:
		var pts := _profile_points(seg)
		# expo: yüksek = daha köşeli (muscle), düşük = daha yuvarlak
		var ex := clampf(3.2 / maxf(expo, 1.0), 0.6, 1.5)
		for k in seg:
			var q: Vector2 = pts[k]
			st.set_uv(Vector2(float(k) / seg, z))
			st.add_vertex(Vector3(signf(q.x) * pow(absf(q.x), ex) * hw, y0 + (y1 - y0) * q.y, z))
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
			y1 -= nose * (z - 1.0) / 1.3
		elif z < -1.0:
			y1 += tail * (-z - 1.0) / 1.3
		out.append([z, sec[1], sec[2], maxf(y1, sec[2] + 0.08)])
	return out

static func cabin_sections(body: Dictionary) -> Array:
	var shift: float = body.get("cab", 0.0)
	var ch: float = body.get("cab_h", 1.0)
	var out := []
	for sec in CABIN:
		# Dar, basık cam kabin (tumblehome): gövdeden belirgin daha dar
		out.append([sec[0] + shift, sec[1] * 0.86, sec[2], sec[2] + (sec[3] - sec[2]) * ch * 0.94])
	return out

## body: CarCatalog gövdesi (boşsa temel coupe). style: {wing 0/1/2, neon Color (a=0 yok)}.
## Kök düğüm L/W/H ile ölçeklenir; tekerlekler ayrı (VehicleWheel3D) olduğu için etkilenmez.
static func build(root: Node3D, color: Color, with_lights: bool, body: Dictionary = {}, style: Dictionary = {}) -> Dictionary:
	var paint := paint_material(color)
	var plain := paint_plain(color)
	var body_secs := body_sections(body)
	var cab_secs := cabin_sections(body)
	var expo: float = body.get("expo", 3.2)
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
	cabin.material_override = glass
	root.add_child(cabin)
	# Gövde renginde tavan paneli (A/C sütunları hissi)
	var roof_secs := []
	for sec in cab_secs.slice(1, 8):
		roof_secs.append([sec[0] - 0.03, sec[1] * 0.9, sec[3] - 0.07, sec[3] + 0.012])
	var roof := MeshInstance3D.new()
	roof.mesh = _loft(roof_secs, 16, 3.0, true)
	roof.material_override = paint
	root.add_child(roof)

	# Ön tampon ayırıcı, arka difüzör, yan etekler
	_box(root, Vector3(1.6, 0.05, 0.3), Vector3(0, 0.12, 2.1), carbon)
	_box(root, Vector3(1.7, 0.16, 0.3), Vector3(0, 0.22, -2.18), carbon)
	for sx: float in [-1.0, 1.0]:
		_box(root, Vector3(0.06, 0.07, 1.75), Vector3(sx * 0.95, 0.15, 0.02), carbon)
		# Ayna (kabinin ön ayağında; kabin kaydıkça o da kayar)
		var mz: float = 0.62 + float(body.get("cab", 0.0))
		_box(root, Vector3(0.16, 0.09, 0.2), Vector3(sx * 0.9, _section_at(body_secs, mz)[2] + 0.08, mz), plain)
		# Yan hava girişi
		_box(root, Vector3(0.03, 0.08, 0.36), Vector3(sx * 0.985, 0.47, -0.55), carbon, Vector3.ZERO, false)
	# Spoiler: 0 yok, 1 bagaj üstü küçük kanat, 2 büyük yarış kanadı
	var trunk_y: float = body_secs[body_secs.size() - 3][3]
	if wing == 2:
		for sx: float in [-0.55, 0.55]:
			_box(root, Vector3(0.05, 0.2, 0.1), Vector3(sx, trunk_y + 0.1, -2.0), carbon)
		_box(root, Vector3(1.7, 0.04, 0.28), Vector3(0, trunk_y + 0.21, -2.04), carbon, Vector3(deg_to_rad(-6), 0, 0))
		for sx: float in [-0.93, 0.93]:
			_box(root, Vector3(0.025, 0.12, 0.32), Vector3(sx * 0.92, trunk_y + 0.2, -2.04), carbon)
	elif wing == 1:
		_box(root, Vector3(1.55, 0.05, 0.2), Vector3(0, trunk_y + 0.03, -2.16), carbon, Vector3(deg_to_rad(-14), 0, 0))
	# Kaput üstü hava kanalı
	_box(root, Vector3(0.5, 0.025, 0.55), Vector3(0, _section_at(body_secs, 1.35)[2] + 0.005, 1.35), carbon, Vector3(deg_to_rad(3), 0, 0), false)

	# Farlar (ince, açılı LED şeritler) ve ön ızgara
	var head := _glow(Color(0.85, 0.93, 1.0), 6.0)
	for sx: float in [-1.0, 1.0]:
		_box(root, Vector3(0.46, 0.06, 0.08), Vector3(sx * 0.6, 0.47, 2.18), head, Vector3(0, sx * deg_to_rad(-14), 0), false)
		_box(root, Vector3(0.3, 0.025, 0.06), Vector3(sx * 0.62, 0.41, 2.2), _glow(Color(0.4, 0.8, 1.0), 4.0), Vector3(0, sx * deg_to_rad(-14), 0), false)
	_box(root, Vector3(0.9, 0.12, 0.04), Vector3(0, 0.3, 2.25), carbon, Vector3.ZERO, false)
	# Stop lambası: tam genişlik şerit
	var tail := _glow(Color(1.0, 0.04, 0.05), 2.5)
	_box(root, Vector3(1.62, 0.05, 0.04), Vector3(0, 0.6, -2.29), tail, Vector3.ZERO, false)
	for sx: float in [-1.0, 1.0]:
		_box(root, Vector3(0.34, 0.09, 0.05), Vector3(sx * 0.68, 0.6, -2.28), tail, Vector3.ZERO, false)
	# Egzoz çıkışları
	var exhausts: Array[Vector3] = []
	for sx: float in [-0.46, -0.32, 0.32, 0.46]:
		var ex := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.055
		cm.bottom_radius = 0.055
		cm.height = 0.18
		ex.mesh = cm
		ex.material_override = chrome
		ex.position = Vector3(sx, 0.24, -2.29)
		ex.rotation = Vector3(PI * 0.5, 0, 0)
		root.add_child(ex)
		exhausts.append(Vector3(sx, 0.24, -2.4))
	# Plaka
	_box(root, Vector3(0.52, 0.12, 0.01), Vector3(0, 0.42, -2.3), Track.pbr(Color(0.92, 0.92, 0.88), 0.5), Vector3.ZERO, false)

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
	# Ön hava girişleri (orta ızgara + yan girişler, ön dudak)
	_box(root, Vector3(0.86, 0.13, 0.08), Vector3(0, 0.27, 2.24), carbon, Vector3(deg_to_rad(-12), 0, 0), false)
	for sx: float in [-1.0, 1.0]:
		_box(root, Vector3(0.3, 0.1, 0.08), Vector3(sx * 0.62, 0.24, 2.17), carbon, Vector3(0, sx * deg_to_rad(-18), 0), false)
		# Yan kanat çizgisi (krom)
		_box(root, Vector3(0.012, 0.018, 1.5), Vector3(sx * 0.958, 0.52, -0.05), chrome, Vector3.ZERO, false)
		# Pencere alt krom çıtası
		_box(root, Vector3(0.012, 0.012, 1.7), Vector3(sx * 0.86 * _section_at(cab_secs, -0.4)[0] / 0.86, _section_at(cab_secs, -0.4)[1] + 0.005, -0.4), chrome, Vector3(0, sx * deg_to_rad(1.5), 0), false)
	# Arka difüzör kanatçıkları
	for k in 5:
		_box(root, Vector3(0.025, 0.12, 0.28), Vector3(-0.5 + k * 0.25, 0.17, -2.16), carbon, Vector3.ZERO, false)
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
	for wp: Vector3 in [Vector3(0.9, 0.35, 1.38), Vector3(-0.9, 0.35, 1.38), Vector3(0.92, 0.35, -1.33), Vector3(-0.92, 0.35, -1.33)]:
		var arch := MeshInstance3D.new()
		var am := CylinderMesh.new()
		am.top_radius = 0.43
		am.bottom_radius = 0.43
		am.height = 0.26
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
		for zz: float in [0.95 + cab_shift, -0.72 + cab_shift]:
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
	root.scale = Vector3(body.get("W", 1.0), body.get("H", 1.0), body.get("L", 1.0))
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
	tm.radial_segments = 48 if GameState.quality >= 3 else 32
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
	# Fren diski (jantların arkasında)
	var disc_m := StandardMaterial3D.new()
	disc_m.albedo_color = Color(0.45, 0.46, 0.48)
	disc_m.metallic = 0.8
	disc_m.roughness = 0.35
	var brake := MeshInstance3D.new()
	var bdm := CylinderMesh.new()
	bdm.top_radius = radius * 0.56
	bdm.bottom_radius = radius * 0.56
	bdm.height = 0.025
	brake.mesh = bdm
	brake.material_override = disc_m
	brake.rotation = Vector3(0, 0, PI * 0.5)
	brake.position = Vector3(side * 0.1, 0, 0)
	wheel.add_child(brake)
	var n_spokes := 10 if GameState.quality >= 2 else 5
	for k in n_spokes:
		var spoke := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.03, radius * 0.62, 0.055)
		spoke.mesh = sm
		spoke.material_override = rim
		var a := TAU * k / float(n_spokes)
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
