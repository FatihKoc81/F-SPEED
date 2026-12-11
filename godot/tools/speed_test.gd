extends SceneTree
## Geliştirme aracı (dışa aktarılmaz): OTOBAN'da bir aracın ulaştığı en yüksek hız.
## CAR=simsek MOTOR=3 NITRO_FILL=1 godot --headless --fixed-fps 60 --path . --script res://tools/speed_test.gd
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var gs = root.get_node("GameState")
	var id := OS.get_environment("CAR")
	if id == "":
		id = "simsek"
	gs.garage[id] = {"owned": true, "paint": 0, "rim": 0, "wing": 0, "neon": 0, "motor": int(OS.get_environment("MOTOR")), "nitro": 3, "lastik": 3}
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
	p.is_ai = OS.get_environment("AI") == "1"
	var top := 0.0
	var fill := OS.get_environment("NITRO_FILL") == "1"
	for f in 60 * 110:
		await physics_frame
		if fill:
			p.nitro = 1.0
		top = maxf(top, p.kmh())
		if false:
			print("t=%ds %.0f km/s idx %d" % [f / 60, p.kmh(), p.track_idx])
	print("SPEED %s top %.0f km/s, nitro_top %.0f, lap %d best %.1f" % [id, top, p.nitro_top * 3.6, p.lap, p.best_lap])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://fspeed.cfg"))  # geliştirme kaydını kirletme
	quit()
