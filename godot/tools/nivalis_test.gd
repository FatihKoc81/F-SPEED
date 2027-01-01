extends Node

var race: Node
var fails := 0
var output := OS.get_environment("SHOT_DIR")
var drifting := OS.get_environment("SLIDE") == "1"

func _ready() -> void:
	call_deferred("_run")

func check(result: bool,title: String) -> void:
	if not result:
		fails += 1
	print("PASS " if result else "FAIL ",title)

func shot(label: String) -> void:
	if output.is_empty():
		return
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	check(frame.save_png(output.path_join(label+".png")) == OK,label)
	print("FRAME ",label," idx ",race.player.track_idx," kmh ",race.player.kmh()," angle ",rad_to_deg(race.player.slip_angle)," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	RenderingServer.render_loop_enabled = false

func _run() -> void:
	GameState.career_event = -1
	GameState.mode = GameState.MODE_DRIFT if drifting else GameState.MODE_RACE
	GameState.rivals = 8
	GameState.track_id = 0
	if not drifting:
		check(GameState.race_rivals()==8,"standard grid")
		GameState.rivals = 20
		check(GameState.race_rivals()==20,"large grid")
		GameState.rivals = 8
	GameState.track_id = 10
	GameState.laps = 1
	GameState.saat = GameState.TOD_DUSK
	GameState.weather = GameState.WEATHER_SNOW
	GameState.pad_active = true
	GameState.ayna = false
	GameState.drift_assist = true
	GameState.kayma = 1
	GameState.car_id = "meridian"
	GameState.quality = clampi(int(OS.get_environment("SNOW_Q")),0,4)
	if not output.is_empty():
		RenderingServer.render_loop_enabled = false
	race = load("res://scenes/Race.tscn").instantiate()
	race.skip_intro = true
	add_child(race)
	var t: Track = race.track
	var p: RaceCar = race.player
	check(t.is_alpine() and t.count()>900 and t.ice_end > t.ice_start,"Nivalis route and lake")
	check(t.has_node("Conifers") and t.has_node("Chevrons") and t.has_node("Banners") and t.has_node("FrozenLake"),"scenery")
	check(race.camera.has_node("Snowfall"),"snowfall")
	check(race.cars.size()==(1 if drifting else 11),"race or solo drift")
	print("ROUTE ", t.count()," samples, ", t.length, " m, ice ",t.ice_start,"..",t.ice_end," flakes ",race.camera.get_node("Snowfall").amount)
	p.autopilot = not drifting
	var got_ice := false
	var got_land := false
	var got_grid := false
	var got_slide := false
	var got_peak := false
	var started := false
	var drift_ticks := 0
	var complete := false
	if drifting:
		Input.action_press("throttle")
	for f in 12000:
		await get_tree().physics_frame
		if f%900 == 0:
			print("ADVANCE ", f, " idx ",p.track_idx, " kmh ",roundi(p.kmh())," lap ",p.lap, " contacts ",p.wall_contacts)
		if race.state == "finished" or p.lap == 2:
			complete = true
			break
		if race.state != "racing":
			continue
		if drifting:
			if p.speed > 23.0 and not started:
				started = true
				Input.action_press("steer_right",.77)
				Input.action_press("handbrake")
			if started:
				drift_ticks += 1
				if drift_ticks == 17:
					Input.action_release("handbrake")
				if drift_ticks == 47:
					await shot("drift")
					got_slide = p.drifting and race.drift.combo > 1.0
					print("SLIDE telemetry ",rad_to_deg(p.slip_angle)," points ",race.drift.combo)
				if drift_ticks == 54:
					Input.action_release("steer_right")
					Input.action_release("throttle")
				if drift_ticks > 137:
					break
			if f > 1350:
				break
			continue
		if not got_grid and p.race_time > 3.2:
			got_grid = true
			await shot("start")
			var moving := 0
			for c in race.cars:
				if c.is_ai and c.speed > 2.:
					moving += 1
			check(moving == 10, "all ten moving")
		if p.lap > 0 and p.track_idx >= 34 and not got_land:
			got_land = true
			await shot("pass")
		if p.lap > 0 and p.track_idx >= t.ice_start+21 and not got_ice:
			check(p.road_grip == Track.ICE,"ice grip engaged")
			got_ice = true
			await shot("lake")
		if got_ice and not got_peak and p.track_idx >= t.ice_end+32:
			check(p.road_grip == Track.SNOW,"snow grip restored")
			got_peak = true
			await shot("ascent")
			if not output.is_empty():
				break
	if drifting:
		check(got_slide,"measured drift and points")
	else:
		check(got_land and got_ice and got_peak,"crossed lake")
		if output.is_empty():
			check(complete,"AI completes lap")
	print("NIVALIS_CHECK failed=",fails)
	for node in race.find_children("*","",true,false):
		if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
			node.stop()
	race.queue_free()
	await get_tree().process_frame
	OS.delay_msec(170)
	for f in 3:
		await get_tree().process_frame
	get_tree().quit(1 if fails else 0)
