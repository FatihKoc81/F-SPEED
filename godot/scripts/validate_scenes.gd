extends SceneTree
## CI doğrulaması: sahneler yüklenir, yarış başlatılır; oyuncu otomatik pilotla sürülür, araçların
## gerçekten ilerlediği, devrilmediği ve tur sayımının çalıştığı kontrol edilir.
## Çalıştırma: godot --headless --fixed-fps 60 --path godot --script res://scripts/validate_scenes.gd

const SIM_SECONDS := 75.0

func _initialize() -> void:
	call_deferred("_run")

func _pad_axis(axis: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 3 # TV'de kol 0 numara olmayabilir
	e.axis = axis
	e.axis_value = v
	Input.parse_input_event(e)

func _pad_button(b: int) -> void:
	for pressed in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 3
		e.button_index = b
		e.pressed = pressed
		Input.parse_input_event(e)

func _fail(failures: Array) -> void:
	for f in failures:
		printerr("FAIL: ", f)
	quit(1)

func _has_visible_glb_body(node: Node) -> bool:
	if node == null:
		return false
	var body := node.find_child("Body", true, false) as MeshInstance3D
	if body == null or body.mesh == null or not body.visible:
		return false
	var bounds := body.mesh.get_aabb()
	return bounds.size.x > 0.5 and bounds.size.y > 0.15 and bounds.size.z > 1.0

func _run() -> void:
	# SceneTree --script starts before autoload symbols exist. Load these after startup.
	var catalog = load("res://scripts/cars.gd")
	var visuals = load("res://scripts/car_visual.gd")
	var failures: Array = []
	var menu_ps := load("res://scenes/MainMenu.tscn") as PackedScene
	if menu_ps == null:
		_fail(["MainMenu.tscn yüklenemedi"])
		return
	var menu := menu_ps.instantiate()
	root.add_child(menu)
	for i in 5:
		await process_frame
	var home_car_root := menu.get("_car_root") as Node3D
	if not _has_visible_glb_body(home_car_root):
		_fail(["Ana menüde oyuncu aracının görünür 3B Body modeli yok"])
		return
	# 8.4: açılış ekranı sahibin resmi; 6 dokunma alanı resmin içinde ve ekranın içinde olmalı
	var home_pic := menu.get("_home_pic") as Control
	var hits: Array = menu.get("_home_hits")
	if home_pic == null or hits.size() != 6:
		_fail(["Açılış resmi veya 6 düğme alanı kurulmadı"])
		return
	var vrect := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for h in hits:
		var gr: Rect2 = (h as Control).get_global_rect()
		if not vrect.encloses(gr) or gr.size.x < 60:
			_fail(["Açılış düğme alanı ekran dışında: %s %s" % [h.name, gr]])
			return
	if menu.get("_play_btn") != hits[2]:
		_fail(["OYNA alanı _play_btn değil"])
		return
	print("HOME PICTURE OK: 6 düğme alanı ekranda, oyuncu aracı yüklü")
	print("SCENE OK: MainMenu")
	_pad_button(JOY_BUTTON_X)
	await process_frame
	var focused := root.gui_get_focus_owner()
	if focused == null or not (focused is Button):
		_fail(["Ana menüde kol için odaklı düğme yok"])
		return
	print("MENU PAD OK: odak '%s'" % focused.text)
	# 8.0: garajda alttaki şeritte odak değişince üstteki büyük araba da değişir
	menu.call("_open_garage")
	await process_frame
	var gcards: Array = menu.get("_g_cards")
	var vi0: int = menu.get("_view_idx")
	var target := (vi0 + 3) % gcards.size()
	(gcards[target][0] as Control).grab_focus()
	await process_frame
	if int(menu.get("_view_idx")) != target:
		_fail(["Garaj: alttaki karta gelince üstteki araç değişmedi (%d yerine %d)" % [int(menu.get("_view_idx")), target]])
		return
	# Fotoğraf yalnız kartta kalmalı. Gerçek modeli ve tüm aksları kontrol et.
	for i in catalog.CARS.size():
		(gcards[i][0] as Control).grab_focus()
		await process_frame
		var spec: Dictionary = catalog.CARS[i]
		var vis := home_car_root.get_child(0) as Node3D
		var wheels := 6 if spec.body.get("six", false) else 4
		if menu.call("_shown_car_id") != spec.id or not vis.is_visible_in_tree() or not _has_visible_glb_body(vis):
			_fail(["Garajda 3B model açılmadı: " + str(spec.id)])
			return
		var model := vis.get_child(0).get_child(0)
		if model.scene_file_path != visuals.model_path(spec.body) or vis.get_child_count() < wheels + 1:
			_fail(["Yanlış model veya eksik tekerlek: " + str(spec.id)])
			return
		for j in wheels:
			var wheel := vis.get_child(j + 1) as Node3D
			if wheel.get_child_count() == 0 or not is_equal_approx(wheel.position.y, catalog.wheel_r(spec.body)):
				_fail(["Tekerlek yere oturmadı: " + str(spec.id)])
				return
			if spec.id == "aerion" and absf(wheel.position.z - (1.11 if j < 2 else -1.54)) > 0.02:
				_fail(["Aerion NX aks hizası bozuk"])
				return
	print("GARAGE FLEET OK: ", catalog.CARS.size())
	# 8.4.1: dokunmatikte şerit kartları odak almaz (şerit kaymaz/kaynamaz), dokunuş seçer
	var gs_t = root.get_node("GameState")
	gs_t.pad_active = false
	menu.call("_garage_refresh")
	if (gcards[2][0] as Control).focus_mode != Control.FOCUS_NONE:
		_fail(["Garaj: dokunmatikte şerit kartı hâlâ odak alıyor"])
		return
	menu.call("_g_pick", 2)
	await process_frame
	if int(menu.get("_view_idx")) != 2:
		_fail(["Garaj: dokunmatikte karta dokununca araç seçilmedi"])
		return
	gs_t.pad_active = true
	menu.call("_garage_refresh")
	menu.call("_close_garage")
	await process_frame
	if not (menu.get("_car_root") as Node3D).visible:
		_fail(["Garaj kapanınca ana ekran aracı gizli kaldı"])
		return
	print("GARAGE FOCUS OK: şeritte odaklanan araç üstte gösteriliyor")
	# 5.2: kariyer haritası ve yarış ortamı ekranları gerçekten açılıp kapanıyor, seçim GameState'e yazılıyor
	menu.call("_open_career")
	await process_frame
	var cm = menu.get("_career")
	var cf := root.gui_get_focus_owner()
	if cm == null or not cm.visible or cf == null or not cm.is_ancestor_of(cf):
		_fail(["Kariyer haritası açılmadı / odak yok"])
		return
	cm.closed.emit()
	await process_frame
	var old_track: int = root.get_node("GameState").track_id
	menu.call("_start", "race")
	await process_frame
	var ep = menu.get("_env")
	var ef := root.gui_get_focus_owner()
	if ep == null or not ep.visible or ef == null or not ep.is_ancestor_of(ef):
		_fail(["Yarış ortamı ekranı açılmadı / odak yok"])
		return
	(ep.get("_tracks")[1] as Button).pressed.emit()
	if root.get_node("GameState").track_id != 1:
		_fail(["Yarış ortamı pist seçimi GameState'e yazılmadı"])
		return
	root.get_node("GameState").track_id = old_track
	menu.call("_close_env")
	await process_frame
	if ep.visible or not (menu.get("_menu_col").visible or menu.get("_home").visible):
		_fail(["Yarış ortamı kapanınca menü geri gelmedi"])
		return
	print("MENU SCREENS OK: kariyer haritası + yarış ortamı")
	# Menüde sentetik kol olayı PAD modunu açar; dokunmatik test için varsayılan moda dön.
	var menu_gs = root.get_node("GameState")
	menu_gs.pad_active = false
	menu_gs.control = root.get_node("GameState").CONTROL_PAD
	menu.queue_free()
	await process_frame

	var gs = root.get_node("GameState")
	gs.mode = "race"
	gs.laps = 3
	gs.rivals = 3
	var race_ps := load("res://scenes/Race.tscn") as PackedScene
	if race_ps == null:
		_fail(["Race.tscn yüklenemedi"])
		return
	var race := race_ps.instantiate()
	race.skip_intro = true
	root.add_child(race)
	current_scene = race
	await process_frame
	var track = race.track
	if track == null or track.count() < 800:
		failures.append("Pist üretilemedi")
	else:
		print("TRACK OK: %d örnek, %.0f m, %d bina" % [track.count(), track.length, track.building_count])
	if race.cars.size() != 4:
		failures.append("Araç sayısı 4 değil: %d" % race.cars.size())
	for race_car in race.cars:
		if not bool(race_car.visual.get("model", false)):
			failures.append("Yarış aracı GLB modelini kullanmıyor: %s" % race_car.name)
		elif not _has_visible_glb_body(race_car):
			failures.append("Yarış aracı sahnesinde görünür GLB gövdesi yok: %s" % race_car.name)
	if race.hud == null or race.hud.speedo == null or race.hud.touch == null:
		failures.append("HUD kurulmadı")
	if failures.size() > 0:
		_fail(failures)
		return
	# Ekran kontrolleri (2.1.0): kol kullanılınca gizlenir, ekrana dokununca geri gelir
	var gst = root.get_node("GameState")
	gst.control = gst.CONTROL_WHEEL
	gst.pad_active = true
	if not gst.touch_hidden():
		failures.append("Kol kullanılırken ekran kontrolleri gizlenmedi")
	var touch_event := InputEventScreenTouch.new()
	touch_event.pressed = true
	gst._input(touch_event)
	if gst.touch_hidden():
		failures.append("Ekrana dokununca direksiyon/gaz/fren/nitro/drift geri gelmedi")
	# 5.6.0: OYUN KOLU seçili ama kol bağlı/kullanılmıyor → ekran kontrolleri görünür; dokunmatik direksiyon sürüklemesi
	gst.control = gst.CONTROL_PAD
	gst.pad_active = false
	if Input.get_connected_joypads().size() == 0 and gst.touch_hidden():
		failures.append("Kol bağlı değilken ekran kontrolleri gizli")
	gst.control = gst.CONTROL_WHEEL
	var tc = race.hud.touch
	var ar: Vector2 = tc._area()
	var t0 := InputEventScreenTouch.new()
	t0.index = 5
	t0.pressed = true
	t0.position = Vector2(ar.x * 0.38, ar.y * 0.5)
	tc._input(t0)
	var dr := InputEventScreenDrag.new()
	dr.index = 5
	dr.position = t0.position + Vector2(ar.y * 0.12, 0)
	tc._input(dr)
	var st_right: float = tc.steer
	dr.position = t0.position + Vector2(-ar.y * 0.3, 0)
	tc._input(dr)
	var st_left: float = tc.steer
	t0.pressed = false
	tc._input(t0)
	# Simidin altından sağa itmek gerçek simit gibi SOLA çevirir; üstünden sağa = SAĞA
	tc._layout()
	var wc: Vector2 = tc._wheel_center
	var wr: float = tc._wheel_radius
	var tb := InputEventScreenTouch.new()
	tb.index = 6
	tb.pressed = true
	tb.position = wc + Vector2(0, wr * 0.85)
	tc._input(tb)
	var db := InputEventScreenDrag.new()
	db.index = 6
	db.position = wc + Vector2(wr * 0.6, wr * 0.65)
	tc._input(db)
	var st_bottom: float = tc.steer
	tb.pressed = false
	tc._input(tb)
	tb.pressed = true
	tb.position = wc + Vector2(0, -wr * 0.85)
	tc._input(tb)
	db.position = wc + Vector2(wr * 0.6, -wr * 0.65)
	tc._input(db)
	var st_top: float = tc.steer
	tb.pressed = false
	tc._input(tb)
	if st_bottom > -0.3 or st_top < 0.3:
		failures.append("Simit dönüşü yanlış: alttan sağa %.2f, üstten sağa %.2f" % [st_bottom, st_top])
	if st_right < 0.6 or st_left > -0.95 or tc.steer != 0.0:
		failures.append("Dokunmatik direksiyon: sağ %.2f sol %.2f bırak %.2f" % [st_right, st_left, tc.steer])
	print("TOUCH OK: kol ↔ ekran kontrolleri geçişi, kaydırmalı direksiyon sağ %.2f sol %.2f, simit alt→sağ %.2f üst→sağ %.2f" % [st_right, st_left, st_bottom, st_top])
	# Garaj: para, satın alma, parça, seçim; tüm araçlar kurulabilir
	var old_money: int = gst.money
	var old_car: String = gst.car_id
	var old_garage: Dictionary = gst.garage.duplicate(true)
	var buy_id: String = catalog.CARS[1]["id"]
	gst.garage.erase(buy_id)
	gst.money = int(catalog.CARS[1]["price"]) + 50000
	if not gst.buy_car(buy_id) or gst.car_id != buy_id or gst.money != 50000:
		failures.append("Garaj: araç satın alma çalışmıyor")
	if not gst.buy_upgrade("motor") or int(gst.car_cfg()["motor"]) != 1:
		failures.append("Garaj: motor parçası alınamıyor")
	if gst.car_stats()["power"] <= catalog.by_id(buy_id)["stats"]["power"]:
		failures.append("Garaj: motor parçası gücü artırmıyor")
	# 4.4: eski kayıt kimlikleri yeni filoya taşınır
	gst.garage = {"boga": {"owned": true, "motor": 2}, "kivilcim": {"owned": true}}
	gst.car_id = "boga"
	gst._migrate_fleet()
	if gst.car_id != "vanguard" or not gst.owns("vanguard") or int(gst.car_cfg("vanguard")["motor"]) != 2 or gst.garage.has("boga"):
		failures.append("Garaj: eski kayıt yeni filoya taşınmadı")
	if catalog.CARS.size() != 22:
		failures.append("Araç filosu tam 22 değil: %d" % catalog.CARS.size())
	var loaded_car_models := 0
	var catalog_ids := {}
	for c in catalog.CARS:
		var car_id := str(c.get("id", ""))
		if car_id.is_empty() or catalog_ids.has(car_id):
			failures.append("Araç kataloğunda boş/tekrarlanan kimlik: %s" % car_id)
		else:
			catalog_ids[car_id] = true
		var stats: Dictionary = c.get("stats", {})
		var body: Dictionary = c.get("body", {})
		for stat_key in ["kw", "top", "power", "grip", "steer", "nitro", "mass"]:
			if not stats.has(stat_key) or float(stats.get(stat_key, 0.0)) <= 0.0:
				failures.append("Araç performans verisi geçersiz: %s / %s" % [car_id, stat_key])
		for body_key in ["L", "W", "H", "ws"]:
			if not body.has(body_key) or float(body.get(body_key, 0.0)) <= 0.0:
				failures.append("Araç gövde ölçüsü geçersiz: %s / %s" % [car_id, body_key])
		if str(c.get("class", "")) not in ["D", "C", "B", "A", "S", "X"]:
			failures.append("Araç sınıfı geçersiz: %s" % car_id)
		var thumb_file := "res://assets/ui/cars/%s.png" % car_id
		if not ResourceLoader.exists(thumb_file):
			failures.append("Araç garaj görseli eksik: %s" % car_id)
		var model_file: String = visuals.model_path(c["body"])
		if model_file == "":
			failures.append("Araç modeli eksik: %s" % c["id"])
			continue
		var packed_model := load(model_file) as PackedScene
		if packed_model == null:
			failures.append("Araç GLB dosyası PackedScene olarak yüklenemedi: %s" % c["id"])
			continue
		var model_root := packed_model.instantiate()
		var model_meshes := model_root.find_children("*", "MeshInstance3D", true, false)
		if model_meshes.is_empty():
			failures.append("Araç modelinde MeshInstance3D yok: %s" % c["id"])
		else:
			loaded_car_models += 1
		model_root.free()
	if loaded_car_models != catalog.CARS.size():
		failures.append("Araç GLB doğrulaması eksik: %d/%d" % [loaded_car_models, catalog.CARS.size()])
	# Prosedürel ArrayMesh gövdeleri headless dummy renderer'da yüzey sorgusu hatası üretiyor.
	# GLB dosyaları ise artık tek tek yüklenip MeshInstance3D içerdikleri doğrulanıyor.
	gst.garage = old_garage
	gst.money = old_money
	gst.car_id = old_car
	gst.save_data()
	print("GARAGE OK: satın alma, parça, %d/%d 3D model ve garaj görseli" % [loaded_car_models, catalog.CARS.size()])
	if absf(gst.tilt_steer(0.016)) > 0.01:
		failures.append("Jiroskop sensörsüz ortamda sıfır vermiyor")
	# Oyun kolu testi: gerçek joypad olayları (RT gaz, sol analog sağa), Start ile duraklat/devam
	var player = race.player
	for c in race.cars:
		c.frozen = false
	race.state = "racing"
	var r1 := InputEventJoypadButton.new()
	r1.device = 3
	r1.button_index = JOY_BUTTON_RIGHT_SHOULDER
	r1.pressed = true
	Input.parse_input_event(r1)
	_pad_axis(JOY_AXIS_LEFT_X, 0.9)
	for i in 4:
		await process_frame
	if player.in_throttle < 0.9:
		failures.append("Kol R1 gaz vermiyor (%.2f)" % player.in_throttle)
	if player.in_steer < 0.6:
		failures.append("Kol sol analog direksiyon çalışmıyor (%.2f)" % player.in_steer)
	var r1u := InputEventJoypadButton.new()
	r1u.device = 3
	r1u.button_index = JOY_BUTTON_RIGHT_SHOULDER
	r1u.pressed = false
	Input.parse_input_event(r1u)
	_pad_axis(JOY_AXIS_LEFT_X, 0.0)
	_pad_button(JOY_BUTTON_START)
	await process_frame
	if not paused or not race.hud.is_paused_panel():
		failures.append("Kol Start ile oyun duraklamadı")
	elif root.gui_get_focus_owner() == null:
		failures.append("Duraklatma panelinde kol için odaklı düğme yok")
	_pad_button(JOY_BUTTON_START)
	await process_frame
	if paused:
		failures.append("Kol Start ile oyun devam etmedi")
	if not root.get_node("GameState").pad_active:
		failures.append("Kol kullanımı algılanmadı")
	# 8.0 kol düzeni: A onay (gaz değil), R1 gaz, R2 nitro, L1 fren, L2 el freni, Select kamera, B el freni
	var pad_map := {"ui_accept": JOY_BUTTON_A, "throttle": JOY_BUTTON_RIGHT_SHOULDER, "nitro": 16, "camera": JOY_BUTTON_BACK, "handbrake": JOY_BUTTON_B, "brake": JOY_BUTTON_LEFT_SHOULDER}
	for act in pad_map:
		var pe := InputEventJoypadButton.new()
		pe.device = 3
		pe.button_index = pad_map[act]
		pe.pressed = true
		if not InputMap.event_is_action(pe, act):
			failures.append("Kol düzeni: %s tuşu %s değil" % [pad_map[act], act])
	var ae := InputEventJoypadButton.new()
	ae.device = 3
	ae.button_index = JOY_BUTTON_A
	ae.pressed = true
	if InputMap.event_is_action(ae, "throttle"):
		failures.append("Kol düzeni: A hâlâ gaz")
	var lt := InputEventJoypadMotion.new()
	lt.device = 3
	lt.axis = JOY_AXIS_TRIGGER_LEFT
	lt.axis_value = 1.0
	if not InputMap.event_is_action(lt, "handbrake"):
		failures.append("Kol düzeni: L2 el freni değil")
	var rt := InputEventJoypadMotion.new()
	rt.device = 3
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 1.0
	if not InputMap.event_is_action(rt, "nitro") or InputMap.event_is_action(rt, "throttle"):
		failures.append("Kol düzeni: R2 nitro değil")
	var l2b := InputEventJoypadButton.new()
	l2b.device = 3
	l2b.button_index = 15
	l2b.pressed = true
	if not InputMap.event_is_action(l2b, "handbrake"):
		failures.append("Kol düzeni: L2 tuşu (Android 15) el freni değil")
	print("GAMEPAD OK: R1 gaz, R2 nitro, L1 fren, L2 el freni, Select kamera, A onay, analog direksiyon, Start duraklat/devam, menü odağı")
	# SHIFT: manuel vites D-pad yukarı/aşağı
	player.manual = true
	player.gear_sel = 1
	_pad_button(JOY_BUTTON_DPAD_UP)
	await process_frame
	if player.gear_sel != 2:
		failures.append("Manuel vites: D-pad yukarı vitesi artırmadı (%d)" % player.gear_sel)
	_pad_button(JOY_BUTTON_DPAD_DOWN)
	await process_frame
	if player.gear_sel != 1:
		failures.append("Manuel vites: D-pad aşağı vitesi düşürmedi (%d)" % player.gear_sel)
	player.manual = false
	print("GEARBOX OK: D-pad ▲▼ manuel vites")
	player.autopilot = true
	var max_kmh := 0.0
	var max_draft := 0.0
	var resets := 0
	var t := 0.0
	var last_report := 0.0
	var frames := int(SIM_SECONDS * float(Engine.physics_ticks_per_second))
	for f in frames:
		await physics_frame
		t += 1.0 / float(Engine.physics_ticks_per_second)
		max_kmh = maxf(max_kmh, player.kmh())
		for c in race.cars:
			max_draft = maxf(max_draft, c.draft)
		if t - last_report > 10.0:
			last_report = t
			var line := "t=%4.0fs " % t
			for c in race.cars:
				line += "| %s tur%d idx%d %3.0fkm/s " % [c.driver_name, c.lap, c.track_idx, c.kmh()]
			print(line)
	print("Oyuncu en yüksek hız: %.0f km/s, en iyi tur: %.2f s" % [max_kmh, player.best_lap])
	print("SHIFT PUAN: hassas %d, agresif %d, olay %d, en çok draft %.2f" % [race.points.prec, race.points.agg, race.points.events, max_draft])
	if race.points.total() <= 0:
		failures.append("Shift puanları: 75 sn yarışta hiç puan yok")
	if max_draft <= 0.05:
		failures.append("Draft hiç oluşmadı")
	if race.state != "racing" and race.state != "finished":
		failures.append("Yarış başlamadı (durum: %s)" % race.state)
	if max_kmh < 150.0:
		failures.append("Oyuncu aracı yeterince hızlanmadı: %.0f km/s" % max_kmh)
	for c in race.cars:
		if c.lap < 2:
			failures.append("%s bir turu tamamlayamadı (tur %d, idx %d)" % [c.driver_name, c.lap, c.track_idx])
		if c.global_transform.basis.y.dot(Vector3.UP) < 0.5:
			failures.append("%s devrik" % c.driver_name)
	if player.best_lap <= 0.0 or player.best_lap > 70.0:
		failures.append("Tur süresi beklenmedik: %.2f" % player.best_lap)
	# Sürüş yardımı: oyuncu direksiyona hiç dokunmadan tam gaz giderse araç yolda kalmalı (sahip: "yolda tutamıyorum")
	player.autopilot = false
	Input.action_press("throttle", 1.0)
	var start_prog: float = player.progress()
	var wall := 0
	var car_hits := 0
	var worst_lat := 0.0
	var af := 25 * Engine.physics_ticks_per_second
	for f2 in af:
		await physics_frame
		if player.wall_time > 0.2:
			wall += 1
		if player.car_touch_time > 0.2:
			car_hits += 1
		worst_lat = maxf(worst_lat, absf(race.track.lateral_offset(player.global_position, player.track_idx)))
	Input.action_release("throttle")
	var gained: float = (player.progress() - start_prog) * 2.0
	print("ASSIST: 25 sn elsiz sürüş %.0f m, duvar temas %.1f%%, araç teması %.1f%%, en çok yanal %.1f m" % [gained, 100.0 * wall / af, 100.0 * car_hits / af, worst_lat])
	if gained < 700.0:
		failures.append("Sürüş yardımı: elsiz sürüşte araç ilerleyemedi (%.0f m)" % gained)
	if wall > af * 0.08:
		failures.append("Sürüş yardımı: araç duvara sürtünüyor (%%%.1f)" % (100.0 * wall / af))
	# 3. aşama: kovalamaca modu (trafik + polis); oyuncu otomatik sürüşte, polis takip etmeli
	race.queue_free()
	await process_frame
	gs.mode = "chase"
	var chase = race_ps.instantiate()
	chase.skip_intro = true
	root.add_child(chase)
	current_scene = chase
	var min_police := 1e9
	for f3 in Engine.physics_ticks_per_second * 25:
		await physics_frame
		if f3 == 600:
			chase.player.autopilot = true
		for p in chase.police:
			min_police = minf(min_police, p.global_position.distance_to(chase.player.global_position))
	print("CHASE: %d polis, %d trafik, en yakın polis %.0f m, aranma %d, yakalanma %.2f, kaçış %.2f, durum %s" % [chase.police.size(), chase.traffic.size(), min_police, chase.heat, chase._bust, chase._escape, chase.state])
	if chase.police.size() < 2 or chase.traffic.size() < 5:
		failures.append("Kovalamaca: polis/trafik oluşmadı")
	if min_police > 60.0:
		failures.append("Kovalamaca: polis oyuncuya yaklaşamadı (%.0f m)" % min_police)
	for tcar in chase.traffic:
		if tcar.global_transform.basis.y.dot(Vector3.UP) < 0.5:
			failures.append("Trafik aracı devrik")
			break
	gs.mode = "race"
	# 3.0 pistleri (KIYI, LİMAN): pist ve tema kurulmalı, tüm araçlar (oyuncu otomatik pilotta) tur atmalı
	chase.queue_free()
	await process_frame
	# Pist betiği çalışma anında yüklenir (derleme anında otomatik yüklemeler henüz yok)
	var layouts: Array = load("res://scripts/track.gd").LAYOUTS
	for ti in range(1, layouts.size()):
		gs.track_id = ti
		gs.weather = 2 if ti == layouts.size() - 1 else 0 # son pist sisli
		var tr_race = race_ps.instantiate()
		tr_race.skip_intro = true
		root.add_child(tr_race)
		current_scene = tr_race
		await process_frame
		var tk = tr_race.track
		var tname: String = layouts[ti]["name"]
		if tk == null or tk.count() < 800 or tk.layout["id"] != layouts[ti]["id"]:
			failures.append("%s pisti üretilemedi" % tname)
			tr_race.queue_free()
			await process_frame
			continue
		tr_race.player.autopilot = true
		var top := 0.0
		# The frozen pass has a 45 m/s straight limit and a slower 296 m lake.
		var alpine: bool = tk.is_alpine()
		var seconds := 195 if alpine else int(maxf(95.0, tk.length / 42.0 + 25.0))
		for f4 in Engine.physics_ticks_per_second * seconds:
			await physics_frame
			top = maxf(top, tr_race.player.kmh())
		var line := "TRACK %s: %d örnek, %.0f m, %d bina, oyuncu en iyi tur %.2f s, en yüksek %.0f km/s" % [tname, tk.count(), tk.length, tk.building_count, tr_race.player.best_lap, top]
		for c in tr_race.cars:
			line += " | %s tur%d" % [c.driver_name, c.lap]
			if c.lap < 2:
				failures.append("%s: %s bir turu tamamlayamadı (tur %d, idx %d)" % [tname, c.driver_name, c.lap, c.track_idx])
			if c.global_transform.basis.y.dot(Vector3.UP) < 0.5:
				failures.append("%s: %s devrik" % [tname, c.driver_name])
		print(line)
		if tr_race.player.best_lap <= 0.0 or tr_race.player.best_lap > (180.0 if alpine else maxf(90.0, tk.length / 45.0)):
			failures.append("%s: tur süresi beklenmedik %.2f" % [tname, tr_race.player.best_lap])
		tr_race.queue_free()
		await process_frame
	gs.track_id = 0
	gs.weather = 0
	# 3.1: zamana karşı (hayalet), drift puanı, eleme, hız radarı, başarımlar
	var ghost_path: String = load("res://scripts/ghost.gd").path_for("merkez")
	if FileAccess.file_exists(ghost_path):
		DirAccess.remove_absolute(ghost_path)
	gs.mode = "time"
	var tt = race_ps.instantiate()
	tt.skip_intro = true
	root.add_child(tt)
	current_scene = tt
	await process_frame
	if tt.ghost == null or tt.cars.size() != 1 or tt.radars.size() != 2:
		failures.append("Zamana karşı: hayalet/radar kurulmadı (araç %d, radar %d)" % [tt.cars.size(), tt.radars.size()])
	else:
		tt.player.autopilot = true
		var saw_delta := false
		var ghost_visible := false
		for f5 in Engine.physics_ticks_per_second * 140:
			await physics_frame
			if tt.player.lap >= 2 and not is_nan(tt.ghost.delta_at(tt.player.track_idx)):
				saw_delta = true
			ghost_visible = ghost_visible or tt.ghost.playing
			if tt.state == "finished" or tt.player.lap >= 3:
				break
		print("TIME TRIAL: tur %d, hayalet %.2f s, canlı fark %s, hayalet görünür %s, radar rekoru %s" % [tt.player.lap, tt.ghost.best_time, str(saw_delta), str(ghost_visible), str(gs.radar_best)])
		if not tt.ghost.has_best() or not FileAccess.file_exists(ghost_path):
			failures.append("Zamana karşı: hayalet turu kaydedilmedi")
		if not saw_delta or not ghost_visible:
			failures.append("Zamana karşı: hayalet oynatılmadı / canlı fark yok")
	# Tekrar: kayıt var, oynatınca kendi kamerası, bitince eski kamera geri gelir
	var cam_before = tt.get_viewport().get_camera_3d()
	tt.replay.start()
	for f7 in 20:
		await process_frame
	var replay_cam_ok: bool = tt.replay.playing and tt.get_viewport().get_camera_3d() != cam_before
	tt.replay.stop()
	await process_frame
	print("REPLAY: %d kare, oynatma %s, kamera geri %s" % [tt.replay.frames(), str(replay_cam_ok), str(tt.get_viewport().get_camera_3d() == cam_before)])
	if tt.replay.frames() < 300 or not replay_cam_ok or tt.get_viewport().get_camera_3d() != cam_before:
		failures.append("Tekrar: kayıt/oynatma çalışmıyor")
	# Fotoğraf modu: duraklatmada kendi kamerası, filtre ortamı değiştirir, çıkınca her şey geri gelir
	var cam_race = tt.camera
	var sat0: float = tt.env.environment.adjustment_saturation
	paused = true
	tt._open_photo()
	await process_frame
	var photo_cam_ok: bool = tt.photo.active and tt.get_viewport().get_camera_3d() == tt.photo.cam and not tt.hud.visible
	tt.photo._set_filter(2)
	var bw_ok: bool = tt.env.environment.adjustment_saturation == 0.0
	tt.photo.zoom(3.0)
	await process_frame
	var d_ok: bool = absf(tt.photo.cam.global_position.distance_to(tt.player.global_position + Vector3(0, 0.6, 0)) - tt.photo.dist) < 0.5
	tt.photo.close()
	await process_frame
	var back_ok: bool = tt.get_viewport().get_camera_3d() == cam_race and tt.hud.visible and tt.env.environment.adjustment_saturation == sat0 and tt.hud.is_paused_panel()
	paused = false
	tt.hud.show_pause(false)
	print("PHOTO: kamera %s, S/B %s, mesafe %s, geri %s" % [str(photo_cam_ok), str(bw_ok), str(d_ok), str(back_ok)])
	if not (photo_cam_ok and bw_ok and d_ok and back_ok):
		failures.append("Fotoğraf modu çalışmıyor")
	if load("res://scripts/achievements.gd").met("photo", gs) != (gs.photos >= 1):
		failures.append("Fotoğrafçı başarımı yanlış")
	tt.queue_free()
	await process_frame
	var g2 = load("res://scripts/ghost.gd").new()
	var tk0 = load("res://scripts/track.gd").new()
	tk0.layout = layouts[0]
	tk0.CONTROL_POINTS = layouts[0]["points"]
	if tk0.is_world():
		load("res://scripts/dunya.gd").yol_verisi(tk0)
	else:
		tk0._compute_samples()
	g2.track = tk0
	g2.key = "merkez"
	g2._load()
	if not g2.has_best():
		failures.append("Zamana karşı: kayıtlı hayalet dosyadan okunamadı")
	g2.free()
	tk0.free()
	# Drift puanı: kesintisiz drift çarpanı büyütür, bitince bankaya geçer, çarpma komboyu siler
	var dcar = load("res://scripts/car.gd").new()
	var ds = load("res://scripts/drift_score.gd").new()
	ds.bind(dcar)
	dcar.drifting = true
	dcar.speed = 25.0
	dcar.drift_amount = 0.8
	dcar.slip_angle = deg_to_rad(32.0)
	dcar.frozen = false
	for i in 300:
		ds.tick(1.0 / 60.0)
	var m_peak: int = ds.mult
	dcar.drifting = false
	for i in 60:
		ds.tick(1.0 / 60.0)
	var banked: int = ds.score
	dcar.drifting = true
	for i in 60:
		ds.tick(1.0 / 60.0)
	dcar.wall_time = 0.3
	ds.tick(1.0 / 60.0)
	print("DRIFT: çarpan %d, bankaya %d, çarpınca kombo %.0f" % [m_peak, banked, ds.combo])
	if m_peak < 3 or banked <= 0 or ds.combo != 0.0 or ds.score != banked:
		failures.append("Drift puanı kuralları yanlış (çarpan %d, puan %d, kombo %.0f)" % [m_peak, banked, ds.combo])
	ds.free()
	dcar.free()
	# Eleme: 6 araç, 35. saniyede sondaki elenir
	gs.mode = "elim"
	var el = race_ps.instantiate()
	el.skip_intro = true
	root.add_child(el)
	current_scene = el
	await process_frame
	var el_start: int = el.cars.size()
	for c in el.cars:
		c.frozen = false
	el.state = "racing"
	el.player.autopilot = true
	for f6 in Engine.physics_ticks_per_second * 40:
		await physics_frame
	print("ELIM: başta %d araç, 40 sn sonra %d, elenen %d, durum %s" % [el_start, el.cars.size(), el.eliminated.size(), el.state])
	if el_start != 6 or (el.eliminated.size() < 1 and el.state != "finished"):
		failures.append("Eleme: araç sayısı/eleme yanlış (%d → %d)" % [el_start, el.cars.size()])
	el.queue_free()
	await process_frame
	gs.mode = "race"
	# Başarımlar: koşul sağlanınca bir kez açılır ve ödül verir
	var old_ach: Dictionary = gs.achievements.duplicate()
	var old_m: int = gs.money
	var old_w: int = gs.wins
	gs.achievements = {}
	gs.wins = 1
	var fresh: Array = gs.check_achievements()
	var got_first := false
	for a in fresh:
		got_first = got_first or a["id"] == "first_win"
	if not got_first or gs.check_achievements().size() != 0:
		failures.append("Başarımlar: ilk zafer açılmadı ya da iki kez açıldı")
	gs.achievements = old_ach
	gs.money = old_m
	gs.wins = old_w
	gs.save_data()
	# Günlük görevler: 3 farklı görev, km görevi sürüşle ilerler, bitince bir kez ödül
	gs.daily_date = ""
	gs.ensure_daily()
	var ids := {}
	for dt in gs.daily:
		ids[dt["id"]] = true
	if gs.daily.size() != 3 or ids.size() != 3:
		failures.append("Günlük görevler: 3 farklı görev üretilmedi")
	gs.daily[0] = {"id": "km", "goal": 5, "base": gs.total_km, "done": false}
	# Bugünün diğer görevleri (tarihe bağlı; ör. ikinci bir km görevi) sonucu bozmasın
	gs.daily[1]["done"] = true
	gs.daily[2]["done"] = true
	var m0: int = gs.money
	gs.total_km += 2.5
	if absf(gs.daily_progress(gs.daily[0]) - 0.5) > 0.01:
		failures.append("Günlük görevler: ilerleme yanlış")
	gs.total_km += 3.0
	var dn: Array = gs.check_daily()
	if dn.size() != 1 or gs.money != m0 + 5000 or gs.check_daily().size() != 0:
		failures.append("Günlük görevler: ödül yanlış")
	gs.total_km -= 5.5
	gs.money = m0
	gs.daily_date = ""
	gs.save_data()
	for mf in ["menu", "race", "race2"]:
		if load("res://assets/music/%s.ogg" % mf) == null:
			failures.append("Müzik yüklenemedi: " + mf)
	print("MODES OK: zamana karşı, drift, eleme, başarımlar (%d)" % load("res://scripts/achievements.gd").LIST.size())
	# Kariyer: yıldız kuralları, etkinlik ayarları, kademe kilidi, sürücü seviyesi
	var ev_race: Dictionary = root.get_node("GameState").CAREER[0]
	var ev_time: Dictionary = root.get_node("GameState").CAREER[1]
	if root.get_node("GameState").stars_for(ev_race, 1, 99999, 0.0) != 3 or root.get_node("GameState").stars_for(ev_race, 2, 99999, 0.0) != 1 or root.get_node("GameState").stars_for(ev_race, 5, 0, 0.0) != 0:
		failures.append("Kariyer: yarış yıldızları yanlış")
	if root.get_node("GameState").stars_for(ev_time, 1, 0, float(ev_time["times"][2]) - 0.1) != 3 or root.get_node("GameState").stars_for(ev_time, 1, 0, float(ev_time["times"][0]) + 1.0) != 0:
		failures.append("Kariyer: zamana karşı yıldızları yanlış")
	var ev_drift: Dictionary = {}
	var ev_elim: Dictionary = {}
	for e in root.get_node("GameState").CAREER:
		if e["type"] == "drift":
			ev_drift = e
		elif e["type"] == "elim":
			ev_elim = e
	if ev_drift.is_empty() or ev_elim.is_empty():
		failures.append("Kariyer: drift/eleme etkinliği yok")
	elif root.get_node("GameState").stars_for(ev_drift, 1, int(ev_drift["scores"][1]), 0.0) != 2 or root.get_node("GameState").stars_for(ev_elim, 1, 0, 0.0) != 3 or root.get_node("GameState").stars_for(ev_elim, 4, 0, 0.0) != 0:
		failures.append("Kariyer: drift/eleme yıldızları yanlış")
	var old_stars: Dictionary = gs.career_stars.duplicate()
	var old_xp: int = gs.xp
	var old_pa: Array = [gs.prec_total, gs.agg_total]
	var old_money2: int = gs.money
	gs.career_stars = {}
	if gs.tier_unlocked(1) or not gs.tier_unlocked(0):
		failures.append("Kariyer: kademe kilidi yanlış")
	gs.career_event = 3
	if gs.race_laps() != int(root.get_node("GameState").CAREER[3]["laps"]) or gs.race_rivals() != int(root.get_node("GameState").CAREER[3]["rivals"]):
		failures.append("Kariyer: etkinlik tur/rakip ayarı uygulanmadı")
	var res: Array = gs.finish_career(1, 99999, 50.0)
	if int(res[0]) != 3 or gs.total_stars() != 3 or int(res[1]) != int(root.get_node("GameState").CAREER[3]["reward"]):
		failures.append("Kariyer: sonuç kaydı yanlış %s" % str(res))
	gs.career_event = -1
	gs.xp = 0
	var lv: Array = gs.add_points(1200, 400)
	if gs.driver_level() != 2 or int(lv[0]) != 1:
		failures.append("Sürücü seviyesi: XP seviye atlatmadı (sv %d)" % gs.driver_level())
	gs.career_stars = old_stars
	gs.xp = old_xp
	gs.prec_total = old_pa[0]
	gs.agg_total = old_pa[1]
	gs.money = old_money2
	gs.save_data()
	print("CAREER OK: %d etkinlik, %d kademe, yıldız ve seviye kuralları" % [root.get_node("GameState").CAREER.size(), root.get_node("GameState").TIERS.size()])
	# Uygulama içi güncelleme: yeni versionCode'lu APK sürümü kartı açmalı, eskisi açmamalı
	var upd = load("res://scripts/updater.gd").new()
	root.add_child(upd)
	await process_frame
	var rel_old := JSON.stringify([{"name": "eski", "body": "versionCode=1", "assets": [{"name": "a.apk", "browser_download_url": "https://x/a.apk"}]}])
	upd._on_releases(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), rel_old.to_utf8_buffer())
	if upd._panel.visible:
		failures.append("Güncelleme: eski sürüm için kart açıldı")
	var rel_new := JSON.stringify([{"name": "F-SPEED 99", "body": "versionCode=9999", "assets": [{"name": "F-SPEED-Android.apk", "browser_download_url": "https://x/b.apk"}]}])
	upd._on_releases(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), rel_new.to_utf8_buffer())
	if not upd._panel.visible or upd._apk_url != "https://x/b.apk":
		failures.append("Güncelleme: yeni sürüm kartı açılmadı")
	upd.queue_free()
	print("UPDATER OK")
	if failures.size() > 0:
		_fail(failures)
		return
	print("VALIDATION OK")
	quit(0)
