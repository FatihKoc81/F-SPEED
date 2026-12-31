extends SceneTree
## Geliştirici aracı (dışa aktarılmaz): SİS KORUSU GT'de kaput ve takip kamerası görüntüsü.
## SHOT_DIR=/tmp SHOT_CAR=stormline xvfb-run godot --rendering-method gl_compatibility --path godot --script res://tools/gt_shot.gd

func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SHOT_DIR") + "/gt_%s_%s.png" % [OS.get_environment("SHOT_CAR"), name])

func _run() -> void:
	root.size = Vector2i(960, 432)
	var gs := root.get_node("GameState")
	gs.quality = 1
	gs.career_event = -1
	gs.mode = gs.MODE_RACE
	gs.weather = gs.WEATHER_CLEAR
	gs.saat = gs.TOD_DAY
	var car_id := OS.get_environment("SHOT_CAR")
	if car_id != "":
		gs.car_id = car_id
		gs.garage[car_id] = gs.garage.get(car_id, {})
	for i in Track.LAYOUTS.size():
		if Track.LAYOUTS[i]["id"] == "gt_forest":
			gs.track_id = i
	gs.gt_camera_mode = 2
	change_scene_to_file("res://scenes/Race.tscn")
	for i in 8:
		await process_frame
	var race := current_scene
	var cam = race.get("camera")
	var cine = race.get("cine")
	if cine:
		cine.queue_free()
	cam.make_current()
	cam.mode = 2
	cam.snap()
	await _shot("kaput")
	cam.mode = 0
	cam.snap()
	await _shot("takip")
	print("SHOT DONE eye=", race.get("player").hood_eye())
	quit()
