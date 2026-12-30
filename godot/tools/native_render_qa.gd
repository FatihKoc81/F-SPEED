extends Node
func _ready() -> void:
	_run.call_deferred()

func check(cond: bool, msg: String) -> bool:
	if not cond:
		printerr("FSPEED RENDER NATIVE FAIL: ", msg)
	return cond

func _run() -> void:
	for i in range(12): await get_tree().process_frame
	var root := get_tree().root
	var menu = get_tree().current_scene
	if not check(menu != null and menu._home_hits.size() >= 5, "main menu"): return
	var cfg := ConfigFile.new()
	var seen := FileAccess.file_exists("user://render_qa_phase")
	var expected := 1 if seen else 0
	var initial_size := root.content_scale_size
	var initial_factor := root.content_scale_factor
	var initial_visible := root.get_visible_rect().size
	if not check(GameState.quality == expected, "stored graphics"): return
	if not check(is_equal_approx(root.scaling_3d_scale, 0.80 if seen else 0.60), "native 3D resolution"): return
	if not check(root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "native UI mode"): return
	menu._home_hits[4].pressed.emit()
	for i in range(5): await get_tree().process_frame
	var btn: Button = menu._quality_btn
	if not check(btn.is_visible_in_tree(), "native graphics control visible"): return
	var initial_btn := btn.get_global_rect()
	btn.pressed.emit()
	for i in range(8): await get_tree().process_frame
	if not check(GameState.quality == expected + 1 and is_equal_approx(root.scaling_3d_scale, 1.0 if seen else 0.80), "adjustable real 3D scale"): return
	if not check(root.content_scale_size == initial_size and is_equal_approx(root.content_scale_factor, initial_factor) and root.get_visible_rect().size == initial_visible and btn.get_global_rect() == initial_btn, "UI layout unchanged"): return
	if not check(cfg.load(GameState.SAVE_PATH) == OK and int(cfg.get_value("settings", "quality", -1)) == expected + 1, "persisted choice"): return
	if not seen:
		var marker := FileAccess.open("user://render_qa_phase", FileAccess.WRITE)
		marker.store_string("medium")
	print("FSPEED RENDER NATIVE PASS ", "restart" if seen else "fresh", " renderer=", RenderingServer.get_current_rendering_method(), " 3Dscale=", root.scaling_3d_scale, " viewport=", root.get_visible_rect().size, " UI=", root.content_scale_size)
