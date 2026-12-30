extends SceneTree
## Geliştirici aracı: çevrim içi yarışı iki ayrı oyunla dener (aynı makinede, Wi-Fi odası yolu).
## ROL=kur|katil ODA=/tmp/oda.txt PIST=0 FSPEED_TEST_LAN=1 godot --headless --path godot --script res://tools/net_testi.gd

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	load("res://scripts/title_screen.gd").shown = true
	var kur := OS.get_environment("ROL") == "kur"
	var oda := OS.get_environment("ODA")
	var ad := "KURUCU" if kur else "KATILAN"
	var gs := root.get_node("GameState")
	var net := root.get_node("RaceNet")
	gs.set_process(false)
	gs.quality = 0
	gs.car_id = "stormline" if kur else "goliath"
	var menu: Node = (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await create_timer(1.0).timeout
	menu.call("_cevrim_ici")
	await create_timer(0.5).timeout
	if kur:
		net.open_room(true, "", OS.get_environment("INTERNET") != "1")
		net.settings[0] = int(OS.get_environment("PIST")) if OS.get_environment("PIST") != "" else 0
		net.settings[1] = 1
		var f := FileAccess.open(oda, FileAccess.WRITE)
		f.store_string(net.code)
		f.close()
	else:
		for i in 200:
			if FileAccess.file_exists(oda) and FileAccess.get_file_as_string(oda).length() >= 8:
				break
			await create_timer(0.1).timeout
		net.open_room(false, FileAccess.get_file_as_string(oda))
	print(ad, " oda ", net.code.length(), " hane, durum: ", net.status)
	var t0 := Time.get_ticks_msec()
	while net.phase in ["dial", "lobby"] and Time.get_ticks_msec() - t0 < 40000:
		if kur and net.can_start():
			await create_timer(1.0).timeout
			net.begin()
			break
		await process_frame
	print(ad, " evre ", net.phase, " sürücü ", net.drivers.size(), " hata: ", net.error_info)
	while current_scene == null or not current_scene.has_method("_net_kur") or current_scene.get("player") == null:
		await process_frame
		if Time.get_ticks_msec() - t0 > 90000:
			print(ad, " BASARISIZ yarış açılmadı")
			quit(1)
			return
	var race := current_scene
	var p = race.player
	p.autopilot = true
	var uzak = race.net_rakip.values()[0]
	var ens := 0.0
	var son: Vector3 = uzak.global_position
	var sn := 0
	var kopuk := false
	var kopar := not kur and OS.get_environment("KOPAR") == "1" and net.link != null and net.link.lan == null
	while race.state != "finished" and Time.get_ticks_msec() - t0 < 420000 and is_instance_valid(race) and current_scene == race:
		await process_frame
		if kopar and race.state == "racing" and p.lap >= 1 and p.track_idx > 200:
			kopar = false
			print(ad, " bağlantı bilerek kesildi")
			net.link.socket.close(1000)
		if net.link != null and net.link.yeniden != kopuk:
			kopuk = net.link.yeniden
			print(ad, " yeniden bağlanıyor" if kopuk else " geri bağlandı", " uzaktaki araç görünür: ", uzak.visible)
		ens = maxf(ens, uzak.global_position.distance_to(son) if race.state == "racing" else 0.0)
		son = uzak.global_position
		var s := int((Time.get_ticks_msec() - t0) / 5000.0)
		if s != sn:
			sn = s
			print("%s %3d sn %s ben idx=%d tur=%d %.0f km/s | uzak idx=%d tur=%d %.0f km/s gecikme=%d ms" % [ad, s * 5, race.state, p.track_idx, p.lap, p.speed * 3.6, uzak.track_idx, uzak.lap, uzak.speed * 3.6, net.ping])
	print(ad, " durum ", race.state if is_instance_valid(race) else "sahne kapandı", " en büyük kare atlaması %.1f m" % ens, " hata: ", net.error_info)
	for i in 6000:
		await process_frame
		if net.done.size() >= 2 or not is_instance_valid(race):
			break
	await create_timer(2.0).timeout
	print(ad, " SONUC ", net.done.size(), " araç bitirdi")
	if is_instance_valid(race):
		print(race.get("_net_tablo"))
	print(ad, " BASARILI" if net.done.size() == 2 else " BASARISIZ")
	await create_timer(1.0).timeout
	quit(0 if net.done.size() == 2 else 1)
