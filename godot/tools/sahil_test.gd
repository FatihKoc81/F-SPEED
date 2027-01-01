extends Node
## Use a fresh XDG_DATA_HOME. Run as a normal scene so autoloads resolve.
## SAHIL_Q=0|1|2 SAHIL_NIGHT=1 SAHIL_SPRINT=1. SHOT_DIR enables live frame capture.
var fails := 0
var shots := OS.get_environment("SHOT_DIR")
var night := OS.get_environment("SAHIL_NIGHT") == "1"
var sprint := OS.get_environment("SAHIL_SPRINT") == "1"
var race: Node
var bench := OS.get_environment("SAHIL_BENCH") == "1"

func check(value: bool, description: String) -> void:
	if not value:
		fails += 1
	print(("PASS " if value else "FAIL ") + description)

func _ready() -> void:
	call_deferred("_run")

func _shot(label: String) -> void:
	RenderingServer.render_loop_enabled = true
	for frame in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var p: RaceCar = race.player
	var file := ("gece_" if night else "gunduz_") + label + ".png"
	var img := get_viewport().get_texture().get_image()
	check(img.save_png(shots.path_join(file)) == OK, file)
	print("FRAME ", file," ",p.track_idx, " ", p.kmh(), " km/h, draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	RenderingServer.render_loop_enabled = false

func _test_picker() -> void:
	var menu: Node = load("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	for i in 3:
		await get_tree().process_frame
	menu._start(GameState.MODE_RACE)
	var picker: EnvPicker = menu._env
	var coast := GameState.track_id
	picker._tracks[0].pressed.emit()
	check(not picker._formats[1].visible and not GameState.is_coast_track(),"legacy track leaves sprint hidden")
	picker._tracks[coast].pressed.emit()
	picker._tods[GameState.TOD_DAY].pressed.emit()
	picker._formats[0].pressed.emit()
	check(picker._formats[0].visible and not GameState.coast_sprint and GameState.race_tod() == GameState.TOD_DAY,"picker day circuit")
	picker._tods[GameState.TOD_NIGHT].pressed.emit()
	picker._formats[1].pressed.emit()
	check(GameState.is_coast_track() and GameState.coast_sprint and GameState.race_tod() == GameState.TOD_NIGHT and "20 rakip" in picker._sum.text,"picker night sprint")
	if not shots.is_empty():
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		check(img.save_png(shots.path_join("menu.png")) == OK,"menu.png")
	await _close_scene(menu)

func _close_scene(scene: Node) -> void:
	# A fast, off-screen run can quit before the audio mix thread releases
	# the active Ogg playback, particularly with the Dummy audio driver.
	if GameState._music != null:
		GameState._music.stop()
	for child in scene.find_children("*","",true,false):
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D or child is AudioStreamPlayer2D:
			child.stop()
	scene.queue_free()
	await get_tree().process_frame
	OS.delay_msec(170)
	for frame in 3:
		await get_tree().process_frame
	get_tree().quit(1 if fails else 0)

func _run() -> void:
	GameState.quality = clampi(int(OS.get_environment("SAHIL_Q")),0,2)
	GameState.weather = GameState.WEATHER_CLEAR
	GameState.saat = GameState.TOD_NIGHT if night else GameState.TOD_DAY
	GameState.coast_sprint = sprint
	GameState.coast_camera = 0
	GameState.mode = GameState.MODE_RACE
	GameState.career_event = -1
	GameState.laps = 1
	GameState.control = GameState.CONTROL_WHEEL
	GameState.car_id = "meridian"
	if OS.get_environment("SAHIL_PAD") == "1":
		GameState.pad_active = true
		GameState.ayna = false
	for i in Track.LAYOUTS.size():
		if Track.LAYOUTS[i]["id"] == "sahil_sehri":
			GameState.track_id = i
	check(GameState.is_coast_track() and GameState.race_rivals() == 20,"20 opponents configured")
	if OS.get_environment("SAHIL_MENU") == "1":
		await _test_picker()
		return
	if not shots.is_empty():
		RenderingServer.render_loop_enabled = false
	race = load("res://scenes/Race.tscn").instantiate()
	race.skip_intro = true
	add_child(race)
	var t: Track = race.track
	var p: RaceCar = race.player
	check(t.count() > 1200 and t.length > 2800 and t.building_count > 100,"route and city blocks")
	check(t.half_width_at(0) > 8. and t.half_width_at(1080) < 6., "variable width")
	check((t.sprint_end > 0) == sprint and t.has_node("SprintFinish") == sprint,"correct finish")
	check(t.has_node("SahilStart") and t.has_node("Palms0") and t.has_node("Crowns0"),"gantry and palm LOD pair")
	check(t.find_child("Walkers*",true,false) != null,"pedestrians")
	check(t.has_node("Fireworks0") == night and t.has_node("Lamps0") == night,"night effects")
	var drivers := {}
	for car in race.cars:
		if car.is_ai:
			drivers[car.driver_name] = true
	check(drivers.size() == 20 and race.cars.size() == 21,"20 distinct AI drivers")
	check(race.camera.mode == 0,"chase start")
	race._cycle_camera()
	race._cycle_camera()
	check(race.camera.mode == 2 and p.to_local(race.camera.global_position).distance_to(p.hood_eye()) < .1,"hood")
	race._cycle_camera()
	race._cycle_camera()
	p.autopilot = true
	var captured := {}
	var complete := false
	var crossed_start := false
	var max_ticks := 60 * 125
	for f in max_ticks:
		await get_tree().physics_frame
		if bench and f == 355:
			RenderingServer.render_loop_enabled = true
			for warmup in 5:
				await RenderingServer.frame_post_draw
			var start := Time.get_ticks_usec()
			var draws := 0.0
			var primitives := 0.0
			for i in 20:
				await RenderingServer.frame_post_draw
				draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
				primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			print("SAHIL_BENCH ",RenderingServer.get_video_adapter_name()," ",get_viewport().size," FPS ",20000000.0/(Time.get_ticks_usec()-start)," draws ",draws/20," primitives ",primitives/20)
			break
		if f == 470:
			var moving := 0
			for car in race.cars:
				if car.is_ai and car.speed > 2.0:
					moving += 1
			check(moving == 20,"all 20 moving")
			check(race.hud._board.get_child_count() == 5,"five-row leaderboard")
		# Twenty different cars can delay the back row. Validate timing on the
		# first actual crossing, independent of the grid's acceleration.
		if not crossed_start and p.lap > 0:
			crossed_start = true
			var stamp := p.coast_times[t.count()]
			check(stamp > 0. and absf(stamp-p.race_time) < .05,"start timing point")
		if f % 600 == 0:
			print("SIM ",f," idx ",p.track_idx," speed ",roundi(p.kmh())," lap ",p.lap," gates ",p.sprint_checkpoint)
		if not bench and not shots.is_empty() and race.state == "racing":
			var frame := roundi(p.race_time * 60)
			if frame == 140:
				await _shot("grid")
				if OS.get_environment("SAHIL_CARD") == "1":
					race.hud.visible = false
					await _shot("card")
					race.hud.visible = true
			if frame == 206 and OS.get_environment("SAHIL_FAST") != "1":
				await _shot("start")
			if frame == 333 and OS.get_environment("SAHIL_FAST") != "1":
				await _shot("sahil")
			if frame == 435:
				await _shot("bulvar")
				if OS.get_environment("SHORT") == "1":
					break
			if p.lap == 1:
				for idx in [192,394,570,993,1145]:
					if OS.get_environment("SAHIL_FAST") == "1" and idx in [570,1145]:
						continue
					if p.track_idx >= idx and not captured.has(idx):
						captured[idx] = true
						if idx == 192:
							race._cycle_camera()
							race._cycle_camera()
						if idx == 192:
							for i in 94:
								await get_tree().physics_frame
						await _shot(str(idx))
						if idx == 192:
							race._cycle_camera()
							race._cycle_camera()
		if p.is_finished:
			complete = true
			break
	if not bench and OS.get_environment("SHORT") != "1":
		check(crossed_start, "start line crossed")
		check(complete and race.state == "finished", "player completed format")
		check(p.sprint_checkpoint == 5 and p.best_lap == 0.0 if sprint else p.lap == 2 and p.best_lap > 0., "correct completion rules")
		var count := 0
		for car in race.cars:
			if car.is_finished:
				count += 1
		print("FINISH ",p.finish_time," seconds, position ",race.hud.standings().find(p)+1," finished at player crossing ",count)
	print("SAHIL_CHECK quality=",GameState.quality," night=",night," sprint=",sprint," failed=",fails)
	RenderingServer.render_loop_enabled = true
	Engine.time_scale = 1.
	await _close_scene(race)
