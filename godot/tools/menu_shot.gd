extends SceneTree
## Geliştirici aracı (dışa aktarılmaz): ana menünün ekran görüntüsü.
## SHOT_DIR=... xvfb-run godot --rendering-method gl_compatibility --path godot --script res://tools/menu_shot.gd
## SHOT_W/SHOT_H pencere boyutu (varsayılan 1920x1080); SHOT_VIEW=garage garajı açar.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var w := int(OS.get_environment("SHOT_W")) if OS.get_environment("SHOT_W") != "" else 1920
	var h := int(OS.get_environment("SHOT_H")) if OS.get_environment("SHOT_H") != "" else 1080
	root.size = Vector2i(w, h)
	var gs := root.get_node("GameState")
	gs.quality = int(OS.get_environment("SHOT_Q")) if OS.get_environment("SHOT_Q") != "" else 2
	var ts = load("res://scripts/title_screen.gd")
	ts.shown = true
	var menu: Node = (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	for i in 10:
		await process_frame
	if OS.get_environment("SHOT_VIEW") == "env":
		menu.call("_start", "race")
	if OS.get_environment("SHOT_VIEW") == "career":
		menu.call("_open_career")
	if OS.get_environment("SHOT_VIEW") == "settings":
		menu.call("_open_settings")
	if OS.get_environment("SHOT_VIEW") == "list":
		menu.call("_open_garage")
		menu.call("_open_car_list")
		if OS.get_environment("SHOT_FILTER") != "":
			var cl = menu.get("_clist")
			cl.set("_filter", OS.get_environment("SHOT_FILTER"))
			cl.call("_fill")
		for i in 6:
			await process_frame
	if OS.get_environment("SHOT_VIEW") == "garage":
		menu.call("_open_garage")
		if OS.get_environment("SHOT_TAB") != "":
			menu.call("_g_set_tab", int(OS.get_environment("SHOT_TAB")))
		if OS.get_environment("SHOT_CAR") != "":
			var gc: Array = menu.get("_g_cards")
			(gc[CarCatalog.index_of(OS.get_environment("SHOT_CAR"))][0] as Control).grab_focus()
		for i in 6:
			await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SHOT_DIR") + "/menu_%s%s_%dx%d.png" % [OS.get_environment("SHOT_VIEW"), OS.get_environment("SHOT_TAB"), w, h])
	quit()
