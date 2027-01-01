class_name Dunya
extends RefCounted
## 8.6 gündüz dünyası: araclar/dunya/*.py ile üretilen pisti (assets/dunya/<id>.glb + .json) kurar; gök, güneş, malzemeler,
## ağaç çoklu ağları, çarpışma. Pist verisi (merkez çizgi, bariyer uzaklığı, bordür, çakıl) Track'e yazılır.

const K := "res://assets/dunya/"
const G := "res://shaders/dunya/"
static var _veri := {}
static var _mat := {}

static func veri(id: String) -> Dictionary:
	if not _veri.has(id):
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(K + id + ".json"))
		for k: String in j.keys():
			if j[k] is String:
				j[k] = Marshalls.base64_to_raw(j[k]).to_float32_array()
		_veri[id] = j
	return _veri[id]

## Seçim kartları için sade pist çizgisi (x, z)
static func cizgi(id: String) -> Array:
	var p: PackedFloat32Array = veri(id)["P"]
	var o := []
	for i in range(0, p.size() / 3, 40):
		o.append(Vector2(p[i * 3], p[i * 3 + 2]))
	return o

static func _v3(a: PackedFloat32Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	o.resize(a.size() / 3)
	for i in o.size():
		o[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	return o

## Merkez çizgi ve sürüş verisi
static func yol_verisi(t: Track) -> void:
	var j := veri(str(t.layout["dunya"]))
	t.points = _v3(j["P"])
	t.tangents = _v3(j["T"])
	t.rights = _v3(j["R"])
	t.radii = j["yaricap"]
	t.target_speed = j["hiz"]
	t.length = float(j["uzunluk"])
	t.road_w = float(j["en"])
	t.wall_r = j["sag"]
	t.wall_l = j["sol"]
	t.kerb_r = j["bordur_sag"]
	t.kerb_l = j["bordur_sol"]
	t.ideal = j["ideal"]

static func _sm(ad: String, p: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(G + ad + ".gdshader")
	for k: String in p:
		m.set_shader_parameter(k, p[k])
	return m

static func _tx(ad: String) -> Texture2D:
	return load(K + ad)

static func golge_uzakligi() -> float:
	return [55.0, 65.0, 90.0, 120.0, 140.0][clampi(GameState.quality, 0, 4)]

static func malzemeler(id: String) -> Dictionary:
	var gu := golge_uzakligi() if GameState.quality > 0 and not GameState.low_gpu else 0.5
	var gr := _tx("gurultu.png")
	var ay: Dictionary = AYAR.get(id, AYAR["koru"])
	var otoyol := bool(ay.get("otoyol", false))
	var m := {}
	m["yol"] = _sm("yol", {"doku": _tx("asfalt.jpg"), "doku_n": _tx("asfalt_n.jpg"), "gur": gr, "yari": float(veri(id)["en"]) * 0.5, "cizgi": 1 if otoyol else 0, "golge_uzak": gu, "ucuz": GameState.quality < 1})
	if id == "samandere":
		m["yol"].set_shader_parameter("cizgi", 2)
		m["yol"].set_shader_parameter("ton", Vector3(3.55, 3.94, 4.42))
		m["yol"].set_shader_parameter("puruz", 0.57)
		m["yol"].set_shader_parameter("ucuz", GameState.quality == 0 or GameState.low_gpu)
	var z := {"cim": _tx("cim.jpg"), "cim_n": _tx("cim_n.jpg"), "cakil": _tx("cakil.jpg"), "kuru": _tx("kuru.jpg"), "gur": gr, "golge_uzak": gu}
	m["kenar"] = _sm("zemin", z)
	m["arazi"] = _sm("zemin", z)
	m["arazi"].set_shader_parameter("arazi", true)
	for k: String in ["kenar", "arazi"]:
		m[k].set_shader_parameter("kuruluk", float(ay.get("kuruluk", 0.0)))
		if ay.has("kuru_ton"):
			m[k].set_shader_parameter("kuru_ton", ay["kuru_ton"])
		if ay.has("zemin"):
			m[k].set_shader_parameter("cim", _tx(ay["zemin"] + ".jpg"))
			m[k].set_shader_parameter("cim_n", _tx(ay["zemin"] + "_n.jpg"))
			m[k].set_shader_parameter("cim_ton", ay["zemin_ton"])
			m[k].set_shader_parameter("sehir", true)
	if ay.has("kaya_ton"):
		m["arazi"].set_shader_parameter("kayalik", true)
		m["arazi"].set_shader_parameter("kaya", _tx("kaya.jpg"))
		m["arazi"].set_shader_parameter("kaya_n", _tx("kaya_n.jpg"))
		m["arazi"].set_shader_parameter("kaya_ton", ay["kaya_ton"])
		m["arazi"].set_shader_parameter("kaya_gri", float(ay.get("kaya_gri", 0.0)))
	if id in ["daglar", "otoban", "kiyi", "akcakoca"]:
		m["levha"] = _sm("dokulu", {"doku": _tx("levha.jpg"), "golge_uzak": gu, "puruz": 0.35, "ton": Vector3(1.1, 1.1, 1.1)})
	if id == "merkez":
		for k in 6:
			m["cephe%d" % k] = _sm("cephe", {"doku": _tx("cephe%d.jpg" % k), "doku_n": _tx("cephe%d_n.jpg" % k), "doku_r": _tx("cephe%d_r.jpg" % k), "golge_uzak": gu})
	if id in ["liman", "havalimani"]:
		m["konteyner"] = _sm("dokulu", {"doku": _tx("konteyner.jpg"), "doku_n": _tx("konteyner_n.jpg"), "derin": 1.0, "golge_uzak": gu, "puruz": 0.55, "ton": Vector3(1.25, 1.25, 1.25)})
		m["sac"] = m["konteyner"]
	if id in ["liman", "kiyi", "akcakoca"]:
		m["su"] = _sm("su", {"gur": gr})
	if id == "havalimani":
		m["apron"] = _sm("dokulu", {"doku": _tx("asfalt.jpg"), "doku_n": _tx("asfalt_n.jpg"), "olcek": 0.22, "derin": 0.6, "golge_uzak": gu, "puruz": 0.85, "ton": Vector3(6.2, 6.3, 6.4)})
	m["cambina"] = _sm("renk", {"gur": gr, "golge_uzak": gu, "puruz": 0.08, "metal": 0.6, "kir": 0.0, "ton": Vector3(0.06, 0.08, 0.10)})
	m["bordur"] = _sm("bordur", {"gur": gr, "golge_uzak": gu})
	m["renk"] = _sm("renk", {"gur": gr, "golge_uzak": gu})
	m["celik"] = _sm("renk", {"gur": gr, "golge_uzak": gu, "puruz": 0.42, "metal": 0.55, "kir": 0.45, "ton": Vector3(0.36, 0.37, 0.39)})
	m["beton"] = _sm("renk", {"gur": gr, "golge_uzak": gu, "puruz": 0.85, "kir": 0.5, "ton": Vector3(0.50, 0.49, 0.46)})
	m["cam_bina"] = _sm("renk", {"gur": gr, "golge_uzak": gu, "puruz": 0.08, "metal": 0.6, "kir": 0.0, "ton": Vector3(0.06, 0.08, 0.10)})
	m["pano"] = _sm("dokulu", {"doku": _tx("pano.jpg"), "golge_uzak": gu, "puruz": 0.45})
	m["seyirci"] = _sm("dokulu", {"doku": _tx("seyirci.png"), "golge_uzak": gu, "kesim": 0.45, "puruz": 0.9, "dalga": 0.05, "ton": Vector3(0.62, 0.60, 0.60)})
	m["lastik"] = _sm("dokulu", {"doku": _tx("lastik.jpg"), "golge_uzak": gu, "puruz": 0.8, "ton": Vector3(1.5, 1.5, 1.5)})
	m["tel"] = _sm("dokulu", {"doku": _tx("tel.png"), "golge_uzak": gu, "kesim": 0.35, "puruz": 0.5})
	m["bayrak"] = _sm("dokulu", {"golge_uzak": gu, "puruz": 0.8, "dalga": 0.03})
	m["iz"] = _sm("iz", {"gur": gr})
	if GameState.race_tod() == GameState.TOD_NIGHT:
		for k: String in m:
			if k.begins_with("cephe") or k == "renk":
				m[k].set_shader_parameter("gece", 1.0)
	return m

static func agac_malzemeleri(coast := false) -> Dictionary:
	if coast:
		var tint: Vector3 = [Vector3(.19,.25,.41),Vector3(.95,.76,.68),Vector3(1.22,1.28,1.04)][GameState.race_tod()]
		return {
			"yaprak": _sm("sahil_orman", {"atlas":_tx("yaprak.png"),"tint":tint,"near_leaves":true}),
			"cam": _sm("sahil_orman", {"atlas":_tx("cam.png"),"tint":tint,"near_leaves":true}),
			"uzak": _sm("sahil_orman", {"atlas":_tx("uzak.png"),"tint":tint}),
			"kabuk": _sm("dokulu", {"doku":_tx("kabuk.jpg"),"puruz":.95,"ton":Vector3(.52,.52,.56)})}
	var gr := _tx("gurultu.png")
	return {
		"yaprak": _sm("yaprak", {"doku": _tx("yaprak.png"), "gur": gr, "boy": 2048.0, "ton": Vector3(1.45, 1.42, 1.35)}),
		"cam": _sm("yaprak", {"doku": _tx("cam.png"), "gur": gr, "boy": 2048.0, "ince": 0.6, "ton": Vector3(1.15, 1.12, 1.05), "ruzgar": 0.03, "isik_gecir": 0.25}),
		"uzak": _sm("yaprak", {"doku": _tx("uzak.png"), "gur": gr, "boy": 2048.0, "ince": 0.35, "ton": Vector3(1.12, 1.10, 1.02), "ruzgar": 0.0, "tek": true}),
		"kabuk": _sm("dokulu", {"doku": _tx("kabuk.jpg"), "golge_uzak": 1e6, "puruz": 0.95, "ton": Vector3(0.52, 0.52, 0.56)})}

static func kur(t: Track, q: int) -> void:
	var id := str(t.layout["dunya"])
	if (id == "samandere" or id == "sahil_sehri") and GameState.low_gpu:
		q = 0
	var m := malzemeler(id)
	if t.is_coast():
		preload("res://scripts/sahil_sehri.gd").materials(m)
	t.road_mat = m["yol"]
	var sahne: Node3D = (load(K + id + ".glb") as PackedScene).instantiate()
	sahne.name = "Dunya"
	t.add_child(sahne)
	var zemin := StaticBody3D.new()
	zemin.name = "Ground"
	zemin.physics_material_override = PhysicsMaterial.new()
	zemin.physics_material_override.friction = 0.9
	t.add_child(zemin)
	var agac_m := agac_malzemeleri(t.is_coast())
	for mi: MeshInstance3D in sahne.find_children("*", "MeshInstance3D", true, false):
		var tur := mi.name.get_slice("_", 0)
		if tur == "uzak":
			_uzak_ag(mi, agac_m["uzak"], q)
			if t.is_coast():
				mi.visibility_range_end = 340. + clampi(q,0,2)*120.
				if q == 0:
					mi.visibility_range_begin = 0.
			continue
		if str(mi.name).begins_with("cam_bina"):
			tur = "cam_bina"
		if m.has(tur):
			mi.material_override = m[tur]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if tur in ["yol", "kenar", "arazi", "bordur", "iz", "tel", "seyirci", "bayrak", "su", "apron"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if tur == "arazi" and AYAR.get(id, {}).has("kaya_ton") and q > 0:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON  # yamaçlar yola gölge düşürür
		match tur:
			"iz":
				mi.visibility_range_end = 160.0
				mi.visible = q > 0
			"celik", "lastik", "tel", "bayrak":
				mi.visibility_range_end = 420.0 if q < 2 else 700.0
			"yol":
				mi.sorting_offset = 5.0
		if tur == "yol" or tur == "kenar":
			var cs := CollisionShape3D.new()
			var sh := ConcavePolygonShape3D.new()
			sh.set_faces(mi.mesh.get_faces())
			cs.shape = sh
			zemin.add_child(cs)
	_duvar(t, _v3(veri(id)["duvar_sag"]), "WallR")
	_duvar(t, _v3(veri(id)["duvar_sol"]), "WallL")
	if not t.is_coast() or q > 0:
		_agaclar(t, id, q, sahne)
	_kayalar(t, id, q)
	_kenar(t, id, q)
	if t.is_coast():
		preload("res://scripts/sahil_sehri.gd").build(t, sahne, q)
	if id == "samandere":
		preload("res://scripts/samandere.gd").build(t, q, veri(id))
		if t.layout["id"] == "gt_forest":
			preload("res://scripts/forest_gt.gd").build(t, q)
	if GameState.race_tod() == GameState.TOD_NIGHT:
		_lamba_isigi(t, id)

## 8.8 gece: direklerin altına sıcak ışık halkası (araclar/dunya/pistler.py lambalar ile aynı yerler). Tek çizim, gerçek ışık yok.
const LAMBALAR := {"merkez": [[1, 6, -6, 17, 0.9], [-1, 13, -6, 17, 0.9]], "kiyi": [[-1, 20, 300, 16, 0.9]], "akcakoca": [[-1, 20, 270, 16, 0.9]],
	"otoban": [[-1, 40, -20, 24, 1.0], [1, 30, -20, 24, 1.0]]}
static func _lamba_isigi(t: Track, id: String) -> void:
	var yer: Array[Transform3D] = []
	var n := t.count()
	for l: Array in LAMBALAR.get(id, []):
		var son: int = l[2] if l[2] > 0 else n + int(l[2])
		for i in range(int(l[1]), son, int(l[3])):
			var yan := float(l[0]) * (t.wall_at(i, float(l[0])) + float(l[4]) - 4.6)
			var z := -t.tangents[i]
			var x := t.rights[i]
			yer.append(Transform3D(Basis(x * 13.0, z.cross(x).normalized(), z * 17.0), t.points[i] + x * yan + Vector3.UP * 0.05))
	if yer.is_empty():
		return
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = FX.soft_texture()
	m.albedo_color = Color(0.20, 0.145, 0.080)
	m.disable_fog = true
	pm.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = pm
	mm.instance_count = yer.size()
	for i in yer.size():
		mm.set_instance_transform(i, yer[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "LambaIsigi"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.sorting_offset = 6.0
	t.add_child(mi)

static func _duvar(t: Track, p: PackedVector3Array, ad: String) -> void:
	var f := PackedVector3Array()
	var n := p.size()
	f.resize(n * 6)
	for i in n:
		var a := p[i] + Vector3.DOWN * 0.6
		var b := p[(i + 1) % n] + Vector3.DOWN * 0.6
		var u := Vector3.UP * 4.0
		f[i * 6] = a; f[i * 6 + 1] = a + u; f[i * 6 + 2] = b + u
		f[i * 6 + 3] = a; f[i * 6 + 4] = b + u; f[i * 6 + 5] = b
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(f)
	var cs := CollisionShape3D.new()
	cs.shape = s
	var b := StaticBody3D.new()
	b.name = ad
	b.add_child(cs)
	b.physics_material_override = PhysicsMaterial.new()
	b.physics_material_override.friction = 0.25
	b.physics_material_override.bounce = 0.15
	t.add_child(b)

const HUCRE := 110.0

static func _yakin(q: int) -> float:
	return [60.0, 95.0, 140.0, 190.0, 230.0][clampi(q, 0, 4)]

## Yakın ağaçlarla uzak kartlar aynı kutuyu kullanır ki geçiş aynı uzaklıkta olsun
static func _kutu(x: int, z: int, y: float) -> AABB:
	return AABB(Vector3(x * HUCRE, y - 10.0, z * HUCRE), Vector3(HUCRE, 40.0, HUCRE))

static func _uzak_ag(mi: MeshInstance3D, m: Material, q: int) -> void:
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := str(mi.name).split("_")
	mi.visibility_range_end = [520.0, 760.0, 1200.0, 1700.0, 2000.0][clampi(q, 0, 4)]
	if p[1] == "u0":
		mi.custom_aabb = _kutu(int(p[2]), int(p[3]), mi.mesh.get_aabb().position.y + 10.0)
		mi.visibility_range_begin = _yakin(q)

static func _agaclar(t: Track, id: String, q: int, sahne: Node3D) -> void:
	var a: PackedFloat32Array = veri(id)["agac"]
	var turler: Array = veri(id)["turler"]
	var lib: Node = (load(K + "agac.glb") as PackedScene).instantiate()
	var mat := agac_malzemeleri(t.is_coast())
	var ag := {}
	for mi: MeshInstance3D in lib.find_children("*", "MeshInstance3D", true, false):
		var me: Mesh = mi.mesh.duplicate()
		for s in me.get_surface_count():
			var mn := me.surface_get_material(s).resource_name if me.surface_get_material(s) else "yaprak"
			me.surface_set_material(s, mat.get(mn, mat["yaprak"]))
		ag[str(mi.name)] = me
	lib.free()
	var hucre := {}
	for i in range(0, a.size(), 6):
		var k := Vector3i(floori(a[i] / HUCRE), floori(a[i + 2] / HUCRE), int(a[i + 5]))
		if not hucre.has(k):
			hucre[k] = PackedInt32Array()
		hucre[k].append(i)
	var kok := Node3D.new()
	kok.name = "Agaclar"
	t.add_child(kok)
	for k: Vector3i in hucre:
		var uz: MeshInstance3D = sahne.find_child("uzak_u0_%d_%d" % [k.x, k.y], true, false)
		if uz == null:
			continue  # pistten hiç yakından görülmez
		var liste: PackedInt32Array = hucre[k]
		var mer := Vector3((k.x + 0.5) * HUCRE, uz.custom_aabb.position.y, (k.y + 0.5) * HUCRE)
		if t.kaba_uzaklik(mer) > _yakin(q) + HUCRE:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = ag[turler[k.z]]
		mm.instance_count = liste.size()
		for s in liste.size():
			var i := liste[s]
			var b := Basis(Vector3.UP, a[i + 3]).scaled(Vector3.ONE * a[i + 4])
			mm.set_instance_transform(s, Transform3D(b, Vector3(a[i], a[i + 1], a[i + 2]) - mer))
			mm.set_instance_custom_data(s, Color(fposmod(a[i] * 0.731 + a[i + 2] * 0.317, 1.0), 0, 0, 0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = mer
		mi.custom_aabb = AABB(uz.custom_aabb.position - mer, uz.custom_aabb.size)
		mi.visibility_range_end = _yakin(q)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q > 0 and not t.is_coast() else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kok.add_child(mi)

## 8.7: yol kenarı (araclar/dunya/yolkenari.py): bariyerin hemen arkasında meşe, çalı ve taş; örnek videolardaki doluluk
static func _kenar(t: Track, id: String, q: int) -> void:
	var a: PackedFloat32Array = veri(id).get("kenar", PackedFloat32Array())
	if a.is_empty():
		return
	var turler: Array = veri(id)["turler"]
	var mat := agac_malzemeleri(t.is_coast())
	var ag := {}
	var lib: Node = (load(K + "agac.glb") as PackedScene).instantiate()
	for i in turler.size():
		var mi := lib.find_child(str(turler[i]), true, false) as MeshInstance3D
		if mi == null:
			continue
		var me: Mesh = mi.mesh.duplicate()
		for s in me.get_surface_count():
			var mn := me.surface_get_material(s).resource_name if me.surface_get_material(s) else "yaprak"
			me.surface_set_material(s, mat.get(mn, mat["yaprak"]))
		ag[i] = me
	lib.free()
	lib = (load(K + "kaya.glb") as PackedScene).instantiate()
	for i in 2:
		var mi := lib.find_child(["tas_a", "tas_b"][i], true, false) as MeshInstance3D
		var me: Mesh = mi.mesh.duplicate()
		var mn := me.surface_get_material(0).resource_name
		me.surface_set_material(0, _sm("kaya", {"doku": _tx("kaya_%s.jpg" % mn), "doku_n": _tx("kaya_%s_n.jpg" % mn), "ton": AYAR.get(id, {}).get("tas_ton", Vector3(1.0, 1.0, 1.0))}))
		ag[10 + i] = me
	lib.free()
	var h := 90.0
	var hucre := {}
	for i in range(0, a.size(), 6):
		if q == 0 and (i / 6) % 2 == 1:
			continue  # DÜŞÜK: yarısı
		if t.layout["id"] == "gt_forest":
			var p := Vector3(a[i], a[i+1], a[i+2])
			if p.distance_squared_to(t.points[0]) < 85.0 * 85.0:
				var idx := t.nearest_index(p, 0, 48)
				var lat := t.lateral_offset(p, idx)
				if (idx < 19 or idx > t.count() - 19) and lat > 7.5 and lat < 19.0:
					continue
		var k := Vector3i(floori(a[i] / h), floori(a[i + 2] / h), int(a[i + 5]))
		if not hucre.has(k):
			hucre[k] = PackedInt32Array()
		hucre[k].append(i)
	var kok := Node3D.new()
	kok.name = "YolKenari"
	t.add_child(kok)
	for k: Vector3i in hucre:
		if not ag.has(k.z):
			continue
		var l: PackedInt32Array = hucre[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = ag[k.z]
		mm.instance_count = l.size()
		var mer := Vector3(a[l[0]], a[l[0] + 1], a[l[0] + 2])
		for s in l.size():
			var i := l[s]
			mm.set_instance_transform(s, Transform3D(Basis(Vector3.UP, a[i + 3]).scaled(Vector3.ONE * a[i + 4]), Vector3(a[i], a[i + 1], a[i + 2]) - mer))
			mm.set_instance_custom_data(s, Color(fposmod(a[i] * 0.731 + a[i + 2] * 0.317, 1.0), 0, 0, 0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = mer
		mi.visibility_range_end = ([170.0, 260.0, 380.0, 520.0, 600.0] if k.z in [0, 1, 2, 4, 5] else [60.0, 95.0, 140.0, 190.0, 230.0])[clampi(q, 0, 4)]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kok.add_child(mi)

## Taranmış kayalar (CC0): yamaç dibi ve yol kıyısı
static func _kayalar(t: Track, id: String, q: int) -> void:
	var a: PackedFloat32Array = veri(id).get("kaya", PackedFloat32Array())
	if a.is_empty():
		return
	var lib: Node = (load(K + "kaya.glb") as PackedScene).instantiate()
	var ag := []
	for ad: String in ["ucurum", "yamac", "yuz", "tas_a", "tas_b"]:
		var mi: MeshInstance3D = lib.find_child(ad, true, false)
		var me: Mesh = mi.mesh.duplicate()
		var mn := me.surface_get_material(0).resource_name
		me.surface_set_material(0, _sm("kaya", {"doku": _tx("kaya_%s.jpg" % mn), "doku_n": _tx("kaya_%s_n.jpg" % mn), "ton": AYAR.get(id, {}).get("tas_ton", Vector3(1.0, 1.0, 1.0))}))
		ag.append(me)
	lib.free()
	var h := 160.0
	var hucre := {}
	for i in range(0, a.size(), 6):
		var k := Vector3i(floori(a[i] / h), floori(a[i + 2] / h), int(a[i + 5]))
		if not hucre.has(k):
			hucre[k] = PackedInt32Array()
		hucre[k].append(i)
	var kok := Node3D.new()
	kok.name = "Kayalar"
	t.add_child(kok)
	for k: Vector3i in hucre:
		var l: PackedInt32Array = hucre[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ag[k.z]
		mm.instance_count = l.size()
		var mer := Vector3(a[l[0]], a[l[0] + 1], a[l[0] + 2])
		for s in l.size():
			var i := l[s]
			mm.set_instance_transform(s, Transform3D(Basis(Vector3.UP, a[i + 3]).scaled(Vector3.ONE * a[i + 4]), Vector3(a[i], a[i + 1], a[i + 2]) - mer))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = mer
		mi.visibility_range_end = ([200.0, 320.0, 520.0, 800.0, 900.0] if k.z < 3 else [70.0, 110.0, 170.0, 240.0, 300.0])[clampi(q, 0, 4)]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kok.add_child(mi)

## Yağmur / sis: kapalı gök, sönük güneş, ıslak asfalt
static func hava(ana: Node, env: WorldEnvironment, t: Track, yagmur: bool) -> void:
	var e := env.environment
	var gok := e.sky.sky_material as ShaderMaterial
	gok.set_shader_parameter("kapali", 0.92 if yagmur else 0.75)
	var k: float = [0.10, 0.72, 1.0][GameState.race_tod()]  # gece ve akşam sisi de koyu
	gok.set_shader_parameter("ufuk", Vector3(0.44, 0.47, 0.51) * k)
	var s := ana.get_node_or_null("Gunes") as DirectionalLight3D
	if s:
		s.light_energy *= 0.22 if yagmur else 0.4
		s.light_color = Color(0.9, 0.95, 1.0)
		s.shadow_opacity = 0.5
	e.ambient_light_energy *= 1.15
	e.fog_enabled = true
	e.fog_light_color = Color(0.45, 0.48, 0.52) * k
	e.fog_density *= 2.6 if yagmur else 9.0
	if t.layout["id"] == "samandere":
		e.fog_density = minf(e.fog_density, 0.006 if yagmur else 0.012)
	e.fog_sky_affect = 0.25 if yagmur else 0.85
	if yagmur and t.road_mat:
		t.road_mat.set_shader_parameter("islak", 1.0)

## Gök, güneş, sis, ton
static func ortam(ana: Node) -> WorldEnvironment:
	var lay: Dictionary = Track.LAYOUTS[GameState.race_track()]
	var id := str(lay["dunya"])
	var g: Array = [0.19, 0.21, -1.0] if id == "nivalis" else veri(id)["gunes"]
	var yon := Vector3(g[0], g[1], g[2]).normalized()
	var saat := GameState.race_tod()
	var ay := saat_ayari(AYAR.get(id, AYAR["koru"]), saat).duplicate()
	var gt_cloud: bool = lay["id"] == "gt_forest" and saat == GameState.TOD_DAY
	if gt_cloud:
		ay.merge({"gunes": 1.55, "gunes_renk_isik": Color(0.92,0.96,1.0), "ortam": 0.95,
			"poz": 1.12, "pus": 0.00145, "pus_renk": Color(0.57,0.62,0.65), "doygun": 1.04}, true)
	if saat == GameState.TOD_DUSK:  # alçak güneş, aynı yönden
		yon = Vector3(yon.x, 0, yon.z).normalized() * cos(deg_to_rad(13.0)) + Vector3.UP * sin(deg_to_rad(13.0))
	elif saat == GameState.TOD_NIGHT:
		yon = Vector3(yon.x, 0, yon.z).normalized() * cos(deg_to_rad(38.0)) + Vector3.UP * sin(deg_to_rad(38.0))
	var e := Environment.new()
	var sky := Sky.new()
	sky.sky_material = _sm("gok", {"doku": _tx("gok_%s.jpg" % ay.get("gok_ad", id)), "gunes_yon": yon, "kayma": float(ay["az"]) / 360.0 - atan2(yon.x, -yon.z) / TAU, "kuvvet": ay["gok"], "doygun": ay["doygun"], "ufuk": ay["ufuk"], "yer": ay["yer"], "gunes_renk": ay["gunes_renk"], "gok_ton": ay.get("gok_ton", Vector3.ONE), "saat": [2, 1, 0][saat]})
	if gt_cloud:
		sky.sky_material.set_shader_parameter("kapali", 0.61)
	sky.radiance_size = Sky.RADIANCE_SIZE_256 if GameState.quality >= 2 else Sky.RADIANCE_SIZE_128
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = ay["ortam"]
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = ay["poz"]
	e.tonemap_white = 5.0
	e.glow_enabled = GameState.quality > 0 and not GameState.low_gpu
	e.glow_intensity = 0.55
	e.glow_strength = 1.0
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.05
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.set_glow_level(1, 0.6)
	e.set_glow_level(2, 0.8)
	e.set_glow_level(3, 0.6)
	e.set_glow_level(4, 0.4)
	e.fog_enabled = true
	e.fog_light_color = ay["pus_renk"]
	e.fog_light_energy = 1.0
	e.fog_density = ay["pus"]
	e.fog_sky_affect = 0.0
	e.fog_sun_scatter = 0.12
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.14
	e.adjustment_saturation = 1.03
	if saat != GameState.TOD_DAY:
		e.fog_sun_scatter = 0.35 if saat == GameState.TOD_DUSK else 0.0
		e.glow_intensity = 0.8
		e.adjustment_contrast = 1.08
	if saat == GameState.TOD_NIGHT:
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.37, 0.41, 0.54)
		e.ambient_light_energy = 0.62
	if id == "nivalis":
		e.adjustment_contrast = 1.02
		e.adjustment_saturation = 0.97
		if saat != GameState.TOD_NIGHT:
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(0.66,0.76,0.96)
			e.ambient_light_energy = 0.78
			e.fog_light_color = Color(0.67,0.72,0.84)
			e.fog_density = 0.00104
			e.tonemap_exposure = 0.86
			ay["gunes"] = 1.78
			ay["gunes_renk_isik"] = Color(1.0,0.79,0.67)
			sky.sky_material.set_shader_parameter("saat", 1)
			sky.sky_material.set_shader_parameter("gunes_renk", Vector3(1.0,0.76,0.53))
	if id == "sahil_sehri" and RenderingServer.get_rendering_device() == null:
		e.adjustment_contrast = 1.015
		e.adjustment_saturation = 0.95
		if saat == GameState.TOD_NIGHT:
			sky.sky_material.set_shader_parameter("sahil_gecesi",true)
			e.ambient_light_color = Color(.46,.54,.74)
			e.ambient_light_energy = .84
			e.fog_light_color = Color(.08,.14,.25)
		if saat == GameState.TOD_DAY:
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(.76,.84,.97)
			e.ambient_light_energy = .61
			e.tonemap_exposure = .92
			e.fog_light_color = Color(.47,.59,.72)
			e.fog_sun_scatter = .055
			e.fog_density = .00176
			ay["gunes"] = 2.36
	var w := WorldEnvironment.new()
	w.environment = e
	ana.add_child(w)
	var s := DirectionalLight3D.new()
	s.name = "Gunes"
	s.light_color = ay["gunes_renk_isik"]
	s.light_energy = ay["gunes"]
	s.light_specular = 1.0
	s.basis = Basis.looking_at(-yon, Vector3.UP)
	s.shadow_enabled = GameState.quality > 0 and not GameState.low_gpu
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if GameState.quality < 3 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	s.directional_shadow_split_1 = 0.16 if GameState.quality < 3 else 0.08
	s.directional_shadow_split_2 = 0.2
	s.directional_shadow_split_3 = 0.45
	s.directional_shadow_blend_splits = GameState.quality >= 2
	s.directional_shadow_max_distance = golge_uzakligi()
	s.directional_shadow_fade_start = 0.75
	s.shadow_blur = 0.9
	if saat == GameState.TOD_NIGHT:
		s.shadow_opacity = 0.6
	s.shadow_normal_bias = 1.2
	s.shadow_bias = 0.06
	ana.add_child(s)
	return w

## 8.8: gün batımı ve gece, gündüz ayarının üstüne işlenir
static func saat_ayari(gun: Dictionary, saat: int) -> Dictionary:
	if saat == GameState.TOD_DAY:
		return gun
	var o := gun.duplicate()
	if saat == GameState.TOD_DUSK:
		o.merge({"gunes_renk": Vector3(1.0, 0.66, 0.34), "gunes_renk_isik": Color(1.0, 0.60, 0.32), "gunes": 3.3, "ortam": 0.92, "poz": 1.0,
			"yer": Vector3(0.10, 0.08, 0.07), "pus_renk": Color(0.72, 0.46, 0.34), "pus": float(gun["pus"]) * 1.5}, true)
	else:
		o.merge({"gunes_renk": Vector3(0.80, 0.88, 1.0), "gunes_renk_isik": Color(0.64, 0.73, 1.0), "gunes": 0.75, "ortam": 1.0, "poz": 1.15,
			"yer": Vector3(0.010, 0.012, 0.018), "pus_renk": Color(0.035, 0.045, 0.080), "pus": float(gun["pus"]) * 1.6}, true)
	return o

const _GUNDUZ := {"gok_ad": "koru", "az": 214.2, "gok": 0.95, "doygun": 1.32, "ufuk": Vector3(0.70, 0.80, 0.90), "yer": Vector3(0.15, 0.17, 0.10), "gunes_renk": Vector3(1.0, 0.95, 0.86),
	"gunes_renk_isik": Color(1.0, 0.95, 0.86), "gunes": 3.0, "ortam": 0.74, "poz": 0.92, "pus_renk": Color(0.62, 0.72, 0.84), "pus": 0.0009}

static var AYAR := {
	"koru": _GUNDUZ,
	"sahil_sehri": _birles({"gok_ad":"koru","gok":0.91,"doygun":1.34,"pus":0.00147,
		"gunes":3.1,"ortam":0.83,"poz":0.98,"kaya_ton":Vector3(.79,.86,.82),"kaya_gri":0.46}),
	"samandere": _birles({"kaya_ton": Vector3(1.13, 1.20, 1.22), "kaya_gri": 0.62,
		"tas_ton": Vector3(0.86, 0.97, 0.98), "gok": 0.90, "doygun": 1.12, "ortam": 0.78,
		"gunes": 3.25, "gunes_renk_isik": Color(1.0, 0.925, 0.81),
		"pus": 0.00325, "pus_renk": Color(0.69, 0.79, 0.82), "poz": 0.94}),
	"daglar": {"gok_ad": "koru", "otoyol": true, "kuruluk": 0.62, "kuru_ton": Vector3(0.86, 0.70, 0.42), "kaya_ton": Vector3(1.35, 1.25, 1.15), "tas_ton": Vector3(1.75, 1.15, 0.68),
		"az": 214.2, "gok": 0.88, "doygun": 1.40, "gok_ton": Vector3(0.84, 1.08, 1.04), "ufuk": Vector3(0.70, 0.80, 0.86), "yer": Vector3(0.20, 0.16, 0.10), "gunes_renk": Vector3(1.0, 0.90, 0.72),
		"gunes_renk_isik": Color(1.0, 0.88, 0.70), "gunes": 3.6, "ortam": 0.80, "poz": 0.92, "pus_renk": Color(0.66, 0.71, 0.76), "pus": 0.0007},
	"merkez": _birles({"zemin": "kaldirim", "zemin_ton": Vector3(0.62, 0.66, 0.72), "gunes_renk_isik": Color(1.0, 0.96, 0.89), "yer": Vector3(0.20, 0.20, 0.20)}),
	"kiyi": _birles({"kuruluk": 0.22, "kuru_ton": Vector3(0.80, 0.68, 0.46), "kaya_ton": Vector3(1.25, 1.20, 1.10), "kaya_gri": 0.72, "tas_ton": Vector3(1.15, 1.08, 0.95),
		"gunes": 2.7, "gunes_renk_isik": Color(1.0, 0.94, 0.82)}),
	"akcakoca": _birles({"gok_ad": "acik", "az": 216.04, "gok": 0.88, "doygun": 1.22, "kuruluk": 0.02, "kaya_ton": Vector3(1.05, 1.08, 1.02), "kaya_gri": 0.8, "tas_ton": Vector3(0.95, 0.96, 0.92),
		"gunes": 2.8, "gunes_renk_isik": Color(1.0, 0.95, 0.85)}),
	"liman": _birles({"zemin": "asfalt", "zemin_ton": Vector3(5.6, 5.8, 6.1), "yer": Vector3(0.18, 0.18, 0.18)}),
	"havalimani": _birles({"gok_ad": "acik", "az": 216.04, "gok": 0.85, "doygun": 1.15, "kuruluk": 0.18}),
	"otoban": _birles({"otoyol": true, "kaya_gri": 0.7, "kuruluk": 0.12, "kaya_ton": Vector3(1.1, 1.15, 1.2), "tas_ton": Vector3(0.9, 0.92, 0.95)}),
}

static func _birles(d: Dictionary) -> Dictionary:
	var o := _GUNDUZ.duplicate()
	o.merge(d, true)
	return o
