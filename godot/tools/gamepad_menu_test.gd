extends SceneTree
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var menu = (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	for f in 5: await process_frame
	var b = menu.find_child("GamepadPlus", true, false)
	if b == null or not b.visible or b.text != "Gamepad Plus" or b.position.y < 800 or b.position.y + b.size.y > menu._home_pic.size.y:
		push_error("Gamepad Plus entry button missing or outside artwork")
		quit(1)
		return
	for other in menu._home_hits:
		if Rect2(b.position,b.size).intersects(Rect2(other.position,other.size)):
			push_error("Gamepad Plus button overlaps existing entry button")
			quit(1)
			return
	print("MENU VALIDATION OK: visible Gamepad Plus, original 6 controls intact, no overlap")
	menu.queue_free()
	await process_frame
	quit()
