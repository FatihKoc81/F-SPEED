extends Node

var failures := 0
var race: Node
var job := OS.get_environment("FS_QA_KIND")
var q := clampi(int(OS.get_environment("FS_QA_QUALITY")),0,1)
var course := clampi(int(OS.get_environment("FS_QA_TRACK")),0,11)
var output := OS.get_environment("SHOT_DIR")
var is_baseline := OS.get_environment("FS_QA_BASELINE") == "1"
var is_night := OS.get_environment("FS_QA_NIGHT") == "1"

func _ready() -> void:
	call_deferred("_run")

func check(result: bool, label: String) -> void:
	if not result:
		failures += 1
	print("PASS " if result else "FAIL ",label)

func _run() -> void:
	# Same catalog shuffle in both quality presets. Do not alter the game's RNG.
	seed(810106)
	GameState.quality = q
	GameState.career_event = -1
	GameState.track_id = course
	GameState.car_id = "meridian"
	GameState.mode = GameState.MODE_TIME if job == "lap" else GameState.MODE_RACE
	GameState.rivals = 8
	GameState.laps = 1
	GameState.saat = GameState.TOD_NIGHT if is_night else (GameState.TOD_DUSK if course == 10 else GameState.TOD_DAY)
	GameState.weather = GameState.WEATHER_SNOW if course == 10 else GameState.WEATHER_CLEAR
	GameState.coast_camera = 0
	GameState.coast_sprint = false
	GameState.drift_assist = true
	GameState.pad_active = true
	GameState.ayna = false
	race = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
	race.skip_intro = true
	race.process_mode = Node.PROCESS_MODE_PAUSABLE
	if not output.is_empty():
		RenderingServer.render_loop_enabled = false
	add_child(race)
	var t: Track = race.track
	var p: RaceCar = race.player
	check(is_equal_approx(get_viewport().scaling_3d_scale, .60 if q == 0 else .80),"3D quality scale")
	check(t.count() > 200, "sampled route"); check(t.count() == t.target_speed.size(),"speed samples")
	if not is_baseline:
		check(bool(p.call("classic_dry_assist")) == (course < 10),"classic assisted dry routing")
		check(is_equal_approx(float(p.call("stability_gain")),1.),"full stability")
		GameState.drift_assist = false
		check(not bool(p.call("classic_dry_assist")) and float(p.call("stability_gain")) > 0. and float(p.call("stability_gain")) < 1., "off preserves reduced stability")
		GameState.drift_assist = true
		check(Track.WET > .80 and Track.WET < Track.DRY and Track.SNOW < Track.WET and Track.ICE < Track.SNOW,"moderate wet + surface ordering")
	if course == 11 and not is_baseline and job != "lap":
		var ids := {}
		var count_sum := Vector3i.ZERO
		for ai in race.cars:
			if ai.is_ai:
				var id: String = ai.car_spec.get("id","")
				var source: Dictionary = CarCatalog.by_id(id)
				check(not ids.has(id) and ai.car_spec["body"]["model"] == source["body"]["model"] and not str(source["body"]["model"]).is_empty(),"garage body "+id)
				var vis: Node = ai._vis.find_child("Body",true,false)
				var source_path := CarVisual.model_path(source["body"])
				var real_mesh := false
				for node in ai._vis.find_children("*","Node3D",true,false):
					if not source_path.is_empty() and node.scene_file_path == source_path:
						real_mesh = true
						break
				check(real_mesh and vis is MeshInstance3D and vis.mesh != null and not ai.car_style.has("coast_body"),"real model "+id)
				if vis != null and vis.has_meta("catalog_lod_counts"):
					var count: Vector3i = vis.get_meta("catalog_lod_counts")
					check(count.x >= count.y and count.y >= count.z and count.z > 0 and ai._vis.find_child("BodyRaceLOD",true,false) != null,"actual GLB indexed LOD "+id)
					count_sum += count
				ids[id] = true
		check(ids.size()==20 and not ids.has(GameState.car_id),"20 unique actual non-player garage cars")
		if count_sum.x > 0:
			print("CATALOG_LOD total_source_near_far=",count_sum)
		check(t.find_child("Spectators*",true,false) != null and t.find_child("Walkers*",true,false) != null,"3D crowd and walking bodies")
	p.autopilot = true
	var start := Time.get_ticks_msec()
	var got_grid := false
	var got_lake := false
	var got_pass := false
	var complete := false
	var shots := 0
	if job == "lap":
		for i in 60*240:
			await get_tree().physics_frame
			if p.lap >= 2 or race.state == "finished":
				complete = true
				break
			if i%3600==0:
				print("ADVANCE ",course," ",i," ",p.track_idx," lap ",p.lap," speed ",p.kmh())
		check(complete and p.lap>=2 and p.best_lap>0. and p.wall_contacts==0,"clean full lap")
		print("LAP_DONE track=",course," id=",t.layout["id"]," lap=",p.lap," seconds=",p.best_lap," walls=",p.wall_contacts," runtime_ms=",Time.get_ticks_msec()-start)
	elif job == "render" or job == "route":
		var gantry := false
		for i in 60*155:
			await get_tree().physics_frame
			if race.state != "racing":
				continue
			if course == 11 and not gantry and p.race_time > 2.75:
				gantry = true
				await _capture("stand")
				shots += 1
			if not got_grid and p.race_time > 4.3:
				got_grid = true
				if course == 10 and not is_baseline:
					var powder_cars := 0
					for car in race.cars:
						if car.is_ai and car.smoke.size() == 2 and car.smoke[0].emitting:
							powder_cars += 1
					check(p.smoke[0].emitting and powder_cars>0 and race.skid_marks.multimesh.visible_instance_count>0,"snow powder and tyre marks")
				print("GRID track=",course," cars=",race.cars.size()," scale=",get_viewport().scaling_3d_scale)
				await _capture("grid")
				shots += 1
				if course < 10:
					break
			if course == 10:
				if not got_lake and p.lap > 0 and p.track_idx >= t.ice_start+18 and p.track_idx < t.ice_end:
					got_lake = true
					check(p.road_grip == Track.ICE,"ice route active")
					await _capture("lake")
					shots += 1
				if not got_pass and p.lap > 0 and p.track_idx >= t.ice_end+24:
					got_pass = true
					await _capture("snowpass")
					shots += 1
					break
			elif course == 11:
				if not got_pass and p.lap >= 1 and p.track_idx >= 60:
					got_pass = true
					await _capture("boulevard")
					shots += 1
					break
		check(got_grid,"grid render")
		if course == 10:
			check(got_lake and got_pass,"lake and snowy road frames")
		if course == 11:
			check(got_pass,"boulevard frame")
	else:
		for i in 540:
			await get_tree().physics_frame
		check(p.kmh()>10.,"player moved")
		if course == 11:
			var moving := 0
			for car in race.cars:
				if car.is_ai and car.kmh()>5.:
					moving += 1
			check(moving==20,"all 20 garage cars moving")
	print("FINISH_QA course=",course," q=",q," job=",job," failures=",failures," frames=",shots)
	RenderingServer.render_loop_enabled = true
	# Drain local audio cleanly on the baseline and candidate.
	if GameState._music != null:
		GameState._music.stop()
	for n in race.find_children("*","",true,false):
		if n is AudioStreamPlayer or n is AudioStreamPlayer3D or n is AudioStreamPlayer2D:
			n.stop()
	race.queue_free()
	await get_tree().process_frame
	OS.delay_msec(150)
	get_tree().quit(1 if failures else 0)

