class_name ViraRehberi
extends Node3D
## 8.8: ideal çizgi okları ve kişisel bölüm süreleri (S1, S2, S3). Düşünce F-SPEED Chroma 9.6.0'dan; çizgi bizim pistlerin
## ölçülmüş ideal hattını (Track.ideal) ve hız sınırlarını kullanır. Bütün oklar tek çizim çağrısıdır.
const KAYIT := "user://bolumler.cfg"
const SAYI := 25
var track: Track
var car: RaceCar
var yazi: Label
var sureli := false
var cfg := ConfigFile.new()
var anahtar := ""
var eniyi := [0.0, 0.0, 0.0]
var bolum: Array = []
var ozet := ""
var _damga := 0.0
var _onceki := -1
var _onceki_t := 0.0
var _parla := 0.0
var _yenile := 0.0
var _gecersiz := false
var _ok: MultiMesh
var _nokta := PackedVector3Array()
var _hiz := PackedFloat32Array()

func kur(t: Track, p: RaceCar, l: Label, sure_tut: bool) -> void:
	track = t
	car = p
	yazi = l
	sureli = sure_tut
	anahtar = "%s_%s_%d" % [track.layout["id"], GameState.car_id, GameState.race_weather()]
	if sureli and cfg.load(KAYIT) == OK:
		for i in 3:
			var v := float(cfg.get_value(anahtar, str(i), 0.0))
			if is_finite(v) and v > 0.0:
				eniyi[i] = v
	if GameState.ideal_cizgi:
		_ciz()

func _ciz() -> void:
	var tutus := clampf(car.grip_mult, 0.8, 1.25) * (0.86 if GameState.race_weather() == GameState.WEATHER_RAIN else 1.0)
	var n := track.count()
	_nokta.resize(n)
	_hiz.resize(n)
	var hazir := track.ideal.size() == n
	for i in n:
		var kay := clampf(track.ideal[i], -track.road_w * 0.5 + 1.6, track.road_w * 0.5 - 1.6) if hazir else 0.0
		_nokta[i] = track.points[i] + track.rights[i] * kay + Vector3.UP * 0.07
		_hiz[i] = track.target_speed[i] * sqrt(tutus)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sekil := [Vector3(-0.95, 0, 0.22), Vector3(0, 0, -0.83), Vector3(0.95, 0, 0.22), Vector3(0.95, 0, 0.72), Vector3(0, 0, -0.33), Vector3(-0.95, 0, 0.72)]
	for i: int in [0, 1, 4, 0, 4, 5, 1, 2, 3, 1, 3, 4]:
		st.add_vertex(sekil[i])
	var ag := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.disable_fog = true
	ag.surface_set_material(0, m)
	_ok = MultiMesh.new()
	_ok.transform_format = MultiMesh.TRANSFORM_3D
	_ok.use_colors = true
	_ok.mesh = ag
	_ok.instance_count = SAYI
	var mi := MultiMeshInstance3D.new()
	mi.name = "Oklar"
	mi.multimesh = _ok
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.sorting_offset = 8.0
	mi.extra_cull_margin = 120.0
	add_child(mi)
	visible = false

func _oklar(idx: int) -> void:
	if _ok == null:
		return
	visible = car.wrong_way_time < 0.4 and car.forward_speed > -1.0
	if not visible:
		return
	var bas := idx - idx % 3 + 6
	for j in SAYI:
		var i := track.widx(bas + j * 3)
		var yon := _nokta[track.widx(i + 1)] - _nokta[track.widx(i - 1)]
		_ok.set_instance_transform(j, Transform3D(Basis.looking_at(yon.normalized(), Vector3.UP), _nokta[i]))
		var pay := _hiz[i] - car.speed
		var c := Color("37e6b0") if pay > 3.0 else (Color("ffc54b") if pay > -2.5 else Color("ff4049"))
		c.a = 0.62 * (1.0 - smoothstep(16.0, 25.0, j)) * smoothstep(0.0, 2.0, j + 0.6)
		_ok.set_instance_color(j, c)

func _bol(t: float) -> void:
	var i := bolum.size()
	var sure := t - _damga
	_damga = t
	bolum.append(sure)
	var ilk := float(eniyi[i]) <= 0.0
	var fark := sure - float(eniyi[i])
	yazi.text = "S%d   %.2f   %s" % [i + 1, sure, "İLK" if ilk else "%+.2f sn" % fark]
	yazi.add_theme_color_override("font_color", Color("63f7bb") if ilk or fark <= 0.0 else Color("ffa266"))
	yazi.visible = true
	_parla = car.race_time + 3.0

func tik(delta: float) -> void:
	var i := car.track_idx
	if i < 0:
		return
	if sureli and car.lap > 0:
		var simdi := car.race_time - car.lap_start
		if _onceki >= 0 and i > _onceki and i - _onceki <= 30 and bolum.size() < 2:
			var kapi := ceili(track.count() * (bolum.size() + 1) / 3.0)
			if _onceki < kapi and kapi <= i:
				_bol(lerpf(_onceki_t, simdi, float(kapi - _onceki) / float(i - _onceki)))
		if _onceki >= 0 and absi(i - _onceki) > 30:
			_gecersiz = true
		_onceki = i
		_onceki_t = simdi
	_yenile -= delta
	if _yenile > 0.0:
		return
	_yenile = 0.05
	_oklar(i)
	if car.race_time < _parla:
		return
	yazi.add_theme_color_override("font_color", Color("76dbff"))
	if car.hava_koridoru:
		yazi.text = "HAVA KORİDORU  •  +NİTRO"
	elif sureli and car.lap > 0:
		var j := mini(bolum.size(), 2)
		yazi.text = "S%d / 3   •   %s" % [j + 1, "İLK TUR" if eniyi[j] <= 0.0 else "HEDEF %.2f" % eniyi[j]]
	else:
		yazi.text = ""
	yazi.visible = not yazi.text.is_empty()

func tur_bitti(t: float) -> void:
	if not sureli:
		return
	if not _gecersiz and bolum.size() == 2 and t > _damga:
		_bol(t)
		var degisti := false
		for i in 3:
			if eniyi[i] <= 0.0 or bolum[i] < eniyi[i]:
				eniyi[i] = bolum[i]
				cfg.set_value(anahtar, str(i), eniyi[i])
				degisti = true
		if degisti:
			cfg.save(KAYIT)
		ozet = "S1 %.2f   S2 %.2f   S3 %.2f   ·   İdeal tur %s" % [bolum[0], bolum[1], bolum[2], GameState.format_time(eniyi[0] + eniyi[1] + eniyi[2])]
	else:
		ozet = ""
	bolum.clear()
	_damga = 0.0
	_onceki = -1
	_onceki_t = 0.0
	_gecersiz = false
