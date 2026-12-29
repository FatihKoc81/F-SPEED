extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> bool:
	if not ok:
		push_error("FAIL: " + message)
		quit(1)
	return ok

func _button(r, device: int, code: int, down: bool = true) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame

func _axis(r, device: int, code: int, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = code
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame

func _run() -> void:
	var gs = root.get_node("GameState")
	gs.quality = 0
	gs.track_id = 0
	gs.weather = 0
	gs.laps = 1
	gs.career_event = -1
	gs.mode = "race"
	var r = (load("res://scenes/LocalRace.tscn") as PackedScene).instantiate()
	root.add_child(r)
	await process_frame
	if not _check(r.cars.size() == 2 and r.views.size() == 2 and r.local_cameras[0].target != r.local_cameras[1].target and r.views[0].world_3d == r.views[1].world_3d, "independent cars/cameras, shared world"): return
	await _axis(r, 11, JOY_AXIS_TRIGGER_LEFT, -1.0)
	await _axis(r, 3, JOY_AXIS_LEFT_X, 0.12)
	if not _check(r.pads == [-1,-1], "idle trigger and noise cannot claim a player slot"): return
	await _axis(r, 3, JOY_AXIS_LEFT_X, 0.86)
	if not _check(r.pads == [3,-1], "deliberate analog movement joins player one"): return
	await _button(r, 3, JOY_BUTTON_RIGHT_STICK)
	if not _check(r.pads == [3,-1], "same controller cannot occupy two slots"): return
	await _button(r, 7, JOY_BUTTON_RIGHT_STICK)
	if not _check(r.pads == [3,7], "non-A generic button joins distinct player two"): return
	if not _check(r.os_pad_count == Input.get_connected_joypads().size() and r.seen_joy_ids.has(3) and r.seen_joy_ids.has(7), "diagnostic OS count is real; observed event IDs separate"): return
	await _button(r, 7, JOY_BUTTON_START)
	await _button(r, 7, JOY_BUTTON_START, false)
	await _button(r, 7, JOY_BUTTON_START)
	if not _check(paused and r.state == "paused" and not r.was_racing, "pause during countdown"): return
	r._controller_changed(7, false)
	await _button(r, 7, JOY_BUTTON_RIGHT_STICK)
	await _button(r, 7, JOY_BUTTON_START, false)
	await _button(r, 7, JOY_BUTTON_START)
	if not _check(not paused and r.state == "countdown", "disconnect during paused countdown resumes countdown"): return
	for f in 200: await process_frame
	if not _check(r.state == "racing", "countdown"): return
	# Actual local-race car fields, independent device identity and all requested
	# driving controls including digital and analog trigger release.
	await _button(r, 7, JOY_BUTTON_RIGHT_STICK, false)
	await _axis(r, 3, JOY_AXIS_LEFT_X, 0.0)
	for key in [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER, 16, 15]:
		await _button(r, 3, key)
		r._read_local(0)
		r._read_local(1)
		var c = r.cars[0]
		var other = r.cars[1]
		if not _check(c.in_throttle == float(key == JOY_BUTTON_RIGHT_SHOULDER) and c.in_brake == float(key == JOY_BUTTON_LEFT_SHOULDER) and c.in_nitro == (key == 16) and c.in_handbrake == (key == 15), "separate R1 gas/L1 brake/R2 nitro/L2 handbrake actual local car fields: %d" % key): return
		if not _check(other.in_throttle == 0.0 and other.in_brake == 0.0 and not other.in_nitro and not other.in_handbrake, "other controller stays neutral"): return
		await _button(r, 3, key, false)
		r._read_local(0)
		if not _check(c.in_throttle == 0.0 and c.in_brake == 0.0 and not c.in_nitro and not c.in_handbrake, "all four driving button releases neutralize actual car: %d" % key): return
	for axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		await _axis(r, 3, axis, 1.0)
		r._read_local(0)
		var c = r.cars[0]
		if not _check(c.in_handbrake == (axis == JOY_AXIS_TRIGGER_LEFT) and c.in_nitro == (axis == JOY_AXIS_TRIGGER_RIGHT) and c.in_throttle == 0.0 and c.in_brake == 0.0, "independent analog L2/R2 real local car fields"): return
		await _axis(r, 3, axis, 0.0)
		r._read_local(0)
		if not _check(not c.in_nitro and not c.in_handbrake, "analog trigger release neutralizes actual car"): return
	await _button(r, 7, JOY_BUTTON_RIGHT_STICK, false)
	await _button(r, 7, JOY_BUTTON_RIGHT_STICK)
	await physics_frame
	await physics_frame
	if not _check(r.cars[1].in_throttle == 1.0 and r.cars[0].in_throttle == 0.0, "generic join button also provides per-controller gas fallback"): return
	await _button(r, 7, JOY_BUTTON_RIGHT_STICK, false)
	await _axis(r, 3, JOY_AXIS_LEFT_X, 0.08)
	await _button(r, 3, JOY_BUTTON_RIGHT_SHOULDER)
	await physics_frame
	await physics_frame
	if not _check(r.cars[0].in_throttle == 1.0 and r.cars[1].in_throttle == 0.0 and r.cars[0].in_steer == 0.0, "isolated throttle and deadzone"): return
	var before: Vector3 = r.cars[0].global_position
	var before2: Vector3 = r.cars[1].global_position
	for f in 120: await physics_frame
	if not _check(r.cars[0].global_position.distance_to(before) > 2.0 and r.cars[0].global_position.distance_to(before) > r.cars[1].global_position.distance_to(before2) + 1.0, "real first-player acceleration"): return
	await _button(r, 3, JOY_BUTTON_RIGHT_SHOULDER, false)
	await _button(r, 7, JOY_BUTTON_RIGHT_SHOULDER)
	await _axis(r, 7, JOY_AXIS_LEFT_X, -0.7)
	await physics_frame
	await physics_frame
	if not _check(r.cars[1].in_steer < -0.5 and r.cars[0].in_steer == 0.0 and r.cars[1].in_throttle == 1.0 and r.cars[0].in_throttle == 0.0, "isolated second-player analog + throttle"): return
	before2 = r.cars[1].global_position
	for f in 100: await physics_frame
	if not _check(r.cars[1].global_position.distance_to(before2) > 2.0, "real second-player movement"): return
	await _button(r, 7, JOY_BUTTON_BACK)
	if not _check(r.local_cameras[0].mode != r.local_cameras[1].mode, "independent camera mode"): return
	r._controller_changed(7, false)
	if not _check(paused and r.state == "joining" and r.pads == [3,-1] and r.cars[1].in_throttle == 0.0, "disconnect pauses both and neutralizes"): return
	await _axis(r, 9, JOY_AXIS_TRIGGER_LEFT, -1.0)
	if not _check(r.pads == [3,-1], "idle trigger does not reconnect"): return
	await _axis(r, 9, 6, 0.85)
	if not _check(r.pads == [3,-1], "unknown axis must first show neutral"): return
	await _axis(r, 9, 6, 0.0)
	await _axis(r, 9, 6, 0.85)
	if not _check(r.pads == [3,9] and r.fallback_steer_axis[1] == 6, "generic axis neutral-to-large reassigns player two"): return
	await _button(r, 9, JOY_BUTTON_START)
	if not _check(not paused and r.state == "racing" and r.pads == [3,9], "reconnect assigns missing player and resumes"): return
	await _button(r, 7, JOY_BUTTON_RIGHT_SHOULDER)
	await physics_frame
	await physics_frame
	if not _check(r.cars[1].in_throttle == 0.0, "old device ignored"): return
	await _axis(r, 9, 6, -0.8)
	await _axis(r, 9, JOY_AXIS_LEFT_Y, -0.9)
	await physics_frame
	await physics_frame
	if not _check(r.cars[1].in_steer < -0.5 and r.cars[1].in_throttle > 0.7 and r.cars[0].in_throttle == 0.0, "generic steering axis and left-stick vertical throttle fallback"): return
	await _axis(r, 9, 6, 0.0)
	await _axis(r, 9, JOY_AXIS_LEFT_Y, 0.0)
	await _button(r, 9, JOY_BUTTON_START)
	if not _check(paused and r.state == "paused", "manual pause"): return
	await _button(r, 3, JOY_BUTTON_START)
	if not _check(not paused and r.state == "racing", "manual resume"): return
	# Test actual track lap crossing and independent finish signal paths using ordinary car progress.
	for i in 2:
		var c = r.cars[i]
		c.lap = 1
		c.halfway = true
		c.track_idx = r.track.widx(-2)
		c.global_transform = r.track.transform_at(2, -3.6 if i == 0 else 3.6, 0.6)
		c._update_progress(0.016)
		if not _check(c.is_finished, "registered actual progress crossing for player %d" % i): return
		if i == 0 and not _check(not r.cars[1].is_finished and r.winner == 0 and r.state == "racing", "first finish does not finish second"): return
	if not _check(r.winner == 0 and r.state == "finished", "both finish and winner recorded"): return
	print("GAMEPAD PLUS VALIDATION OK: deliberate stick/non-A/unknown-axis joins, real OS diagnostics, distinct device IDs, generic controls, 2 cars/cameras, deadzone, real movement, disconnect/rejoin, pause, independent lap and finish")
	r.queue_free()
	await process_frame
	await process_frame
	quit()