func _capture(label: String) -> void:
	print("POSE ",label," idx=",race.player.track_idx," time=",race.player.race_time," kmh=",race.player.kmh())
	if job == "route":
		return
	RenderingServer.render_loop_enabled = true
	# Hold exactly the same race pose for the entire 12-frame measurement.
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	var warmup := 4
	for f in warmup:
		await RenderingServer.frame_post_draw
	var draws := 0.
	var tris := 0.
	var visible_draws := 0.
	var visible_tris := 0.
	var shadow_tris := 0.
	var view := get_viewport().get_viewport_rid()
	var wall_begin := Time.get_ticks_usec()
	for f in 12:
		await RenderingServer.frame_post_draw
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		tris += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		visible_draws += RenderingServer.viewport_get_render_info(view,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		visible_tris += RenderingServer.viewport_get_render_info(view,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		shadow_tris += RenderingServer.viewport_get_render_info(view,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW,RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	print("SOFTWARE_WALL_FPS ",course," ",q," ",label," ",12000000.0/maxf(float(Time.get_ticks_usec()-wall_begin),1.))
	var name := "%s-t%d-q%d-%s%s" % ["baseline" if is_baseline else "current",course,q,label,"-night" if is_night else ""]
	print("RENDER_METRIC ", name," draws=",draws/12.," primitives=",tris/12.," visible_draws=",visible_draws/12.," visible_triangles=",visible_tris/12.," shadow_triangles=",shadow_tris/12.," adapter=",RenderingServer.get_video_adapter_name()," view=",get_viewport().size)
	check(draws>0 and tris>0,"actual rendered frame stats")
	var img := get_viewport().get_texture().get_image()
	check(img != null and img.save_png(output.path_join(name+".png"))==OK,"captured "+name)
	get_tree().paused = false
	RenderingServer.render_loop_enabled = false
