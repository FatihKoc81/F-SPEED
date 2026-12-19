extends SceneTree
## 8.4.2: tekerlek görsellerinin dünya boyutunu sürüş boyunca ölçer (sahip: "arka tekerler büyük görünüyor")
func _initialize() -> void:
	_run.call_deferred()

func _wheel_size(w: Node3D) -> float:
	var mx := 0.0
	for c in w.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var ab: AABB = mi.global_transform * mi.get_aabb()
		mx = maxf(mx, ab.size.y)
	return mx

func _run() -> void:
	var gs = root.get_node("GameState")
	gs.weather = gs.WEATHER_RAIN
	var ids: Array = []
	for c in CarCatalog.CARS:
		ids.append(c["id"])
	for id in ids:
		gs.garage[id] = {"owned": true, "paint": 0, "rim": 0, "wing": 0, "neon": 0, "motor": 0, "nitro": 0, "lastik": 0}
		gs.car_id = id
		gs.mode = "race"
		gs.rivals = 5
		gs.track_id = 0
		var race = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
		race.skip_intro = true
		root.add_child(race)
		await process_frame
		race.state = "racing"
		for c in race.cars:
			c.frozen = false
			c.autopilot = true if c == race.player else c.autopilot
		var worst := {}
		for f in 60 * 25:
			await physics_frame
			if f % 20 != 0:
				continue
			for c in race.cars:
				for w in c.wheels:
					var s := _wheel_size(w)
					var exp: float = w.wheel_radius * 2.0
					var r := s / maxf(exp, 0.01)
					var key: String = "%s %s" % [c.car_spec.get("id", "?"), "rear" if w.position.z < 0 else "front"]
					worst[key] = maxf(float(worst.get(key, 0.0)), r)
		var line := "PROBE %-10s:" % id
		for k in worst.keys():
			if worst[k] > 1.15 or worst[k] < 0.7:
				line += "  %s %.2f" % [k, worst[k]]
		print(line)
		race.queue_free()
		await process_frame
	quit()
