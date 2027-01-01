class_name EngineAudio
extends Node
## 8.6: katmanlı araç sesi. Motor türüne göre (V8, V10, V12, altı, dört silindir, elektrik) beş devirde kaydı olan döngüler devire göre
## karışır, gaz açık/kapalı ayrı kayıttır; vites, geri patlama, turbo, lastik, rüzgâr, yol, çim, bordür, nitro ve çarpma sesleri vardır.
## Yakındaki rakiplerin motoru konumlu çalar (yanından geçerken duyulur). Sesler assets/ses (araclar/ses/ses.py üretir).

const RPM := [1200.0, 2600.0, 4200.0, 6000.0, 7600.0]
const YOL := "res://assets/ses/%s.ogg"
const RAKIP_SAYISI := 2

var car: RaceCar
var rakipler: Array = []
var stream_paused := false: set = _duraklat

var _tip := "v8"
var _gaz: Array[AudioStreamPlayer] = []     # gaz açık döngüler (devir bandı)
var _kes: Array[AudioStreamPlayer] = []     # gaz kapalı döngüler
var _kat := {}                              # ruzgar, yol, cim, bordur, lastik, nitro
var _tek := {}                              # tek seferlik sesler
var _rakip: Array[AudioStreamPlayer3D] = []
var _rakip_arac: Array = []
var _y := 0.0                               # yumuşatılmış gaz
var _devir := 900.0
var _vites := 1
var _carpma_bekle := 0.0
var _onceki_carpma := 0.0
var _patla_bekle := 0.0
var _hacim := {}

static func _yukle(ad: String, dongu := true) -> AudioStream:
	var p := YOL % ad
	if not ResourceLoader.exists(p):
		return null
	var s: AudioStream = load(p)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = dongu
	return s

static func motor_tipi(spec: Dictionary) -> String:
	var cyl := int(spec.get("body", {}).get("eng", {}).get("cyl", 8))
	if cyl == 0:
		return "elektrik"
	if cyl >= 12:
		return "v12"
	return {10: "v10", 8: "v8", 6: "alti"}.get(cyl, "dort")

