extends SceneTree
## Geliştirici aracı (dışa aktarılmaz): yarış içinden yakın (takip kamerası) ve uzak (rakip) araç görüntüsü.
## SHOT_DIR=... SHOT_Q=1 xvfb-run godot --rendering-driver vulkan --rendering-method mobile --path godot --script res://tools/race_shot.gd

func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SHOT_DIR") + "/race_%s.png" % name)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var gs := root.get_node("GameState")
	gs.quality = int(OS.get_environment("SHOT_Q")) if OS.get_environment("SHOT_Q") != "" else 1
	gs.track_id = 0
	gs.career_event = -1
	change_scene_to_file("res://scenes/Race.tscn")
	for i in 30:
		await process_frame
	var race := current_scene
	var player: RaceCar = race.get("player")
	player.autopilot = true
	var t := 0.0
	while t < 14.0:
		await process_frame
		t += 1.0 / 60.0
	await _shot("chase")
	var cam: Camera3D = race.get("camera")
	cam.set_process(false)
	cam.set_physics_process(false)
	# Rakip araçlara yakın ve uzak bakış
	var cars: Array = race.get("cars")
	var k := 0
	for c in cars:
		if c == player:
			continue
		var b: Basis = c.global_transform.basis
		cam.global_position = c.global_position + b.z * 5.5 + b.x * 3.2 + Vector3.UP * 1.3
		cam.look_at(c.global_position + Vector3.UP * 0.5, Vector3.UP)
		await _shot("near%d" % k)
		cam.global_position = c.global_position + b.z * 26.0 + b.x * 9.0 + Vector3.UP * 3.0
		cam.look_at(c.global_position + Vector3.UP * 0.5, Vector3.UP)
		await _shot("far%d" % k)
		k += 1
		if k >= 2:
			break
	quit()
