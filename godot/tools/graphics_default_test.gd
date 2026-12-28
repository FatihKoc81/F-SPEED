extends SceneTree
var errors: Array[String] = []
func _initialize() -> void:
	_run.call_deferred()

func ok(cond: bool, title: String) -> void:
	if cond: print("PASS: ", title)
	else:
		errors.append(title)
		printerr("FAIL: ", title)

func _run() -> void:
	var gs = root.get_node("GameState")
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
	var cfg := ConfigFile.new()
	if mode == "fresh":
		ok(gs.quality == 0 and btn.text.contains("DÜŞÜK"), "actual fresh graphics setting shows Low")
		ok(root.content_scale_size == Vector2i(1024, 576) and root.msaa_3d == Viewport.MSAA_DISABLED and root.positional_shadow_atlas_size == 0, "actual Low profile")
		btn.pressed.emit()
		ok(gs.quality == 1 and btn.text.contains("ORTA"), "actual button increases to Medium")
		ok(root.content_scale_size == Vector2i(1280,720),"existing Medium effective profile")
		ok(cfg.load(gs.SAVE_PATH)==OK and int(cfg.get_value("settings","quality",-1))==1,"Medium persisted")
		cfg.set_value("settings","tv_tuned",false)
		cfg.save(gs.SAVE_PATH)
	elif mode == "restart_medium":
		ok(gs.quality == 1 and btn.text.contains("ORTA"), "explicit Medium survives restart and old TV marker")
		ok(root.content_scale_size == Vector2i(1280,720),"restored Medium effective profile")
		ok(cfg.load(gs.SAVE_PATH)==OK,"actual ConfigFile available")
		cfg.set_value("settings","quality",2)
		cfg.set_value("settings","tv_tuned",false)
		cfg.save(gs.SAVE_PATH)
	elif mode == "restart_high":
		ok(gs.quality == 2 and btn.text.contains("YÜKSEK"), "stored High preference preserved exactly")
		ok(root.content_scale_size == Vector2i(1280,720),"GLES still uses existing safe runtime cap without changing preference")
		ok(cfg.load(gs.SAVE_PATH)==OK and int(cfg.get_value("settings","quality",-1))==2,"stored High not overwritten on GLES boot")
		gs.low_gpu=false
		gs.apply_quality(root)
		ok(is_equal_approx(root.scaling_3d_scale,1.0) and root.msaa_3d==Viewport.MSAA_4X,"stored High applies existing Vulkan profile")
		cfg.erase_section_key("settings","quality")
		cfg.save(gs.SAVE_PATH)
	elif mode == "legacy":
		ok(gs.quality==0 and btn.text.contains("DÜŞÜK"),"old partial save without graphics key defaults Low")
		gs.low_gpu=false
		gs.apply_quality(root)
		ok(is_equal_approx(root.scaling_3d_scale,0.75) and root.msaa_3d==Viewport.MSAA_DISABLED,"Vulkan default Low existing profile")
		gs.quality=0
		gs.save_data()
	elif mode == "restart_low":
		ok(gs.quality==0 and btn.text.contains("DÜŞÜK"),"explicit user Low persists")
	else:
		ok(false,"unknown fixture case")
	if errors.is_empty():
		print("FSPEED GRAPHICS VALIDATION OK: ",mode)
		quit()
	else:
		quit(1)
