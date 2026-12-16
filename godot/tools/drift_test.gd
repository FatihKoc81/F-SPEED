extends SceneTree
## Geliştirme aracı: sürdürülen drift. ~100 km/s'te viraja girerken DRİFT + direksiyon 0,4 s, sonra gaz + direksiyon
## (STEER, varsayılan 0,5) 3 s, sonra gaz kesilir. Kayma açısı, hız ve dönme ölçülür.
## STEER=0.5 godot --headless --fixed-fps 60 --path godot --script res://tools/drift_test.gd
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
	gs.track_id = int(OS.get_environment("TRACK")) if OS.get_environment("TRACK") != "" else 0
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
		var ahead: float = tr.radii[tr.widx(p.track_idx + 8)]
		if p.kmh() > (float(OS.get_environment("KMH")) if OS.get_environment("KMH") != "" else 95.0) and ahead < 70.0:
			break
	for f in 240:
		await physics_frame
		if absf(p.in_steer) > 0.35:
			break
	var ap_dir: float = signf(p.in_steer)
	p.autopilot = false
	print("START lat=%.1f rs=%.2f r=%.0f" % [tr.lateral_offset(p.global_position, p.track_idx), p.road_steer(), tr.radii[tr.widx(p.track_idx + 8)]])
	var far: Vector3 = tr.points[tr.widx(p.track_idx + 20)] - p.global_position
	var pb: Basis = p.global_transform.basis
	var dir := "steer_right" if -atan2(far.dot(pb.x), far.dot(pb.z)) > 0.0 else "steer_left"
	dir = "steer_right" if ap_dir > 0.0 else "steer_left"
	if OS.get_environment("DIR") != "":
		dir = "steer_right" if OS.get_environment("DIR") == "R" else "steer_left"
	var st := float(OS.get_environment("STEER")) if OS.get_environment("STEER") != "" else 0.5
	Input.action_press("throttle", 1.0)
	Input.action_press(dir, 0.8)
	Input.action_press("handbrake")
	var mx_beta := 0.0
	var mx_yaw := 0.0
	var held := 0
	for f in 60 * 5:
		if f == 24:
			Input.action_release("handbrake")
			Input.action_release(dir)
			Input.action_press(dir, st)
		if f == 24 + 180:
			Input.action_release("throttle")
		if f > 24 and OS.get_environment("FOLLOW") != "":
			var rs: float = p.road_steer()
			# sürücü taklidi: driftte yolu izlemek için direksiyonla açıyı ayarlar
			var want: float = clampf(rs * 1.4, -1.0, 1.0)
			Input.action_release("steer_left")
			Input.action_release("steer_right")
			if absf(want) > 0.02:
				Input.action_press("steer_right" if want > 0.0 else "steer_left", absf(want))
		await physics_frame
		var beta := rad_to_deg(absf(atan2(p.lateral_speed, maxf(absf(p.forward_speed), 1.0))))
		if f > 24 and f < 204:
			mx_beta = maxf(mx_beta, beta)
			if p.drift_hold:
				held += 1
		mx_yaw = maxf(mx_yaw, absf(p.angular_velocity.y))
		if f % 12 == 11:
			print("T %.1f beta=%.0f yaw=%.2f kmh=%.0f hold=%s wall=%.2f lat=%.1f rs=%.2f" % [(f + 1) / 60.0, beta, p.angular_velocity.y, p.kmh(), p.drift_hold, p.wall_time, tr.lateral_offset(p.global_position, p.track_idx), p.road_steer()])
	print("DRIFT %s steer=%.1f max_beta=%.0f deg yaw=%.2f held=%.1f s end=%.0f km/s" % [id, st, mx_beta, mx_yaw, held / 60.0, p.kmh()])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://fspeed.cfg"))
	quit()
