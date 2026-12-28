extends SceneTree
var errors: Array[String] = []
func _initialize() -> void:
	_run.call_deferred()

func ok(cond: bool, title: String) -> void:
	if cond:
		print("PASS: ", title)
	else:
		errors.append(title)
		printerr("FAIL: ", title)

func _run() -> void:
	var gs: Node = root.get_node("GameState")
	var mode := OS.get_environment("FSPEED_GRAPHICS_CASE")
	var menu = (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	for f in 5: await process_frame
	menu._home_hits[4].pressed.emit()
	for f in 5: await process_frame
	var btn: Button = menu._quality_btn
	ok(menu._settings.visible and btn.is_visible_in_tree(), "actual home opens graphics setting")
	ok(gs.low_gpu, "GLES safety path active")
	if mode == "fresh":
		ok(gs.quality == 0 and btn.text.contains("DÜŞÜK"), "real fresh graphics button shows Low")
		ok(root.content_scale_size == Vector2i(1024, 576) and root.msaa_3d == Viewport.MSAA_DISABLED and root.positional_shadow_atlas_size == 0, "actual GLES Low render profile")
		btn.pressed.emit()
		ok(gs.quality == 1 and btn.text.contains("ORTA"), "actual button increases to Medium")
		ok(root.content_scale_size == Vector2i(1280, 720), "actual GLES Medium render resolution")
		var cfg := ConfigFile.new()
		ok(cfg.load(gs.SAVE_PATH) == OK and int(cfg.get_value("settings", "quality", -1)) == 1, "Medium persisted")
		# A previous Vulkan save may pre-date the TV safety flag; Medium is safe and must remain.
		cfg.set_value("settings", "tv_tuned", false)
		cfg.save(gs.SAVE_PATH)
	elif mode == "restart":
		ok(gs.quality == 1 and btn.text.contains("ORTA"), "saved Medium survives real restart including old TV flag")
		ok(root.content_scale_size == Vector2i(1280, 720), "restored Medium render resolution")
		var cfg := ConfigFile.new()
		ok(cfg.load(gs.SAVE_PATH) == OK, "saved config available")
		cfg.erase_section_key("settings", "quality")
		cfg.save(gs.SAVE_PATH)
	elif mode == "legacy":
		ok(gs.quality == 0 and btn.text.contains("DÜŞÜK"), "partial config missing key defaults Low")
		# Exercise existing Vulkan profile logic without requiring a real GPU in headless CI.
		gs.low_gpu = false
		gs.apply_quality(root)
		ok(is_equal_approx(root.scaling_3d_scale, 0.75) and root.msaa_3d == Viewport.MSAA_DISABLED and root.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, "Vulkan Low selects existing 0.75x no-AA profile")
		btn.pressed.emit()
		ok(gs.quality == 1 and is_equal_approx(root.scaling_3d_scale, 0.9) and root.msaa_3d == Viewport.MSAA_2X, "actual Medium button sets 0.9x and 2x MSAA")
		btn.pressed.emit()
		ok(gs.quality == 2 and is_equal_approx(root.scaling_3d_scale, 1.0) and root.msaa_3d == Viewport.MSAA_4X, "actual High button sets 1.0x and 4x MSAA")
		gs.quality = 0
		gs.load_data()
		ok(gs.quality == 2, "selected High reloads from saved file in standard-renderer path")
	else:
		ok(false, "unknown graphics case")
	if errors.is_empty():
		print("FSPEED GRAPHICS VALIDATION OK: ", mode)
		quit()
	else:
		quit(1)
