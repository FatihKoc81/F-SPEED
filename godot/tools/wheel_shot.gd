extends SceneTree
## 8.4.2 geliştirici aracı (sahip 2026-12-19: "arka tekerler büyük görünüyor bazen, arabadan bile büyük"): her aracı
## yarışta sürerken arka-yan ve yandan çeker. CARS=a,b,c (boşsa tüm filo) SHOT_DIR=... WET=1 xvfb-run godot
## --rendering-method gl_compatibility --path godot --script res://tools/wheel_shot.gd
func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SHOT_DIR") + "/wheel_%s.png" % name)

func _run() -> void:
	root.size = Vector2i(960, 540)
	var gs := root.get_node("GameState")
	gs.quality = 2
	gs.track_id = 0
	gs.career_event = -1
	gs.rivals = 0
	gs.weather = gs.WEATHER_RAIN if OS.get_environment("WET") == "1" else 0
	var ids: Array = []
	if OS.get_environment("CARS") != "":
		ids = OS.get_environment("CARS").split(",")
	else:
		for c in CarCatalog.CARS:
			ids.append(c["id"])
	for id in ids:
		gs.garage[id] = {"owned": true, "paint": 0, "rim": 0, "wing": 0, "neon": 0, "motor": 0, "nitro": 0, "lastik": 0}
		gs.car_id = id
		var race = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
		race.skip_intro = true
		root.add_child(race)
		for i in 5:
			await process_frame
		race.state = "racing"
		var player = race.get("player")
		for c in race.get("cars"):
			c.frozen = false
		player.autopilot = true
		var t := 0.0
		while t < float(OS.get_environment("SECS") if OS.get_environment("SECS") != "" else "6"):
			await physics_frame
			t += 1.0 / 60.0
		var cam: Camera3D = race.get("camera")
		race.set_process(false)
		race.set_physics_process(false)
		cam.process_mode = Node.PROCESS_MODE_DISABLED
		race.get("hud").visible = false
		player.frozen = true
		player.freeze = true
		player.linear_velocity = Vector3.ZERO
		await physics_frame
		var b: Basis = player.global_transform.basis
		cam.global_position = player.global_position - b.z * 6.0 + b.x * 3.5 + Vector3.UP * 1.4
		cam.look_at(player.global_position + Vector3.UP * 0.4, Vector3.UP)
		await _shot("%s_rear" % id)
		cam.global_position = player.global_position + b.x * 6.5 + Vector3.UP * 0.9
		cam.look_at(player.global_position + Vector3.UP * 0.4, Vector3.UP)
		await _shot("%s_side" % id)
		if OS.get_environment("FX") == "1":
			for sm in player.smoke:
				sm.emitting = true
			for sp in player.spray:
				sp.emitting = true
			for i in 40:
				await process_frame
			cam.global_position = player.global_position - b.z * 7.0 + Vector3.UP * 2.0
			cam.look_at(player.global_position + Vector3.UP * 0.4, Vector3.UP)
			await _shot("%s_fx" % id)
		race.queue_free()
		for i in 3:
			await process_frame
	quit()
