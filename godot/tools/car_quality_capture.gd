extends Node
var output: String
func _ready()->void: call_deferred("_run")
func _shot(name:String)->void:
	RenderingServer.render_loop_enabled=true
	for frame in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	if img==null or img.is_empty():
		push_error("Empty render: "+name)
		get_tree().quit(1)
		return
	var path:=output+"/"+name+".jpg"
	if img.save_jpg(path,.78)!=OK:
		push_error("Could not write "+path)
		get_tree().quit(1)
		return
	print("GENUINE_CAPTURE ",name," ",img.get_width(),"x",img.get_height())
func _run()->void:
	output=OS.get_environment("QA_SHOTS")
	get_tree().root.size=Vector2i(1200,540)
	GameState.set_process(false)
	GameState.quality=1
	GameState.low_gpu=false
	GameState.career_event=-1
	GameState.mode=GameState.MODE_RACE
	GameState.car_id="stormline"
	GameState.car_cfg("stormline")["paint"]=0
	GameState.car_cfg("stormline")["wing"]=2
	load("res://scripts/title_screen.gd").shown=true
	if OS.get_environment("QA_SCENE")=="garage":
		await _garage()
		get_tree().quit(0)
		return
	await _race()
	get_tree().quit(0)
func _garage()->void:
	var menu:Node=load("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	menu.get("_home_hits")[0].pressed.emit()
	await get_tree().process_frame
	assert(not menu.get("_home").visible and menu.get("_garage").visible)
	menu.set("_view_idx",CarCatalog.index_of("stormline"))
	menu.call("_garage_refresh")
	menu.call("_rebuild_car")
	menu.call("_place_camera")
	menu.set_process(false)
	menu.get("_car_root").rotation.y=-0.68
	await _shot("garage")
func _race()->void:
	RenderingServer.render_loop_enabled=false
	GameState.mode=GameState.MODE_RACE
	GameState.career_event=-1
	GameState.saat=GameState.TOD_DAY
	GameState.weather=GameState.WEATHER_CLEAR
	GameState.gt_camera_mode=0
	GameState.camera_mode=0
	for i in Track.LAYOUTS.size():
		if Track.LAYOUTS[i].id=="gt_forest":
			GameState.track_id=i
	var race:Node=load("res://scenes/Race.tscn").instantiate()
	race.skip_intro=true
	add_child(race)
	await get_tree().process_frame
	race.player.autopilot=true
	for c in race.cars: c.frozen=false
	race.state="racing"
	RenderingServer.render_loop_enabled=false
	for tick in 30:
		await get_tree().physics_frame
	await _shot("race")
	print("RENDERER ",RenderingServer.get_current_rendering_method()," ",RenderingServer.get_video_adapter_name())
	print("RACE speed ",race.player.speed," cars ",race.cars.size())
	get_tree().quit(0)
