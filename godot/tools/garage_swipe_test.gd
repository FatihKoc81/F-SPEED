extends SceneTree
## Gerçek MainMenu ve Input.parse_input_event; UI sürüklemesi doğrudan method çağrısıyla taklit edilmez.
func _initialize() -> void:
	_run.call_deferred()

func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame

func _pad(code: int) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 7
	e.button_index = code
	e.pressed = true
	await _send(e)
	var up := InputEventJoypadButton.new()
	up.device = 7
	up.button_index = code
	up.pressed = false
	await _send(up)

func _finger(p: Vector2, down: bool, canceled := false) -> void:
	var ev := InputEventScreenTouch.new()
	ev.device = 0
	ev.index = 0
	ev.position = p
	ev.pressed = down
	ev.canceled = canceled
	await _send(ev)

func _drag(a: Vector2, b: Vector2) -> void:
	await _finger(a, true)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.device = 0
	d.position = b
	d.relative = b - a
	await _send(d)
	await _finger(b, false)

func _mouse_drag(a: Vector2, b: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.device = 0
	down.position = a
	down.global_position = a
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	await _send(down)
	var move := InputEventMouseMotion.new()
	move.device = 0
	move.position = b
	move.global_position = b
	move.relative = b - a
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	await _send(move)
	var up := InputEventMouseButton.new()
	up.device = 0
	up.position = b
	up.global_position = b
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	await _send(up)

func _fail(message: String) -> void:
	push_error("GARAGE SWIPE FAIL: " + message)
	quit(1)

func _run() -> void:
	root.size = Vector2i(1920, 1080)
	var menu = (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	for f in 12: await process_frame
	menu._home_hits[0].grab_focus()
	await _pad(JOY_BUTTON_A)
	for f in 12: await process_frame
	if not menu._garage.is_visible_in_tree():
		_fail("actual Home garage control did not open garaj")
		return
	var scroll: ScrollContainer = menu._g_scroll
	var gs = root.get_node("GameState")
	# Native controls must actually exceed the visible viewport.
	if scroll.get_h_scroll_bar().max_value - scroll.get_h_scroll_bar().page < 500.0:
		_fail("vehicle strip cannot overflow")
		return
	scroll.scroll_horizontal = 0
	await process_frame
	var rect := scroll.get_global_rect()
	var start := rect.position + Vector2(rect.size.x * 0.7, rect.size.y * 0.5)
	var distance := minf(600.0, rect.size.x * 0.4)
	var finish := start - Vector2(distance, 0)
	var before: int = menu._view_idx
	var owned_id: String = gs.car_id
	var money: int = gs.money
	await _drag(start, finish)
	for f in 5: await process_frame
	var moved: int = scroll.scroll_horizontal
	if moved < int(distance * 0.8) or menu._view_idx != before or gs.car_id != owned_id or gs.money != money:
		_fail("left finger swipe must move strip without selecting or buying an automobile")
		return
	await _drag(finish, start)
	for f in 5: await process_frame
	if scroll.scroll_horizontal > 10 or menu._view_idx != before or gs.car_id != owned_id:
		_fail("right finger swipe must restore the strip without selecting")
		return
	# Mouse emulation (desktop/input harness) as a second route.
	await _mouse_drag(start, finish)
	for f in 5: await process_frame
	if scroll.scroll_horizontal < int(distance * 0.8) or menu._view_idx != before or gs.car_id != owned_id:
		_fail("real/equivalent mouse drag did not scroll, or changed selection")
		return
	await _mouse_drag(finish, start)
	for f in 5: await process_frame
	if scroll.scroll_horizontal > 10:
		_fail("right mouse swipe did not clamp to the strip start")
		return
	var preview := -1
	for i in menu._g_cards.size():
		var card: Control = menu._g_cards[i][0]
		if i != before and i != CarCatalog.index_of(owned_id) and rect.has_point(card.get_global_rect().get_center()):
			preview = i
			break
	if preview < 0:
		_fail("no second card available for actual tap")
		return
	var card: Control = menu._g_cards[preview][0]
	var p := card.get_global_rect().get_center()
	await _finger(p, true)
	await _finger(p, false, true)
	if menu._view_idx != before:
		_fail("canceled touch activated card")
		return
	await _finger(p, true)
	await _finger(p, false)
	for f in 5: await process_frame
	if menu._view_idx != preview or gs.car_id != owned_id or gs.money != money:
		_fail("single tap must preview exactly once, not select or buy")
		return
	# The pad route remains separate and brings the chosen car into view.
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	for f in 5: await process_frame
	if menu._view_idx != (preview + 1) % menu._g_cards.size():
		_fail("R1 did not advance car preview after touch")
		return
	print("GARAGE SWIPE VALIDATION OK: actual Home entry, two-direction touch and mouse scroll, cancel, tap-only preview, no selection/purchase on drag, R1 retained")
	quit()
