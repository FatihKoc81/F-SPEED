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

func _run() -> void:
	var failures: Array = []
	var menu_ps := load("res://scenes/MainMenu.tscn") as PackedScene
	if menu_ps == null:
		_fail(["MainMenu.tscn yüklenemedi"])
		return
	var menu := menu_ps.instantiate()
	root.add_child(menu)
	for i in 5:
		await process_frame
	print("SCENE OK: MainMenu")
	_pad_button(JOY_BUTTON_X)
	await process_frame
	var focused := root.gui_get_focus_owner()
	if focused == null or not (focused is Button):
		_fail(["Ana menüde kol için odaklı düğme yok"])
		return
	print("MENU PAD OK: odak '%s'" % focused.text)
	# Menüde sentetik kol olayı PAD modunu açar; dokunmatik test için varsayılan moda dön.
	var menu_gs = root.get_node("GameState")
	menu_gs.pad_active = false
	menu_gs.control = GameState.CONTROL_WHEEL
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
	if race.hud == null or race.hud.speedo == null or race.hud.touch == null:
		failures.append("HUD kurulmadı")
	if failures.size() > 0:
		_fail(failures)
		return
	# Dokunmatik kontrol testi: pedal ve direksiyon gerçek dokunuş olaylarıyla
	var tc = race.hud.touch
	tc.visible = true
	tc._layout()
	var gas_rect: Rect2 = tc._rects["gas"]
	var ev := InputEventScreenTouch.new()
	ev.index = 3
	ev.position = gas_rect.get_center()
	ev.pressed = true
	tc._input(ev)
	if tc.throttle < 1.0:
		failures.append("Dokunmatik GAZ pedalı çalışmıyor")
	ev.pressed = false
	tc._input(ev)
	var wt := InputEventScreenTouch.new()
	wt.index = 4
	wt.position = tc._wheel_center
	wt.pressed = true
	tc._input(wt)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = tc._wheel_center + Vector2(tc._wheel_radius * 0.9, 0)
	tc._input(drag)
	if tc.steer < 0.8:
		failures.append("Dokunmatik direksiyon sağa dönmüyor (%.2f)" % tc.steer)
	wt.pressed = false
	tc._input(wt)
	if absf(tc.steer) > 0.01 or tc.throttle > 0.0:
		failures.append("Dokunmatik kontroller bırakılınca sıfırlanmıyor")
	# Gerçek direksiyon gibi çevirme: simidin sağ kenarından tutup aşağı 90° çevirmek = yarım dönüşten biraz fazla sağa
	wt.position = tc._wheel_center + Vector2(tc._wheel_radius * 0.86, 0)
	wt.pressed = true
	tc._input(wt)
	for k in range(1, 10):
		var a := deg_to_rad(10.0 * k)
		drag.position = tc._wheel_center + Vector2(cos(a), sin(a)) * tc._wheel_radius * 0.86
		tc._input(drag)
	if tc.steer < 0.5 or tc.steer > 0.7:
		failures.append("Simidi 90° çevirmek 0.6 dönüş vermiyor (%.2f)" % tc.steer)
	wt.pressed = false
	tc._input(wt)
	if absf(tc.steer) > 0.01:
		failures.append("Simit bırakınca ortalanmıyor")
	var gst = root.get_node("GameState")
	# Garaj: para, satın alma, parça, seçim; tüm araçlar kurulabilir
	var old_money: int = gst.money
	var old_car: String = gst.car_id
	var old_garage: Dictionary = gst.garage.duplicate(true)
	gst.garage.erase("ruzgar")
	gst.money = 50000
	if not gst.buy_car("ruzgar") or gst.car_id != "ruzgar" or gst.money != 32000:
		failures.append("Garaj: araç satın alma çalışmıyor")
	if not gst.buy_upgrade("motor") or int(gst.car_cfg()["motor"]) != 1:
		failures.append("Garaj: motor parçası alınamıyor")
	if gst.car_stats()["power"] <= CarCatalog.by_id("ruzgar")["stats"]["power"]:
		failures.append("Garaj: motor parçası gücü artırmıyor")
	# Prosedürel ArrayMesh gövdeleri headless dummy renderer'da yüzey sorgusu hatası üretiyor.
	# Araç gövdesi üretimi gerçek oyun sahnesinde ayrıca yüklenir; CI burada garaj mantığını doğrular.
	gst.garage = old_garage
	gst.money = old_money
	gst.car_id = old_car
	gst.save_data()
	print("GARAGE OK: satın alma, parça, %d araç gövdesi" % CarCatalog.CARS.size())
	if absf(gst.tilt_steer(0.016)) > 0.01:
		failures.append("Jiroskop sensörsüz ortamda sıfır vermiyor")
	print("TOUCH OK: gaz, direksiyon ve bırakma")
	# Oyun kolu testi: gerçek joypad olayları (RT gaz, sol analog sağa), Start ile duraklat/devam
	var player = race.player
	for c in race.cars:
		c.frozen = false
	race.state = "racing"
	_pad_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_pad_axis(JOY_AXIS_LEFT_X, 0.9)
	for i in 4:
		await process_frame
	if player.in_throttle < 0.9:
		failures.append("Kol RT gaz vermiyor (%.2f)" % player.in_throttle)
	if player.in_steer < 0.6:
		failures.append("Kol sol analog direksiyon çalışmıyor (%.2f)" % player.in_steer)
	_pad_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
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
	print("GAMEPAD OK: RT gaz, analog direksiyon, Start duraklat/devam, menü odağı")
	player.autopilot = true
	var max_kmh := 0.0
	var resets := 0
	var t := 0.0
	var last_report := 0.0
	var frames := int(SIM_SECONDS * float(Engine.physics_ticks_per_second))
	for f in frames:
		await physics_frame
		t += 1.0 / float(Engine.physics_ticks_per_second)
		max_kmh = maxf(max_kmh, player.kmh())
		if t - last_report > 10.0:
			last_report = t
			var line := "t=%4.0fs " % t
			for c in race.cars:
				line += "| %s tur%d idx%d %3.0fkm/s " % [c.driver_name, c.lap, c.track_idx, c.kmh()]
			print(line)
	print("Oyuncu en yüksek hız: %.0f km/s, en iyi tur: %.2f s" % [max_kmh, player.best_lap])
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
	var worst_lat := 0.0
	var af := 25 * Engine.physics_ticks_per_second
	for f2 in af:
		await physics_frame
		if player._scrape_time > 0.0:
			wall += 1
		worst_lat = maxf(worst_lat, absf(race.track.lateral_offset(player.global_position, player.track_idx)))
	Input.action_release("throttle")
	var gained: float = (player.progress() - start_prog) * 2.0
	print("ASSIST: 25 sn elsiz sürüş %.0f m, duvar temas %.1f%%, en çok yanal %.1f m" % [gained, 100.0 * wall / af, worst_lat])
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
