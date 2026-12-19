extends SceneTree
## 8.0 sürüş testi (sahip 2026-12-18: "fren yok gibi", "az direksiyonda spin atıyor").
## FREN: 150 km/s'ten tam frenle durma süresi ve mesafesi. VİRAJ: 130 km/s'te gaz + %S direksiyonla 2,5 sn,
## en büyük kayma açısı (derece). CAR=<id> STEER=0.3 godot --headless --fixed-fps 60 --path . --script res://tools/handling_test.gd
func _initialize() -> void:
	_run.call_deferred()

func _race(gs, id: String):
	gs.garage[id] = {"owned": true, "paint": 0, "rim": 0, "wing": 0, "neon": 0, "motor": 0, "nitro": 0, "lastik": 0}
	gs.car_id = id
	gs.mode = "race"
	gs.rivals = 0
	gs.laps = 3
	gs.track_id = Track.LAYOUTS.size() - 1 if OS.get_environment("TRACK") == "" else int(OS.get_environment("TRACK"))
	if OS.get_environment("WET") == "1":
		gs.weather = gs.WEATHER_RAIN
	if OS.get_environment("ASSIST") != "":
		gs.assist = int(OS.get_environment("ASSIST"))
	var race = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
	race.skip_intro = true
	root.add_child(race)
	await process_frame
	race.state = "racing"
	for c in race.cars:
		c.frozen = false
	return race

func _run() -> void:
	var gs = root.get_node("GameState")
	var id := OS.get_environment("CAR") if OS.get_environment("CAR") != "" else "meridian"
	var steer := float(OS.get_environment("STEER")) if OS.get_environment("STEER") != "" else 0.3
	var spd := float(OS.get_environment("SPD")) if OS.get_environment("SPD") != "" else 130.0
	var thr := float(OS.get_environment("THR")) if OS.get_environment("THR") != "" else 1.0
	var brk := float(OS.get_environment("BRK")) if OS.get_environment("BRK") != "" else 0.0
	# FREN
	var race = await _race(gs, id)
	var p = race.player
	p.autopilot = true
	p.ai_skill = 1.3
	for f in 60 * 40:
		await physics_frame
		if p.kmh() >= 150.0:
			break
	p.autopilot = false
	Input.action_press("brake", 1.0)
	var start: Vector3 = p.global_position
	var v0: float = p.kmh()
	var t := 0.0
	var t100 := -1.0
	var d100 := Vector3.ZERO
	for f in 60 * 15:
		await physics_frame
		t += 1.0 / 60.0
		if t100 < 0.0 and p.kmh() <= 100.0:
			t100 = t
			d100 = p.global_position
		if p.kmh() < 2.0:
			break
	Input.action_release("brake")
	print("BRAKE %-10s from %.0f: 150-0 %.1f s %.0f m | 150-100 %.1f s | 100-0 %.0f m" % [id, v0, t, p.global_position.distance_to(start), t100, p.global_position.distance_to(d100)])
	race.queue_free()
	await process_frame
	# VİRAJ
	race = await _race(gs, id)
	p = race.player
	p.autopilot = true
	p.ai_skill = 1.3
	for f in 60 * 40:
		await physics_frame
		if p.kmh() >= spd:
			break
	p.autopilot = false
	# düz zemin: duvar ve binaların çarpışması kaldırılır, yol dışına çıkınca geri koyma kapatılır
	if OS.get_environment("FLAT") != "0":
		for sb in race.find_children("*", "StaticBody3D", true, false):
			if sb.name != "Ground":
				sb.queue_free()
	p.is_finished = true
	await physics_frame
	if thr > 0.0:
		Input.action_press("throttle", thr)
	if brk > 0.0:
		Input.action_press("brake", brk)
	Input.action_press("steer_right", steer)
	if OS.get_environment("NITRO") == "1":
		Input.action_press("nitro", 1.0)
	var lift := int(OS.get_environment("LIFT")) if OS.get_environment("LIFT") != "" else -1
	var flip := int(OS.get_environment("FLIP")) if OS.get_environment("FLIP") != "" else -1
	var max_beta := 0.0
	var max_yaw := 0.0
	var wall := false
	for f in 150:
		await physics_frame
		if f == lift:
			Input.action_release("throttle")
		if f == flip:
			Input.action_release("steer_right")
			Input.action_press("steer_left", steer)
		if p.wall_time > 0.0:
			wall = true
			if OS.get_environment("FLAT") != "0":
				break
		var b: Basis = p.global_transform.basis
		var v: Vector3 = p.linear_velocity
		var fwd := v.dot(-b.z)
		var lat := v.dot(b.x)
		if absf(fwd) > 3.0:
			max_beta = maxf(max_beta, rad_to_deg(atan2(absf(lat), absf(fwd))))
		max_yaw = maxf(max_yaw, absf(p.angular_velocity.y))
		if OS.get_environment("LOG") == "1" and f % 10 == 0:
			print("  f%d %.0f km/s lat %.1f fwd %.1f steer %.3f yaw %.2f gnd %s rearfs %.2f up %.2f y %.2f" % [f, p.kmh(), lat, fwd, p.steering, p.angular_velocity.y, p._grounded(), p.wheels[2].wheel_friction_slip, b.y.dot(Vector3.UP), p.global_position.y])
	Input.action_release("throttle")
	Input.action_release("brake")
	Input.action_release("steer_right")
	Input.action_release("steer_left")
	Input.action_release("nitro")
	print("STEER %-10s %.2f thr %.1f brk %.1f at %.0f: max slip %.1f deg, max yaw %.2f rad/s, end %.0f km/s %s%s" % [id, steer, thr, brk, spd, max_beta, max_yaw, p.kmh(), "SPIN" if max_beta > 25.0 else "ok", " (duvara değdi)" if wall else ""])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://fspeed.cfg"))
	quit()
