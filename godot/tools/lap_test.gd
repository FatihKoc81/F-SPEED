extends SceneTree
## 8.4.1 sürüş testi (sahip 2026-12-19: "virajda ıslak zeminde spin atıyor yine"): oyuncu fiziğiyle gerçek pistte tur.
## Test, oyuncunun tuşlarına (Input eylemleri) basan basit bir sürücüdür: yolu izler, tam gaz basar; BRAKE=0 ise hiç
## frenlemez (virajı gazla zorlar), aksi halde viraj hızının %MARGIN üstünde frenler. Duvarlar ve kaldırımlar yerinde.
## Kayma açısı 30°'yi geçerse SPIN sayılır (duvara değdikten sonraki 1,5 sn hariç).
## CAR=<id> TRACK=<n> WET=1 SECS=60 BRAKE=0|1 MARGIN=1.15 NITRO=1 godot --headless --fixed-fps 60 --path . --script res://tools/lap_test.gd
func _initialize() -> void:
	_run.call_deferred()

func _env(k: String, d: String) -> String:
	var v := OS.get_environment(k)
	return v if v != "" else d

func _run() -> void:
	var gs = root.get_node("GameState")
	var id := _env("CAR", "meridian")
	gs.garage[id] = {"owned": true, "paint": 0, "rim": 0, "wing": 0, "neon": 0, "motor": 0, "nitro": 0, "lastik": 0}
	gs.car_id = id
	gs.mode = "race"
	gs.rivals = int(_env("RIVALS", "0"))
	gs.laps = 9
	gs.track_id = int(_env("TRACK", "0"))
	gs.weather = gs.WEATHER_RAIN if _env("WET", "1") == "1" else 0
	gs.assist = int(_env("ASSIST", "2"))
	var race = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
	race.skip_intro = true
	root.add_child(race)
	await process_frame
	race.state = "racing"
	for c in race.cars:
		c.frozen = false
	var p = race.player
	var track = p.track
	var brake_on := _env("BRAKE", "1") == "1"
	var margin := float(_env("MARGIN", "1.15"))
	var nitro_on := _env("NITRO", "0") == "1"
	var secs := float(_env("SECS", "60"))
	var max_beta := 0.0
	var spins := 0
	var in_spin := false
	var wall_cool := 0.0
	var walls := 0
	var top := 0.0
	var touches := 0
	for f in int(60.0 * secs):
		await physics_frame
		if p.track_idx < 0:
			continue
		var look := int((9.0 + p.speed * 0.55) / Track.SPACING)
		var ti: int = track.widx(p.track_idx + look)
		var target: Vector3 = track.points[ti]
		var to: Vector3 = target - p.global_position
		var b: Basis = p.global_transform.basis
		var ang := atan2(to.dot(b.x), to.dot(b.z))
		var st := clampf(-ang * 2.4, -1.0, 1.0)
		Input.action_release("steer_left")
		Input.action_release("steer_right")
		if st > 0.02:
			Input.action_press("steer_right", st)
		elif st < -0.02:
			Input.action_press("steer_left", -st)
		var vmax := 999.0
		for k in range(0, 18, 3):
			vmax = minf(vmax, track.target_speed[track.widx(p.track_idx + k * 2)])
		vmax *= margin
		if brake_on and p.speed > vmax + 3.0:
			Input.action_release("throttle")
			Input.action_press("brake", clampf((p.speed - vmax) / 8.0, 0.3, 1.0))
		else:
			Input.action_release("brake")
			Input.action_press("throttle", 1.0)
		if nitro_on:
			Input.action_press("nitro", 1.0)
		top = maxf(top, p.kmh())
		if p.car_touch_time > 0.0:
			touches += 1
		if p.wall_time > 0.0:
			if wall_cool <= 0.0:
				walls += 1
			wall_cool = 1.5
		wall_cool -= 1.0 / 60.0
		var v: Vector3 = p.linear_velocity
		var fwd := v.dot(b.z)
		var lat := v.dot(b.x)
		if v.length() > 8.0 and wall_cool <= 0.0:
			var beta := rad_to_deg(atan2(absf(lat), maxf(absf(fwd), 0.1)))
			if fwd < 0.0:
				beta = 180.0 - beta
			max_beta = maxf(max_beta, beta)
			if beta > 30.0 and not in_spin:
				spins += 1
				in_spin = true
				print("  SPIN t=%.1f s %.0f km/s beta %.0f idx %d steer %.2f touch %.2f gnd %s" % [f / 60.0, p.kmh(), beta, p.track_idx, st, p.car_touch_time, p._grounded()])
			elif beta < 10.0:
				in_spin = false
	print("LAP %-10s track %d wet %s brake %s: %.0f s, top %.0f km/s, max slip %.1f deg, spins %d, walls %d, car touch %.1f s, lap %d" % [id, gs.track_id, _env("WET", "1"), brake_on, secs, top, max_beta, spins, walls, touches / 60.0, p.lap])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://fspeed.cfg"))
	quit()
