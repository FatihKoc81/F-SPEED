extends SceneTree
## Geliştirme aracı: L1 fren / L2 el freni basılı tutulunca araç durup geri gidiyor mu? (MANUAL=1 manuel vites)
## godot --headless --fixed-fps 60 --path . --script res://tools/reverse_test.gd
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var gs = root.get_node("GameState")
	gs.mode = "race"
	gs.rivals = 0
	gs.track_id = 0
	gs.gearbox = 1 if OS.get_environment("MANUAL") == "1" else 0
	var race = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
	race.skip_intro = true
	root.add_child(race)
	await process_frame
	race.state = "racing"
	for c in race.cars:
		c.frozen = false
	var p = race.player
	var ev := InputEventJoypadMotion.new()
	ev.device = 3
	ev.axis = JOY_AXIS_TRIGGER_RIGHT
	ev.axis_value = 1.0
	Input.parse_input_event(ev)
	for f in 60 * 4:
		await physics_frame
	ev.axis_value = 0.0
	Input.parse_input_event(ev)
	# KEY=l1 → L1 tuşu (fren), yoksa L2 tetiği (el freni)
	if OS.get_environment("KEY") == "l1":
		var l1 := InputEventJoypadButton.new()
		l1.device = 3
		l1.button_index = JOY_BUTTON_LEFT_SHOULDER
		l1.pressed = true
		Input.parse_input_event(l1)
	else:
		var l2 := InputEventJoypadMotion.new()
		l2.device = 3
		l2.axis = JOY_AXIS_TRIGGER_LEFT
		l2.axis_value = 1.0
		Input.parse_input_event(l2)
	var minv := 99.0
	for f in 60 * int(OS.get_environment("SECS") if OS.get_environment("SECS") != "" else "8"):
		await physics_frame
		minv = minf(minv, p.forward_speed)
		if f % 30 == 0:
			print("t=%.1f fwd %.2f brake_in %.2f hb %s ef %.0f br %.1f gear %s" % [f / 60.0, p.forward_speed, p.in_brake, p.in_handbrake, p.engine_force, p.brake, p.gear_name()])
	print("REVERSE min forward %.2f m/s" % minv)
	quit()
