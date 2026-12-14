extends SceneTree
## Geliştirme aracı: 100 km/s'te tam direksiyon 2 s, gazlı (THR=1) ve gazsız (THR=0); yanal kayma ve drift ölçülür.
## THR=1 CAR=kivilcim godot --headless --fixed-fps 60 --path godot --script res://tools/slide_test.gd
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var gs = root.get_node("GameState")
	var id: String = OS.get_environment("CAR") if OS.get_environment("CAR") != "" else gs.car_id
	gs.garage[id] = {"owned": true, "paint": 0, "rim": 0, "wing": 0, "neon": 0, "motor": 0, "nitro": 0, "lastik": 0}
	gs.car_id = id
	gs.mode = "race"
	gs.rivals = 0
	gs.laps = 3
	gs.track_id = 0
	var race = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
	race.skip_intro = true
	root.add_child(race)
	await process_frame
	race.state = "racing"
	for c in race.cars:
		c.frozen = false
	var p = race.player
	p.autopilot = true
	var tr = race.track
	for f in 60 * 60:
		await physics_frame
		var ahead: float = tr.radii[tr.widx(p.track_idx + 12)]
		if p.kmh() > 85.0 and ahead < 60.0:
			break
	p.autopilot = false
	var dir := "steer_right" if p.road_steer() > 0.0 else "steer_left"
	var thr := float(OS.get_environment("THR"))
	Input.action_press(dir, float(OS.get_environment("STEER")) if OS.get_environment("STEER") != "" else 0.7)
	if thr > 0.0:
		Input.action_press("throttle", thr)
	var lat := 0.0
	var drift := 0.0
	var yaw := 0.0
	var slip := 0.0
	for f in 150:
		await physics_frame
		lat = maxf(lat, absf(p.lateral_speed))
		drift = maxf(drift, p.drift_amount)
		yaw = maxf(yaw, absf(p.angular_velocity.y))
		var v: Vector3 = p.linear_velocity
		if v.length() > 3.0:
			slip = maxf(slip, rad_to_deg(v.normalized().angle_to(p.global_transform.basis.z)))
		if f % 6 == 5:
			print("T %.1f lat=%.1f yaw=%.2f kmh=%.0f wall=%.2f" % [(f + 1) / 60.0, p.lateral_speed, p.angular_velocity.y, p.kmh(), p.wall_time])
	print("SLIDE %s thr=%.0f lat=%.1f m/s drift=%.2f yaw=%.2f rad/s slip=%.0f deg end=%.0f km/s" % [id, thr, lat, drift, yaw, slip, p.kmh()])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://fspeed.cfg"))
	quit()
