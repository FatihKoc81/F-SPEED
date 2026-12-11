extends SceneTree
## Geliştirme aracı: OTOBAN'da tam gazla 0-100 / 0-200 / 0-300 süreleri ve son hız (nitrosuz).
## CAR=akinci MOTOR=0 godot --headless --fixed-fps 60 --path . --script res://tools/accel_test.gd
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var gs = root.get_node("GameState")
	var ids := OS.get_environment("CAR")
	for id in [ids]:
		gs.garage[id] = {"owned": true, "paint": 0, "rim": 0, "wing": 0, "neon": 0, "motor": int(OS.get_environment("MOTOR")), "nitro": 0, "lastik": 0}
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
		var p = race.player
		p.autopilot = true
		p.ai_skill = 1.3
		p.is_ai = OS.get_environment("NITRO") == "1"
		var t0 := -1.0
		var marks := [100.0, 200.0, 300.0]
		var times := {}
		var top := 0.0
		for f in 60 * 90:
			await physics_frame
			p.nitro = 1.0 if OS.get_environment("NITRO") == "1" else 0.0
			var k: float = p.kmh()
			if f % 120 == 0 and OS.get_environment("LOG") == "1":
				print("t=%d %.0f km/s thr %.2f ef %.0f g %d sh %.2f br %.1f dk %.3f ap %s ai %s" % [f / 60, k, p.in_throttle, p.engine_force, p.gear, p._shift_t, p.brake, p.drag_k, p.autopilot, p.is_ai])
			if t0 < 0.0 and k > 1.0:
				t0 = f / 60.0
			top = maxf(top, k)
			for m in marks:
				if k >= m and not times.has(m):
					times[m] = snappedf(f / 60.0 - t0, 0.1)
		print("ACCEL %-9s 0-100 %s  0-200 %s  0-300 %s  top %.0f km/s" % [id, times.get(100.0, "-"), times.get(200.0, "-"), times.get(300.0, "-"), top])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://fspeed.cfg"))
	quit()
