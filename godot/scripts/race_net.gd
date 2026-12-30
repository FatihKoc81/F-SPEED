extends Node
## 8.8: F-SPEED Chroma 9.6.0'dan alındı. 2–4 cihaz. Oda sahibi kadro ve başlangıç saatini yönetir. Her cihaz kendi aracının fiziğini çalıştırır.
## Yarış aktarımı yalnızca araç, pist ve sayısal konum alanlarını kullanır.
signal launch
signal lost(reason: String)
const ALPHABET := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
const MAX_DRIVERS := 4
var link: RoomLink
var uid := ""
var code := ""
var host_uid := ""
var is_host := false
var phase := "off"
var status := ""
var _eski_durum := ""
var drivers: Array = []
var settings := [5, 2, 2, 0] # pist, tur, saat, hava
var race_id := ""
var joined := 0
var last_tick := 0
var last_ping := 0
var last_host := 0
var offset := 0
var ping := -1
var best_ping := 100000
var start_time := 0
var loaded := {}
var seen := {}
var retired := {}
var done := {}
var buffers := {}
var sequence := {}
var change_at := 0
var own_loaded := false
var saved := []
var last_send := 0
var error_info := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _token(n: int) -> String:
	var result := ""
	for i in Crypto.new().generate_random_bytes(n):
		result += ALPHABET[i % ALPHABET.length()]
	return result

func _profile() -> Array:
	var cfg := GameState.car_cfg()
	return [uid, CarCatalog.index_of(GameState.car_id), int(cfg.paint), int(cfg.rim), int(cfg.wing), int(cfg.get("livery",0)), int(cfg.get("lcolor",0))]

func _valid_driver(row) -> bool:
	if not row is Array or row.size() != 7 or not row[0] is String or row[0].length() != 12:
		return false
	var bounds := [0, CarCatalog.CARS.size(), GameState.PAINTS.size(), CarCatalog.RIMS.size(), 3, CarCatalog.LIVERIES.size(), CarCatalog.LIVERY_COLORS.size()]
	for i in range(1,7):
		if not _number(row[i]) or row[i] < 0 or row[i] >= bounds[i] or row[i] != int(row[i]):
			return false
	return true

func _number(v) -> bool:
	return (v is float or v is int) and is_finite(float(v))

func slot(who: String) -> int:
	for i in drivers.size():
		if drivers[i][0] == who:
			return i
	return -1

func open_room(hosting: bool, key := "", wifi := false) -> void:
	close_room()
	code = _token(8) if hosting else key.strip_edges().to_upper().replace(" ", "").replace("-", "")
	if wifi and hosting:
		var suffix := LanRoom.local_suffix()
		if suffix.is_empty():
			status="Yerel ağ bulunamadı. Wi-Fi bağlantını kontrol et."
			return
		code+=suffix
	if code.length() not in [8,13]:
		status = "İnternet için 8, Wi-Fi için 13 karakterlik kod gir."
		return
	for c in code:
		if not ALPHABET.contains(c):
			status = "Oda kodunu kontrol et."
			return
	is_host = hosting
	uid = _token(12)
	host_uid = uid if hosting else ""
	if is_host:
		drivers = [_profile()]
		settings = [clampi(GameState.track_id, 0, Track.LAYOUTS.size() - 1), 2, GameState.saat, GameState.weather]  # kurucunun son seçimi
	phase = "dial"
	status = "Bağlanıyor…"
	joined = Time.get_ticks_msec()
	last_host = joined
	link = RoomLink.new()
	link.message.connect(_packet)
	link.connect_room(code,uid,hosting)

func _send(kind: String, values := {}) -> void:
	if link != null and link.online:
		values["p"] = uid
		values["k"] = kind
		if race_id != "":
			values["r"] = race_id
		link.send(values)

func _broadcast() -> void:
	_send("list", {"m":drivers,"s":settings,"go":start_time})

func _process(_dt: float) -> void:
	if link == null:
		return
	var now := Time.get_ticks_msec()
	var local_link := link
	local_link.poll()
	if link != local_link:
		return
	if link.problem != "":
		_fail(link.problem)
		return
	if not link.online:
		if link.yeniden and not status.begins_with("İnternet kesildi"):
			_eski_durum = status
			status = "İnternet kesildi, yeniden bağlanılıyor…"
			last_host = now
		return
	if status.begins_with("İnternet kesildi"):
		status = _eski_durum
		last_host = now
		for id: String in seen:
			seen[id] = now
	if phase == "dial":
		phase = "lobby"
		status = "Oda açık. Kodu arkadaşına gönder." if is_host else "Oda aranıyor…"
		last_tick = 0
		last_host = now
	if not is_host and now - last_host > (45000 if phase=="loading" else 24000):
		_fail("Oda bulunamadı veya kurucu ayrıldı.")
		return
	if phase == "loading" and now - change_at > 60000:
		_fail("Tüm araçlar hazır olamadı. Yeni bir oda kur.")
		return
	if now - last_tick >= (550 if phase in ["lobby","loading"] else 1100):
		last_tick = now
		if is_host:
			for i in range(drivers.size()-1,0,-1):
				var id: String = drivers[i][0]
				if retired.has(id) or done.has(id):
					continue
				if now - int(seen.get(id, now)) > (45000 if phase=="loading" else 22000):
					_depart(id)
					if link == null:
						return
			if phase == "loading" and loaded.size() == drivers.size():
				start_time = now + 4200
				phase = "race"
			_broadcast()
		elif phase == "lobby":
			_send("join",{"d":_profile()})
		elif phase == "loading" and own_loaded and ping>=0:
			_send("loaded")
		elif phase == "race":
			_send("alive")
		if done.has(uid):
			_send("finish", {"ms":done[uid]})
	if not is_host and now - last_ping >= (850 if phase != "race" else 3900):
		last_ping = now
		_send("ping", {"t":now})