func _calar(s: AudioStream, db := -60.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	add_child(p)
	return p

func _ready() -> void:
	if car == null or DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_tip = motor_tipi(car.car_spec)
	if _tip == "elektrik":
		for i in 4:
			_gaz.append(_calar(_yukle("elektrik_%d" % i)))
	else:
		for r: float in RPM:
			_gaz.append(_calar(_yukle("%s_%d_g" % [_tip, int(r)])))
			if r < 7000.0:
				_kes.append(_calar(_yukle("%s_%d_k" % [_tip, int(r)])))
	for ad: String in ["ruzgar", "yol", "cim", "bordur", "lastik", "nitro"]:
		_kat[ad] = _calar(_yukle(ad))
	for ad: String in ["vites", "patlama", "turbo", "carpma_0", "carpma_1", "carpma_2"]:
		_tek[ad] = _calar(_yukle(ad, false), -8.0)
	for i in RAKIP_SAYISI:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 7.0
		p.max_distance = 70.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
		add_child(p)
		_rakip.append(p)
		_rakip_arac.append(null)
	_vites = car.gear
	car.gear_shifted.connect(_vites_degisti)

func _duraklat(p: bool) -> void:
	stream_paused = p
	for c in get_children():
		c.set("stream_paused", p)

## Sessize inen döngü durur, yükselen başlar (boşuna karıştırma yapılmaz)
func _ayarla(p: AudioStreamPlayer, guc: float, perde: float, delta: float) -> void:
	if p.stream == null:
		return
	var g: float = move_toward(float(_hacim.get(p, 0.0)), guc, delta * 9.0)
	_hacim[p] = g
	if g < 0.004:
		if p.playing:
			p.stop()
		return
	p.volume_db = linear_to_db(g)
	p.pitch_scale = clampf(perde, 0.2, 4.0)
	if not p.playing and not stream_paused:
		p.play(randf() * maxf(p.stream.get_length() - 0.05, 0.0))

func _process(delta: float) -> void:
	if car == null or not is_instance_valid(car) or stream_paused:
		return
	var hiz := car.speed
	var gaz := clampf(car.in_throttle, 0.0, 1.0)
	_y = move_toward(_y, gaz, delta * 7.0)
	_devir = lerpf(_devir, maxf(car.rpm, 900.0), clampf(delta * 16.0, 0.0, 1.0))
	var ic := 1.0
	var kam := get_viewport().get_camera_3d()
	if kam is ChaseCamera and (kam as ChaseCamera).mode == 3:
		ic = 0.75   # araç içinde motor biraz boğuk ve kısık
	if _tip == "elektrik":
		var o := 0.35 + hiz / 26.0
		for i in 4:
			var m: float = [0.5, 1.0, 2.0, 3.6][i]
			var w := maxf(0.0, 1.0 - absf(log(o / m) / log(2.0)) / 1.05)
			_ayarla(_gaz[i], sqrt(w) * (0.16 + 0.42 * _y) * clampf(hiz / 3.0 + _y, 0.0, 1.0) * ic, o / m, delta)
	else:
		for i in RPM.size():
			var w := _bant(i, _devir)
			var perde: float = _devir / RPM[i]
			_ayarla(_gaz[i], sqrt(w * _y) * (0.50 + 0.22 * _devir / 7000.0) * ic, perde, delta)
			if i < _kes.size():
				var wk := w if i < _kes.size() - 1 else minf(w + _bant(i + 1, _devir), 1.0)
				_ayarla(_kes[i], sqrt(wk * (1.0 - _y)) * 0.42 * ic, perde, delta)
	var yerde := car._grounded()
	var v := clampf(hiz / 75.0, 0.0, 1.3)
	var cam := get_viewport().get_camera_3d()
	var hood: bool = cam is ChaseCamera and cam.mode == 2
	_ayarla(_kat["ruzgar"], v * v * (0.72 if hood else 0.55), 0.75 + v * 0.55, delta)
	_ayarla(_kat["yol"], (clampf(hiz / 30.0, 0.0, 1.0) * 0.38 * (1.0 - car.cimde)) if yerde else 0.0, 0.7 + v * 0.6, delta)
	_ayarla(_kat["cim"], (car.cimde * clampf(hiz / 16.0, 0.0, 1.0) * 0.75) if yerde else 0.0, 0.8 + v * 0.5, delta)
	_ayarla(_kat["bordur"], clampf((car.sarsinti - car.cimde * 0.9) * 1.3, 0.0, 1.0) * 0.6 if yerde else 0.0, clampf(hiz / 26.0, 0.5, 2.2), delta)
	var kay := clampf(car.drift_amount * 1.15, 0.0, 1.0)
	if car.in_brake > 0.85 and hiz > 14.0:
		kay = maxf(kay, 0.22)
	var winter := car.road_grip <= Track.SNOW
	_ayarla(_kat["lastik"], (kay * (0.28 if winter else 0.5) * (1.0 - car.cimde)) if yerde else 0.0, (0.63 if winter else 0.88) + v * 0.22 + kay * 0.08, delta)
	_ayarla(_kat["nitro"], 0.5 if car.nitro_active else 0.0, 1.0 + v * 0.3, delta)
	# Çarpma: ani şiddet artışında bir kez
	_carpma_bekle -= delta
	var yeni: bool = car.impact > _onceki_carpma + 0.12
	_onceki_carpma = car.impact
	if yeni and car.impact > 0.18 and _carpma_bekle <= 0.0:
		_carpma_bekle = 0.35
		_cal("carpma_%d" % (0 if car.impact < 0.4 else (1 if car.impact < 0.75 else 2)), lerpf(-13.0, -2.0, clampf(car.impact, 0.0, 1.0)), randf_range(0.9, 1.1))
	# Yüksek devirde gaz bırakınca egzozdan patlama
	_patla_bekle -= delta
	if _tip != "elektrik" and gaz < 0.1 and _y > 0.5 and _devir > 5200.0 and _patla_bekle <= 0.0:
		_patla_bekle = 1.6
		_cal("patlama", -12.0, randf_range(0.9, 1.15))
	_rakip_sesleri(delta)

## Devir bandı ağırlığı: komşu iki kayıt arasında geçiş
static func _bant(i: int, d: float) -> float:
	if d <= RPM[0]:
		return 1.0 if i == 0 else 0.0
	if d >= RPM[RPM.size() - 1]:
		return 1.0 if i == RPM.size() - 1 else 0.0
	if i > 0 and d >= RPM[i - 1] and d < RPM[i]:
		return (d - RPM[i - 1]) / (RPM[i] - RPM[i - 1])
	if i < RPM.size() - 1 and d >= RPM[i] and d < RPM[i + 1]:
		return 1.0 - (d - RPM[i]) / (RPM[i + 1] - RPM[i])
	return 0.0

func _cal(ad: String, db: float, perde := 1.0) -> void:
	var p: AudioStreamPlayer = _tek.get(ad)
	if p == null or p.stream == null:
		return
	p.volume_db = db
	p.pitch_scale = perde
	p.play()

func _vites_degisti(up: bool, _perfect: bool) -> void:
	if _tip == "elektrik":
		return
	_cal("vites", -11.0 if up else -14.0, randf_range(0.94, 1.06))
	if up and _tip in ["alti", "dort"] and car.in_throttle > 0.5:
		_cal("turbo", -16.0)

func _rakip_sesleri(_delta: float) -> void:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	var aday := []
	for c in rakipler:
		if c != car and is_instance_valid(c) and not (c as RaceCar).is_finished:
			var u: float = (c as Node3D).global_position.distance_to(kam.global_position)
			if u < 65.0:
				aday.append([u, c])
	aday.sort_custom(func(a, b): return a[0] < b[0])
	var secili := []
	for i in mini(aday.size(), _rakip.size()):
		secili.append(aday[i][1])
	for i in _rakip.size():
		if _rakip_arac[i] != null and not _rakip_arac[i] in secili:
			_rakip_arac[i] = null
			_rakip[i].stop()
	for c in secili:
		if c in _rakip_arac:
			continue
		var bos := _rakip_arac.find(null)
		if bos < 0:
			break
		_rakip_arac[bos] = c
		var t := motor_tipi((c as RaceCar).car_spec)
		_rakip[bos].stream = _yukle("elektrik_2" if t == "elektrik" else "%s_4200_g" % t)
		_rakip[bos].global_position = (c as Node3D).global_position
		if _rakip[bos].stream != null:
			_rakip[bos].play(randf())
	for i in _rakip.size():
		var c = _rakip_arac[i]
		if c == null:
			continue
		_rakip[i].global_position = (c as Node3D).global_position
		_rakip[i].pitch_scale = clampf((c as RaceCar).rpm / 4200.0, 0.45, 1.9) if motor_tipi((c as RaceCar).car_spec) != "elektrik" else clampf(0.3 + (c as RaceCar).speed / 50.0, 0.3, 2.0)
		_rakip[i].volume_db = -3.0
