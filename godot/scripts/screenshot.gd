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
		quit(0)
		return
	menu._open_career()
	for i in 5:
		await process_frame
	await _shot(out + "/career.png")
	menu.queue_free()
	await process_frame
	var race := (load("res://scenes/Race.tscn") as PackedScene).instantiate()
	race.skip_intro = true
	root.add_child(race)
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