func _packet(d: Dictionary) -> void:
	if link == null or not (d.get("p") is String) or d.p.length() != 12 or not (d.get("k") is String):
		return
	var who: String = d.p
	var now := Time.get_ticks_msec()
	var kind: String = d.k
	if kind == "join" and is_host and _valid_driver(d.get("d")) and d.d[0] == who:
		if phase == "dial":
			return
		if slot(who) == -1:
			if phase != "lobby" or drivers.size() >= MAX_DRIVERS:
				_send("busy", {"to":who})
				return
			drivers.append(d.d)
			status = "Yarışa hazır."
		seen[who] = now
		_broadcast()
		return
	if kind == "busy" and d.get("to") == uid and phase == "lobby" and slot(uid) < 0:
		_fail("Oda dolu veya yarış başlamış.")
		return
	if kind == "list" and not is_host and (host_uid == "" or host_uid == who):
		_roster(d, who, now)
		return
	if kind == "ping" and is_host and _number(d.get("t")) and slot(who) >= 0:
		_send("pong", {"to":who,"t":d.t,"clock":now})
		return
	if kind == "pong" and who == host_uid and d.get("to") == uid and _number(d.get("t")) and _number(d.get("clock")):
		var interval := now - int(d.t)
		if interval >= 0 and interval < 4000:
			ping = interval
			if interval < best_ping and phase != "race":
				best_ping = interval
				offset = int(d.clock) + int(interval/2.0) - now
		return
	if slot(who) < 0 or retired.has(who):
		return
	if kind == "bye":
		_depart(who)
		return
	if race_id == "" or d.get("r") != race_id:
		return
	seen[who] = now
	if kind == "loaded" and is_host:
		loaded[who] = true
	if phase != "race":
		return
	if kind == "state":
		_receive_drive(who,d.get("v"),now)
	if kind == "finish" and _number(d.get("ms")) and d.ms > 0 and d.ms <= elapsed() + 2000:
		done[who] = int(d.ms)

func _roster(d: Dictionary, who: String, now: int) -> void:
	if not d.get("m") is Array or not d.get("s") is Array or d.s.size()!=4 or d.m.is_empty() or d.m.size()>MAX_DRIVERS:
		return
	var ids := []
	for row in d.m:
		if not _valid_driver(row) or row[0] in ids:
			return
		ids.append(row[0])
	if ids[0]!=who or uid not in ids:
		return
	var limits := [Track.LAYOUTS.size(),4,3,3]
	for i in 4:
		if not _number(d.s[i]) or d.s[i]<0 or d.s[i]>=limits[i] or d.s[i]!=int(d.s[i]):
			return
	if d.s[1]<1 or not _number(d.get("go")):
		return
	last_host = now
	host_uid = who
	if host_uid==who and slot(uid)<0:
		last_ping=now
		_send("ping", {"t":now})
	if phase=="lobby":
		drivers = d.m
		settings = [int(d.s[0]),int(d.s[1]),int(d.s[2]),int(d.s[3])]
		status = "Bağlandın. Başlangıcı kurucu yönetecek."
		if d.get("r") is String and d.r.length() == 12:
			_load_race(d.r)
	if phase=="loading" and d.get("r")==race_id and d.go > 0:
		start_time = int(d.go)
		phase = "race"

func can_start() -> bool:
	return is_host and phase=="lobby" and drivers.size()>=2

func begin() -> void:
	if not can_start():
		return
	_load_race(_token(12))
	_broadcast()

func _load_race(token: String) -> void:
	race_id = token
	phase = "loading"
	change_at = Time.get_ticks_msec()
	saved = [GameState.track_id, GameState.laps, GameState.saat, GameState.weather, GameState.mode, GameState.career_event]
	GameState.career_event = -1
	GameState.mode = GameState.MODE_RACE
	GameState.track_id = int(settings[0])
	GameState.laps = int(settings[1])
	GameState.saat = int(settings[2])
	GameState.weather = int(settings[3])
	launch.emit()

