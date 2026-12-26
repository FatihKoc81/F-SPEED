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
	if "menu" in parts or "garaj" in parts or "liste" in parts or "ortam" in parts:
		var menu: Node = (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate()
		root.add_child(menu)
		if "menu" in parts:
			await _shot("menu", 20)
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
		if "liste" in parts:
			menu.call("_open_car_list")
			await _shot("liste", 12)
			menu.get("_clist").visible = false
		if "ortam" in parts:
			menu.call("_close_garage")
			menu.call("_start", "race")
			await _shot("ortam", 12)
		menu.queue_free()
		await process_frame
	if "yaris" in parts:
		gs.track_id = int(_env("PIST", "0"))
		gs.career_event = -1
		if OS.get_environment("SAAT") != "":
			gs.tod = int(OS.get_environment("SAAT"))
		if OS.get_environment("SUR") != "":
			gs.car_id = OS.get_environment("SUR")
		var race: Node = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
		race.set("skip_intro", true)
		root.add_child(race)
		current_scene = race
		await process_frame
		var player = race.get("player")
		player.autopilot = true
		RenderingServer.render_loop_enabled = false
		for i in 60 * 13:
			await process_frame
		RenderingServer.render_loop_enabled = true
		await _shot("yaris_takip", 8)
	quit()
