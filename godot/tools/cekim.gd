extends SceneTree
## Geliştirici aracı (dışa aktarılmaz): sürümleri aynı ekranlarda karşılaştırmak için görüntü alır.
## CEKIM=klasör ARABA=goliath,asteron9r xvfb-run godot --rendering-driver vulkan --rendering-method mobile --script res://tools/cekim.gd
## BOLUM: menu,garaj,liste,ortam,yaris (virgülle), BOY=2400x1080, KALITE=0..4

var out := ""
var parts: PackedStringArray

func _initialize() -> void:
	call_deferred("_run")

func _env(n: String, d: String) -> String:
	var v := OS.get_environment(n)
	return v if v != "" else d

func _shot(name: String, wait := 6) -> void:
	for i in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out + "/" + name + ".jpg", 0.93)
	print("CEKIM ", name)

func _run() -> void:
	out = _env("CEKIM", "/tmp")
	parts = _env("BOLUM", "menu,garaj,liste,yaris").split(",")
	var wh := _env("BOY", "2400x1080").split("x")
	root.size = Vector2i(int(wh[0]), int(wh[1]))
	var gs := root.get_node("GameState")
	gs.quality = int(_env("KALITE", "3"))
	gs.set_process(false) # kendi kendine çözünürlük düşürmesin
	load("res://scripts/title_screen.gd").shown = true
	if _env("GOLGE", "") != "":  # aracı malzeme malzeme çizdirir: sürücü çökerse son satır suçluyu gösterir
		var dn := Node3D.new()
		root.add_child(dn)
		var km := Camera3D.new()
		km.position = Vector3(2.5, 1.5, 6.0)
		dn.add_child(km)
		km.look_at(Vector3(0, 0.6, 0))
		var CV: GDScript = load("res://scripts/car_visual.gd")
		var CC: GDScript = load("res://scripts/cars.gd")
		for id in _env("GOLGE", "").split(","):
			for yan in [0, 1, 2]:
				var kok := Node3D.new()
				dn.add_child(kok)
				var car: Dictionary = CC.by_id(id)
				var st: Dictionary = gs.style_for(id)
				st["interior"] = true
				var d: Dictionary = CV.build(kok, st["paint"], false, car["body"], st)
				if yan == 1:
					CV.yansima_garaj(d["paint"])
				elif yan == 2:
					CV.yansima_yaris(d["paint"], 0)
				var tk := Node3D.new()
				kok.add_child(tk)
				CV.build_wheel(tk, 0.35, true, st["rim"], 0, car["body"])
				var gr := {}
				for mi: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
					mi.visible = false
					var m: Material = mi.get_active_material(0) if mi.mesh and mi.mesh.get_surface_count() > 0 else null
					var ad: String = m.shader.resource_path.get_file() if m is ShaderMaterial and m.shader else ("std" if m else "yok")
					if not gr.has(ad):
						gr[ad] = []
					gr[ad].append(mi)
				for ad in gr:
					print("GOLGE ", id, " yansima=", yan, " ", ad, " ", gr[ad].size())
					for mi in gr[ad]:
						mi.visible = true
					for i in 4:
						await process_frame
				kok.free()
		dn.free()
		print("GOLGE tamam")
	if "menu" in parts or "garaj" in parts or "liste" in parts or "ortam" in parts or "filo" in parts:
		var menu: Node = (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate()
		root.add_child(menu)
		if "menu" in parts:
			await _shot("menu", 20)
			if menu.get("_home_hits") != null and "mini" in parts:
				var esk := root.size
				gs.pad_active = true
				(menu.get("_home_hits")[0] as Control).grab_focus()
				await _shot("menu_garaj_secili", 20)
				menu.get("_play_btn").grab_focus()
				await _shot("menu_oyna_secili", 20)
				gs.pad_active = false
				for b: Array in [["16x9", 1600, 900], ["4x3", 1200, 900], ["21x9", 1680, 720]]:
					root.size = Vector2i(b[1], b[2])
					await _shot("menu_" + str(b[0]), 12)
				root.size = esk
			menu.call("_go_play")
			await _shot("yaris_menu", 20)
		if "garaj" in parts:
			menu.call("_open_garage")
			for id in _env("ARABA", "goliath,asteron9r,heritage72,regents").split(","):
				var i: int = CarCatalog.index_of(id)
				if CarCatalog.CARS[i]["id"] != id:
					print("YOK ", id)
					continue
				menu.set("_view_idx", i)
				menu.call("_garage_refresh")
				menu.call("_rebuild_car")
				menu.call("_place_camera")
				menu.call("_g_focus_card")
				await _shot("garaj_" + id, 14)
		if "incele" in parts and menu.get("_inceleme") != null:
			var inc = menu.get("_inceleme")
			menu.set("_view_idx", CarCatalog.index_of("stormline"))
			menu.call("_garage_refresh")
			menu.call("_rebuild_car")
			inc.goster(true)
			for k in 3:
				inc.isik = k
				inc.isik_uygula()
				await _shot("incele_isik%d" % k, 30)
			inc.isik = 0
			inc.isik_uygula()
			for k in 5:
				inc._aci_degis()
				await _shot("incele_aci%d" % (k + 1), 60)
			inc._yakinlas(1.8)
			for id in ["kaya", "goliath", "aerion", "fr1"]:
				menu.set("_view_idx", CarCatalog.index_of(id))
				menu.call("_rebuild_car")
				inc.aci = -1
				inc._aci_degis()
				inc._yakinlas(1.0)
				await _shot("incele_" + id, 60)
			inc.goster(false)
		if "filo" in parts:
			# bütün araçlar: garaj görünümü, ön ve arka çapraz yakın bakış
			menu.call("_open_garage")
			var inc2 = menu.get("_inceleme")
			for id in _env("ARABA", "stormline").split(","):
				menu.set("_view_idx", CarCatalog.index_of(id))
				menu.call("_garage_refresh")
				menu.call("_rebuild_car")
				menu.call("_place_camera")
				menu.call("_g_focus_card")
				await _shot("g_" + id, 5)
				inc2.goster(true)
				for a: Array in [["o", 0, 1.25], ["a", 2, 1.25]]:
					inc2.yaw = inc2.ACILAR[a[1]][1]
					inc2._hedef_yaw = inc2.yaw
					inc2.yuk = inc2.ACILAR[a[1]][2]
					inc2._yakinlas(a[2])
					await _shot(str(a[0]) + "_" + id, 4)
				inc2.goster(false)
		if "liste" in parts:
			menu.call("_open_car_list")
			await _shot("liste", 12)
			menu.get("_clist").visible = false
		if "ortam" in parts:
			menu.call("_close_garage")
			menu.call("_start", "race")
			await _shot("ortam", 12)
		if "ayar" in parts:
			menu.call("_close_garage")
			menu.call("_open_settings")
			await _shot("ayarlar", 12)
		if "cevrim" in parts and menu.has_method("_cevrim_ici"):
			menu.call("_close_settings")
			menu.call("_cevrim_ici")
			await _shot("cevrim_ici", 12)
			var oda = menu.get("_odalar")
			var net := root.get_node("RaceNet")
			net.is_host = true
			net.uid = "AAAAAAAAAAAA"
			net.code = "K7M4PX2R"
			net.phase = "lobby"
			net.drivers = [["AAAAAAAAAAAA", 0, 0, 0, 0, 0, 0], ["BBBBBBBBBBBB", 2, 0, 0, 0, 0, 0]]
			net.status = "Yarışa hazır."
			await _shot("cevrim_oda", 30)
			net.close_room()
			oda.queue_free()
		menu.queue_free()
		await process_frame
	if "giris" in parts:
		# Yarış öncesi tanıtım ve bitiş kamerası
		for ps in _env("PIST", "0").split(","):
			gs.track_id = int(ps)
			gs.career_event = -1
			gs.car_id = _env("SUR", "stormline")
			var r2: Node = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
			root.add_child(r2)
			current_scene = r2
			var gec := 0
			for sn in [1.8, 3.6, 4.8, 6.6]:
				RenderingServer.render_loop_enabled = false
				while gec < int(sn * 60.0):
					await process_frame
					gec += 1
				RenderingServer.render_loop_enabled = true
				await _shot("giris%s_%d" % [ps, int(sn * 10.0)], 2)
				gec += 2
			r2.get("cine").finish_intro()
			r2.call("_finish_cinematic", "1. OLDUN", false)
			RenderingServer.render_loop_enabled = false
			for i in 60:
				await process_frame
			RenderingServer.render_loop_enabled = true
			await _shot("bitis%s" % ps, 3)
			r2.queue_free()
			await process_frame
	if "yaris" in parts:
		gs.track_id = int(_env("PIST", "0"))
		if "ideal_cizgi" in gs:
			gs.ideal_cizgi = _env("CIZGI", "0") == "1"
		gs.career_event = -1
		if OS.get_environment("SAAT") != "":
			gs.saat = int(OS.get_environment("SAAT"))
		if OS.get_environment("SUR") != "":
			gs.car_id = OS.get_environment("SUR")
		var race: Node = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
		race.set("skip_intro", true)
		root.add_child(race)
		current_scene = race
		await process_frame
		if OS.get_environment("MSAA") == "0":
			root.msaa_3d = Viewport.MSAA_DISABLED
			root.scaling_3d_scale = 1.0
		var player = race.get("player")
		if OS.get_environment("KAMERA") != "":
			race.get("camera").mode = int(OS.get_environment("KAMERA"))
		player.autopilot = true
		if "sanal_oyuncu" in player:
			player.sanal_oyuncu = _env("SANAL", "0") == "1"  # 8.7: oyuncu fiziğiyle (arkadan kayış) sürer
		var film := int(_env("FILM", "0")) # >0: bu kadar kare art arda kaydet (30 kare/sn)
		var t := 0
		var kaydir := _env("KAYDIR", "0") == "1"  # sürücü virajlarda DRİFT tuşuna basar
		var bas := func() -> void:
			if kaydir and player.kay_mod == 0 and absf(player.in_steer) > 0.22 and player.speed > 18.0:
				player.kay_yon = signf(player.in_steer)
				player.kay_mod = 2
		for sn in _env("ANLAR", "13").split(","):
			RenderingServer.render_loop_enabled = false
			var hedef := int(float(sn) * 60.0)
			while t < hedef:
				bas.call()
				await process_frame
				t += 1
			RenderingServer.render_loop_enabled = true
			await _shot("yaris_" + sn, 6)
			t += 6
			if sn == _env("DIREK", ""):  # ekran direksiyonu seçenekleri aynı anda
				for k in gs.DIREKSIYONLAR.size():
					gs.direksiyon = k
					await _shot("direksiyon_%d" % k, 2)
					t += 2
				gs.direksiyon = 0
			if sn in _env("TEMIZ", "").split(","):
				var gizli := race.find_children("*", "CanvasLayer", true, false).filter(func(k): return k.visible and not k is PostFX)
				for k in gizli:
					k.visible = false
				await _shot("temiz_" + sn, 2)
				t += 2
				for k in gizli:
					k.visible = true
			var c = race.get("camera")
			print("DURUM t=%s hiz=%.0f idx=%d fov=%.1f y=%.1f cizim=%d ucgen=%d nesne=%d doku=%.0fMB" % [sn, player.speed * 3.6, player.track_idx, c.fov, player.global_position.y,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6])
			# görünüm başına yük: ana görüntü ve dikiz aynası ayrı
			for gv in [root] + race.find_children("*", "SubViewport", true, false):
				var r: RID = gv.get_viewport_rid()
				RenderingServer.viewport_set_measure_render_time(r, true)
				var yaz := ""
				for tur in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, 2]:
					yaz += " %d/%d" % [RenderingServer.viewport_get_render_info(r, tur, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(r, tur, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]
				print("GORUNUM ", gv.name, " cizim/ucgen gorunen, golge, 2B:", yaz)
			var t0 := Time.get_ticks_usec()
			for i in 10:
				await process_frame
			t += 10
			print("SURE ", (Time.get_ticks_usec() - t0) / 10000.0, " ms/kare")
			if OS.get_environment("KIRILIM") == sn:
				t += await _kirilim(race)
		if film > 0 and kaydir:  # film arka açılmaya başlayınca başlar (en çok 15 sn bekler)
			RenderingServer.render_loop_enabled = false
			for i in 900:
				bas.call()
				await process_frame
				if absf(rad_to_deg(player.kay_aci)) > 5.0:
					print("FILM BASLADI +%.1f sn" % (i / 60.0))
					break
			RenderingServer.render_loop_enabled = true
		for i in film:
			RenderingServer.render_loop_enabled = false
			bas.call()
			await process_frame
			RenderingServer.render_loop_enabled = true
			bas.call()
			await process_frame
			if kaydir and i % 15 == 0:
				print("FILM %d hiz=%.0f aci=%.0f dir=%.2f mod=%d" % [i, player.speed * 3.6, rad_to_deg(player.kay_aci), player.in_steer, player.kay_mod])
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out + "/f_%05d.jpg" % i, 0.9)
	quit()

## Hangi parça kaç çizim çağrısı ve üçgen: parçayı gizleyip farkı ölçer
func _kirilim(race: Node) -> int:
	var g := {}
	for n in race.find_children("*", "VisualInstance3D", true, false):
		var ad := ""
		var p: Node = n
		while p != null and p != race:
			if p.name == "Dunya":
				ad = "dunya_" + str(n.name).get_slice("_", 0)
				break
			ad = str(p.name)
			p = p.get_parent()
		if not g.has(ad):
			g[ad] = []
		if n.visible:
			g[ad].append(n)
	g["2B"] = race.find_children("*", "CanvasLayer", true, false).filter(func(c): return c.visible)
	var say := func() -> Vector2i:
		return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	paused = true
	await process_frame
	await process_frame
	var tam: Vector2i = say.call()
	var sure := func() -> float:
		var t0 := Time.get_ticks_usec()
		for i in 3:
			await process_frame
		return (Time.get_ticks_usec() - t0) / 3000.0
	await sure.call()
	var ms: float = await sure.call()
	print("KIRILIM toplam ", tam, " ", roundi(ms), " ms")
	var gunes := race.get_node_or_null("Gunes") as DirectionalLight3D
	if gunes:
		gunes.shadow_enabled = false
		print("KIRILIM golge ", roundi(ms - await sure.call()), " ms")
		gunes.shadow_enabled = true
	var fx = race.get("post_fx")
	if fx:
		fx.visible = false
		print("KIRILIM ekran_efekti ", roundi(ms - await sure.call()), " ms")
		fx.visible = true
	var e: Environment = race.get("env").environment
	e.glow_enabled = false
	print("KIRILIM parlama ", roundi(ms - await sure.call()), " ms")
	e.glow_enabled = true
	if root.find_child("Dunya", true, false):
		var tar := RenderingServer.VIEWPORT_DEBUG_DRAW_UNSHADED
		root.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
		print("KIRILIM isik_hesabi ", roundi(ms - await sure.call()), " ms ", tar)
		root.debug_draw = Viewport.DEBUG_DRAW_DISABLED
	for ad: String in g:
		if g[ad].is_empty():
			continue
		for n in g[ad]:
			n.visible = false
		await process_frame
		var y: float = await sure.call()
		print("KIRILIM ", ad, " ", g[ad].size(), " -> ", tam - say.call(), " ", roundi(ms - y), " ms")
		for n in g[ad]:
			n.visible = true
	paused = false
	return 0