func ready_to_race() -> void:
	own_loaded = true
	loaded[uid] = true
	if not is_host and ping>=0:
		_send("loaded")

func elapsed() -> int:
	return Time.get_ticks_msec()+offset-start_time

func send_drive(car: RaceCar) -> void:
	var now := Time.get_ticks_msec()
	if phase != "race" or now - last_send < 100 or done.has(uid):
		return
	last_send = now
	var pos := car.global_position
	var vel := car.linear_velocity
	var q := car.global_basis.orthonormalized().get_rotation_quaternion()
	_send("state",{"v":[now,roundi(pos.x*100),roundi(pos.y*100),roundi(pos.z*100),roundi(q.x*10000),roundi(q.y*10000),roundi(q.z*10000),roundi(q.w*10000),roundi(vel.x*10),roundi(vel.z*10),car.track_idx,car.lap,int(car.nitro_active)]})

func _receive_drive(who: String, v, now: int) -> void:
	if not v is Array or v.size()!=13:
		return
	for value in v:
		if not _number(value) or absf(value)>1.0e12:
			return
	if v[0] <= sequence.get(who,-1) or v[10]<0 or v[10]>5000 or v[11]<0 or v[11]>int(settings[1])+1:
		return
	var pos := Vector3(v[1],v[2],v[3]) * .01
	var q := Quaternion(v[4],v[5],v[6],v[7]) * .0001
	var vel := Vector3(v[8],0,v[9]) * .1
	if pos.length()>6000 or absf(pos.y)>600 or vel.length()>230 or q.length_squared()<.95 or q.length_squared()>1.05:
		return
	sequence[who] = v[0]
	if not buffers.has(who):
		buffers[who] = []
	var samples: Array = buffers[who]
	samples.append([now, Transform3D(Basis(q.normalized()),pos),vel,int(v[10]),int(v[11]),v[12]==1])
	while samples.size()>5:
		samples.pop_front()

func draw_remote(car: RaceCar, who: String) -> void:
	if retired.has(who) or (not done.has(who) and phase=="race" and elapsed()>24000 and Time.get_ticks_msec()-int(seen.get(who,0))>24000):
		car.visible = false
		car.driver_name = "AYRILDI"
		car.track_idx = 0
		car.lap = 0
		return
	if done.has(who):
		car.is_finished = true
		car.finish_time = float(done[who])*.001
	if not buffers.has(who):
		return
	var a: Array = buffers[who]
	var when := Time.get_ticks_msec() - 125
	while a.size()>=2 and a[1][0]<=when:
		a.pop_front()
	var s: Array = a[0]
	var x: Transform3D = s[1]
	if a.size() > 1:
		var t := clampf(float(when-s[0])/maxf(float(a[1][0]-s[0]),1.0),0,1)
		x = x.interpolate_with(a[1][1], t)
	else:
		x.origin += s[2]*clampf((when-s[0])*.001,0.0,.15)
	car.global_transform = x
	car.speed = s[2].length()
	car.track_idx = car.track.widx(int(s[3]))
	car.lap = s[4]
	car.nitro_active = s[5]

func finish() -> void:
	if not done.has(uid):
		done[uid] = maxi(1,elapsed())
		_send("finish",{"ms":done[uid]})

func _depart(id: String) -> void:
	if done.has(id):
		return
	if id == host_uid:
		_fail("Kurucu odadan ayrıldı.")
	elif phase == "lobby":
		if slot(id)>=0:
			drivers.remove_at(slot(id))
	elif phase == "loading":
		_fail("Bir sürücü yükleme sırasında ayrıldı.")
	else:
		retired[id] = true
		if retired.size()+1>=drivers.size() and done.is_empty():
			_fail("Diğer sürücüler ayrıldı.")

func _fail(reason: String) -> void:
	# Tüm süreler alındıysa kurucu odadan ayrılsa dahi sonuç tablosu açık kalır.
	if phase=="race" and not drivers.is_empty() and done.size()==drivers.size():
		if link:
			link.shutdown()
		link=null
		return
	close_room()
	status = reason
	error_info = reason
	lost.emit(reason)

func close_room() -> void:
	if link:
		_send("bye")
		link.shutdown()
	link = null
	phase = "off"
	is_host = false
	drivers = []
	status = ""
	race_id = ""
	start_time = 0
	last_tick = 0
	last_ping = 0
	last_send = 0
	own_loaded = false
	offset = 0
	ping = -1
	best_ping = 100000
	loaded.clear()
	done.clear()
	retired.clear()
	seen.clear()
	buffers.clear()
	sequence.clear()
	if not saved.is_empty():
		GameState.track_id = saved[0]
		GameState.laps = saved[1]
		GameState.saat = saved[2]
		GameState.weather = saved[3]
		GameState.mode = saved[4]
		GameState.career_event = saved[5]
		saved.clear()
