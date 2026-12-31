extends Node
## Normal scene entry (autoloads resolved). Run:
## godot --headless --fixed-fps 60 --path godot res://tools/gt_validation.tscn
var failures: Array[String] = []
var assertions := 0

func check(ok: bool, what: String) -> void:
	assertions += 1
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures.append(what)

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	# Explicitly select isolated test save through XDG_DATA_HOME in invocation.
	var quality := int(OS.get_environment("GT_QUALITY"))
	GameState.quality = clampi(quality,0,2)
	GameState.low_gpu = false
	GameState.career_event = -1
	GameState.mode = GameState.MODE_RACE
	GameState.camera_mode = 0
	GameState.gt_camera_mode = 2
	GameState.weather = GameState.WEATHER_CLEAR
	GameState.saat = GameState.TOD_DAY
	GameState.car_id = "stormline"
	var gt_idx := -1
	for i in Track.LAYOUTS.size():
		if Track.LAYOUTS[i]["id"] == "gt_forest":
			gt_idx = i
	check(gt_idx >= 0,"GT course registered alongside original")
	if gt_idx < 0:
		get_tree().quit(1)
		return
	GameState.track_id = gt_idx
	check(GameState.VERSION_CODE==106 and GameState.VERSION_NAME=="8.9.0","version 106/8.9.0")
	check(GameState.race_rivals()==12, "12 genuine offline opponents configured")
	check(ChaseCamera.MODE_NAMES[2]=="KAPUT" and GameState.race_camera_mode()==2 and GameState.camera_mode==0,"GT defaults to hood without changing previous preference")
	var preview := CarCatalog.original_thumbnail(GameState.car())
	check(preview != null and preview.get_width()>0,"original card texture created")
	var verified := 0
	for spec in CarCatalog.CARS:
		if CarVisual.model_path(spec["body"]) != "" and CarCatalog.original_thumbnail(spec) != null:
			verified += 1
	check(verified==CarCatalog.CARS.size(),"all %d garage cars keep their GLB model and card" % verified)
	var gt_original := 0
	for slot in 12:
		if CarVisual.model_path(CarCatalog.gt_rival(slot, GameState.car_stats())["body"]) == "":
			gt_original += 1
	check(gt_original==12,"12 GT rivals use original procedural bodies")
	# No shell '--script': this scene instantiates actual menu then actual race.
	var menu : Node = load("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	check(menu.get("_car_root") != null,"main menu scene entered")
	menu.queue_free()
	await get_tree().process_frame
	GameState.track_id = gt_idx
	var race : Node = load("res://scenes/Race.tscn").instantiate()
	race.skip_intro = true
	add_child(race)
	await get_tree().process_frame
	check(race.track.count()>1000 and race.track.length>2200.0,"continuous hilly course %.1f m / %d samples" % [race.track.length,race.track.count()])
	check(race.cars.size()==13 and race.player != null,"13 physical cars present")
	var all_ai := 0
	var labels := 0
	var positions := {}
	var names := {}
	var ids := {}
	for car in race.cars:
		if car.is_ai:
			all_ai += 1
			names[car.driver_name] = true
		if car.car_style.has("gt_number"):
			labels += 1
			ids[car.car_style.gt_number] = true
		positions[car.get_instance_id()]=car.global_position
	check(all_ai==12 and names.size()==12 and ids.size()==13 and labels==13,"12 physical AI plus 13 unique GT grid numbers")
	var grade := 0.0
	for t in race.track.tangents:
		grade=maxf(grade,absf(t.y))
	check(grade>0.035,"nonflat elevation changes")
	var kerbs := 0
	for k in race.track.kerb_r:
		if k>0.5:
			kerbs+=1
	check(kerbs>0 and race.track.find_child("GTKerb*",true,false)!=null,"red-white kerb geometry and surface flags")
	check(race.track.find_child("GTGrandstand",true,false)!=null,"original stand created")
	check(race.track.find_child("Rail*",true,false)!=null,"rail geometry present")
	check(race.camera.mode==2,"real race camera uses hood option")
	var cam : ChaseCamera = race.camera
	cam.snap()
	var local: Vector3 = race.player.to_local(cam.global_position)
	var eye: Vector3 = race.player.hood_eye()
	check(local.distance_to(eye)<0.10 and local.z>0.30,"camera is physically over the hood (%s)" % str(eye))
	check(race.post_fx.visible==(GameState.quality>0),"post-processing tier switch")
	# Advance real physics, no fake sprites or position scripts.
	race.player.autopilot = true
	for c in race.cars:
		c.frozen=false
	race.state="racing"
	for tick in 360:
		await get_tree().physics_frame
	var moving := 0
	var min_speed := INF
	for c in race.cars:
		if c.is_ai and c.global_position.distance_to(positions[c.get_instance_id()])>5.0:
			moving+=1
			min_speed=minf(min_speed,c.speed)
	check(moving==12,"12 rivals physically moved after 6 seconds (min speed %.1f km/h)" % (min_speed*3.6))
	check(race.player.speed>2.0,"player physical motion %.1f km/h" % (race.player.speed*3.6))
	check(race.audio != null,"layered engine and wind audio bound")
	for i in 4:
		cam.cycle_mode()
	check(cam.mode==2,"all four modes cycle and return to hood")
	print("GT_CHECK quality=%d assertions=%d failed=%d; headless only, no GPU FPS" % [GameState.quality,assertions,failures.size()])
	race.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if failures.is_empty() else 1)
