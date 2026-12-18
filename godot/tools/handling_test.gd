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
	gs.track_id = Track.LAYOUTS.size() - 1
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
	var id := OS.get_environment("CAR") if OS.get_environment("CAR") != "" else "auren"
	var steer := float(OS.get_environment("STEER")) if OS.get_environment("STEER") != "" else 0.3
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
		if p.kmh() >= 130.0:
			break
	p.autopilot = false
	Input.action_press("throttle", 1.0)
	Input.action_press("steer_right", steer)
	var max_beta := 0.0
	var max_yaw := 0.0
	for f in 150:
		await physics_frame
		var b: Basis = p.global_transform.basis
		var v: Vector3 = p.linear_velocity
		var fwd := v.dot(-b.z)
		var lat := v.dot(b.x)
		if absf(fwd) > 3.0:
			max_beta = maxf(max_beta, rad_to_deg(atan2(absf(lat), absf(fwd))))
		max_yaw = maxf(max_yaw, absf(p.angular_velocity.y))
	Input.action_release("throttle")
	Input.action_release("steer_right")
	print("STEER %-10s %.2f at 130: max slip %.1f deg, max yaw %.2f rad/s, end %.0f km/s %s" % [id, steer, max_beta, max_yaw, p.kmh(), "SPIN" if max_beta > 25.0 else "ok"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://fspeed.cfg"))
	quit()
