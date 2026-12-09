extends SceneTree
## Geliştirme aracı: menü ve yarıştan ekran görüntüsü alır (CI'da çalışmaz).
## xvfb-run godot --rendering-method gl_compatibility --path godot --script res://scripts/screenshot.gd

func _initialize() -> void:
	call_deferred("_run")

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_size())

func _run() -> void:
	var out := OS.get_environment("SHOT_DIR")
	var gs := root.get_node("GameState")
	if OS.get_environment("SHOT_SKIP_MENU") == "1":
		await _race(out, gs)
		return
	var menu := (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	for i in 30:
		await process_frame
	await _shot(out + "/title.png")
	for c in menu.get_children():
		if c is TitleScreen:
			c.dismiss()
	for i in 30:
		await process_frame
	await _shot(out + "/menu.png")
	if OS.get_environment("SHOT_MENU_ONLY") == "1":
		menu._open_settings()
		for i in 10:
			await process_frame
		await _shot(out + "/settings.png")
		menu._close_settings()
		menu._open_garage()
		for i in 20:
			await process_frame
		await _shot(out + "/garage.png")
		menu._close_garage()
		menu._open_ach()
		for i in 10:
			await process_frame
		await _shot(out + "/achievements.png")
		menu._close_ach()
		menu._open_career()
		menu._c_tier = 4
		menu._career_refresh()
		for i in 5:
			await process_frame
		await _shot(out + "/career5.png")
		quit(0)
		return
	menu._open_career()
	for i in 5:
		await process_frame
	await _shot(out + "/career.png")
	menu.queue_free()
	await process_frame
	await _race(out, gs)

## SHOT_RAIN=1, SHOT_TOD=1 (gün batımı), SHOT_TRACK=n, SHOT_CAM=n, SHOT_CINE=1 (tanıtımı çek), SHOT_MODE=free|chase
func _race(out: String, gs: Node) -> void:
	if OS.get_environment("SHOT_RAIN") == "1":
		gs.weather = 1
	if OS.get_environment("SHOT_FOG") == "1":
		gs.weather = 2
	if OS.get_environment("SHOT_TOD") != "":
		gs.tod = int(OS.get_environment("SHOT_TOD"))
	if OS.get_environment("SHOT_TRACK") != "":
		gs.track_id = int(OS.get_environment("SHOT_TRACK"))
	if OS.get_environment("SHOT_CAM") != "":
		gs.camera_mode = int(OS.get_environment("SHOT_CAM"))
	if OS.get_environment("SHOT_Q") != "":
		gs.quality = int(OS.get_environment("SHOT_Q"))
	if OS.get_environment("SHOT_LIVERY") != "":
		gs.car_cfg()["livery"] = int(OS.get_environment("SHOT_LIVERY"))
		gs.car_cfg()["lcolor"] = int(OS.get_environment("SHOT_LCOLOR")) if OS.get_environment("SHOT_LCOLOR") != "" else 0
	if OS.get_environment("SHOT_MODE") != "":
		gs.mode = OS.get_environment("SHOT_MODE")
	var race := (load("res://scenes/Race.tscn") as PackedScene).instantiate()
	var cine := OS.get_environment("SHOT_CINE") == "1"
	race.skip_intro = not cine
	root.add_child(race)
	if cine:
		var cmarks := {20: "cine0", 50: "cine0b", 100: "cine1", 160: "cine2a", 215: "cine2b"}
		for f in 240:
			await process_frame
			if cmarks.has(f):
				await _shot(out + "/" + cmarks[f] + ".png")
	current_scene = race
	for i in 60:
		await process_frame
	await _shot(out + "/grid.png")
	race.player.autopilot = true
	var t := 0
	var marks := {300: "race1", 700: "race2", 1100: "race3", 1500: "race4"}
	var last := int(OS.get_environment("SHOT_FRAMES")) if OS.get_environment("SHOT_FRAMES") != "" else 1501
	while t < last:
		await process_frame
		t += 1
		if marks.has(t):
			if t == 1100:
				race.player.in_nitro = true
			await _shot(out + "/" + marks[t] + ".png")
	quit(0)
