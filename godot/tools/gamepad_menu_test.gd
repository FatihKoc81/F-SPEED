extends SceneTree
func _initialize() -> void:
	_run.call_deferred()

func _pad(code: int, device := 7) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = device
	ev.button_index = code
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await process_frame
	var up := InputEventJoypadButton.new()
	up.device = device
	up.button_index = code
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await process_frame

func _run() -> void:
	var menu = (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	for f in 5: await process_frame
	var b = menu.find_child("GamepadPlus", true, false)
	if b == null or b.text != "Gamepad Plus" or b.is_visible_in_tree() or menu._home_hits.size() != 6 or not menu._home.visible:
		push_error("Gamepad Plus must be settings-only; existing home not intact")
		quit(1)
		return
	menu._home_hits[2].grab_focus()
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	if not menu._home_hits[4].has_focus():
		push_error("D-pad controller 7 did not reach actual Home Ayarlar")
		quit(1)
		return
	await _pad(JOY_BUTTON_A)
	for f in 5: await process_frame
	if not menu._settings.visible or not b.is_visible_in_tree() or not menu._settings.is_ancestor_of(b) or menu._home.visible:
		push_error("Actual home Ayarlar action did not expose settings-only Gamepad Plus")
		quit(1)
		return
	var br = b.get_global_rect()
	if br.end.y > menu._settings.get_global_rect().end.y or br.end.x > menu._settings.get_global_rect().end.x:
		push_error("Gamepad Plus exceeds settings layout")
		quit(1)
		return
	for other in b.get_parent().get_children():
		if other != b and br.intersects(other.get_global_rect()):
			push_error("Gamepad Plus overlaps another setting")
			quit(1)
			return
	b.grab_focus()
	if not b.has_focus():
		push_error("Gamepad Plus cannot be focused")
		quit(1)
		return
	await _pad(JOY_BUTTON_A)
	for f in 8: await process_frame
	if current_scene == null or current_scene.scene_file_path != "res://scenes/LocalRace.tscn":
		push_error("Ayarlar Gamepad Plus did not open actual local two-player race")
		quit(1)
		return
	print("MENU VALIDATION OK: original six home controls, settings-only Gamepad Plus, no overlap, focus and actual local race navigation")
	quit()
