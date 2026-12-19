extends SceneTree
## 8.4.2: yağmurda takip kamerasından yarış görüntüsü (arka teker su sisi kontrolü). CAR=<id> SHOT_DIR=... NAME=...
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1600, 720)
	var gs := root.get_node("GameState")
	gs.quality = int(OS.get_environment("SHOT_Q")) if OS.get_environment("SHOT_Q") != "" else 2
	gs.track_id = 0
	gs.rivals = 3
	gs.weather = gs.WEATHER_RAIN
	var id := OS.get_environment("CAR") if OS.get_environment("CAR") != "" else "meridian"
	gs.garage[id] = {"owned": true, "paint": 0, "rim": 0, "wing": 0, "neon": 0, "motor": 0, "nitro": 0, "lastik": 0}
	gs.car_id = id
	var race = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
	race.skip_intro = true
	root.add_child(race)
	for i in 5:
		await process_frame
	race.state = "racing"
	for c in race.cars:
		c.frozen = false
	race.player.autopilot = true
	for i in 60 * 9:
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SHOT_DIR") + "/rain_%s.png" % OS.get_environment("NAME"))
	quit()
