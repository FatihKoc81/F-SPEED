extends Node
## Run with a clean, disposable Godot user data directory. Uses real settings buttons.
var failed := 0
var output := OS.get_environment("SHOT_DIR")

func _ready() -> void:
	call_deferred("_run")

func check(condition: bool, title: String) -> void:
	print("PASS " if condition else "FAIL ", title)
	if not condition:
		failed += 1

func capture(label: String) -> void:
	for f in 4:
		await get_tree().process_frame
	if not output.is_empty():
		await RenderingServer.frame_post_draw
		check(get_viewport().get_texture().get_image().save_png(output.path_join(label+".png")) == OK, label)

func _run() -> void:
	if OS.get_environment("FS_DISPOSABLE_SAVE") != "1":
		push_error("This test writes settings. Use an isolated data directory and set FS_DISPOSABLE_SAVE=1.")
		get_tree().quit(2)
		return
	check(GameState.rivals == 8 and GameState.drift_assist, "clean profile defaults")
	var menu: Node = load("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	menu._home_open(menu._open_settings)
	await capture("settings")
	check(menu._drift_help.is_visible_in_tree() and menu._rivals_btn.is_visible_in_tree(), "settings accessible")
	check(not menu._drift_help.get_global_rect().intersects(menu._rivals_btn.get_global_rect()), "separate settings buttons")
	menu._drift_help.pressed.emit()
	for n in 12:
		menu._rivals_btn.pressed.emit()
	check(GameState.rivals == 20 and not GameState.drift_assist, "controls switch to manual and 20 rivals")
	GameState.rivals = 8
	GameState.drift_assist = true
	GameState.load_data()
	check(GameState.rivals == 20 and not GameState.drift_assist, "settings persisted")
	menu._rivals_btn.pressed.emit()
	check(GameState.rivals == 1, "rival selector wraps")
	menu._close_settings()
	menu._start(GameState.MODE_RACE)
	var picker: EnvPicker = menu._env
	picker._tracks[10].pressed.emit()
	picker._weathers[3].pressed.emit()
	await capture("picker")
	check(GameState.track_id == 10 and GameState.weather == GameState.WEATHER_SNOW and GameState.is_alpine(), "Nivalis and snow selected")
	check(picker._tracks.size() == 12 and picker._weathers.size() == 4, "all tracks and weather options")
	picker._tracks[0].pressed.emit()
	picker._weathers[1].pressed.emit()
	menu.queue_free()
	await get_tree().process_frame
	if output.is_empty():
		GameState.quality = 0
		GameState.mode = GameState.MODE_RACE
		for n in [8,20]:
			GameState.rivals = n
			var race: Node = load("res://scenes/Race.tscn").instantiate()
			race.skip_intro = true
			add_child(race)
			race.player.autopilot = true
			check(race.cars.size() == n + 1, "normal grid %d" % n)
			for f in 480:
				await get_tree().physics_frame
			var moving := 0
			for c in race.cars:
				if c.is_ai and c.speed > 1.0:
					moving += 1
			check(moving == n, "moving opponents %d/%d" % [moving,n])
			check(is_equal_approx(race.player.road_grip,0.74), "rain grip on asphalt")
			race.queue_free()
			await get_tree().process_frame
	print("OPTIONS_CHECK failed=",failed)
	get_tree().quit(int(failed > 0))
