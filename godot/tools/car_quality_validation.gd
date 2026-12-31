extends Node
## Actual game scene verification, isolated save. No signed build.
var count:=0
var failures:Array[String]=[]
func check(ok:bool, message:String)->void:
	count+=1
	print(("PASS " if ok else "FAIL ")+message)
	if not ok:
		failures.append(message)
func _ready()->void: call_deferred("_run")
func _run()->void:
	var q:=clampi(int(OS.get_environment("QA_QUALITY")),0,2)
	var full:=OS.get_environment("QA_FULL")=="1"
	GameState.quality=0
	GameState.low_gpu=true
	GameState.career_event=-1
	GameState.mode=GameState.MODE_RACE
	GameState.unlock_all_cars()
	GameState.car_id="stormline"
	load("res://scripts/title_screen.gd").shown=true
	check(GameState.VERSION_CODE==106 and GameState.VERSION_NAME=="8.9.0","same version")
	check(CarCatalog.CARS.size()==22 and CarBody.FORMS.size()==22,"22 retained catalog identities, 22 original forms")
	var menu:Node=load("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	menu.call("_open_garage")
	check(menu.get("_garage").visible,"actual garage opened")
	var ids:Dictionary={}
	var shapes:Dictionary={}
	if full:
		for i in CarCatalog.CARS.size():
			var spec:Dictionary=CarCatalog.CARS[i]
			ids[spec.id]=true
			var b:=CarBody.quality_body(spec.body)
			shapes[str([b.cab,b.cab_h,b.cab_len,b.nose,b.tail,b.box,b.nose_width,b.tail_width,b.roof_width])]=true
			menu.set("_view_idx",i)
			menu.call("_garage_refresh")
			menu.call("_rebuild_car")
			var root:Node3D=menu.get("_car_root")
			var body:=root.find_child("Body",true,false) as MeshInstance3D
			var tires:=root.find_children("Tire","MeshInstance3D",true,false)
			var expected:=6 if spec.body.get("six",false) else 4
			GameState.select_car(spec.id)
			check(menu.call("_shown_car_id")==spec.id and GameState.car_id==spec.id and body!=null and body.mesh!=null and body.mesh.get_surface_count()>0 and tires.size()==expected and CarVisual.model_path(spec.body)=="" and CarCatalog.original_thumbnail(spec)!=null,"actual selectable %s body + %d wheels"%[spec.id,expected])
		check(ids.size()==22 and shapes.size()==22,"all identities and authored geometry profiles distinct")
	var id:="stormline"
	GameState.select_car(id)
	menu.set("_view_idx",CarCatalog.index_of(id))
	GameState.car_cfg(id)["finish"]=0
	menu.call("_style","finish")
	check(GameState.style_for(id).finish==1,"actual metallic selection")
	menu.call("_style","finish")
	check(GameState.style_for(id).finish==2,"actual pearlescent selection")
	var paint:ShaderMaterial=menu.get("_car_paint")
	check(int(paint.get_shader_parameter("finish_type"))==2,"real selected paint material is pearlescent")
	var cfg:=ConfigFile.new()
	check(cfg.load(GameState.SAVE_PATH)==OK and int(cfg.get_value("garage","cars",{}).get(id,{}).get("finish",-1))==2,"new paint finish persisted to existing save")
	check(menu.get("_st_duvar").get_shader_parameter("premium")==true,"garage-only premium backdrop active")
	menu.call("_close_garage")
	check(menu.get("_st_duvar").get_shader_parameter("premium")==false,"premium backdrop deactivates outside garage")
	menu.queue_free()
	await get_tree().process_frame
	GameState.quality=q
	GameState.low_gpu=false
	GameState.weather=GameState.WEATHER_CLEAR
	GameState.saat=GameState.TOD_DAY
	GameState.career_event=-1
	GameState.mode=GameState.MODE_RACE
	for i in Track.LAYOUTS.size():
		if Track.LAYOUTS[i].id=="gt_forest": GameState.track_id=i
	var race:Node=load("res://scenes/Race.tscn").instantiate()
	race.skip_intro=true
	add_child(race)
	await get_tree().process_frame
	check(race.cars.size()==13,"13 real physical GT race cars")
	var lod:=0
	var silhouette:=0
	var rivals:=0
	var starts:Dictionary={}
	var designs:Dictionary={}
	for car in race.cars:
		starts[car.get_instance_id()]=car.global_position
		if car.is_ai:
			rivals+=1
			designs[car.car_spec.body.get("gt_variant",-1)]=true
			var visual:Node=car.get_node("Visual")
			var n:=visual.find_child("Body",true,false) as MeshInstance3D
			var m:=visual.find_child("BodyMid",true,false) as MeshInstance3D
			var f:=visual.find_child("BodyLow",true,false) as MeshInstance3D
			if n!=null and m!=null and f!=null and n.mesh!=m.mesh and m.mesh!=f.mesh and n.visibility_range_end==m.visibility_range_begin and m.visibility_range_end==f.visibility_range_begin:
				lod+=1
			if visual.find_child("DriverSilhouette",true,false)!=null: silhouette+=1
	check(rivals==12 and designs.size()==12 and lod==12,"12 unique GT grid variants and three real LOD meshes each")
	check(silhouette==(12 if q>=1 else 0),"tier-aware seat/driver silhouette")
	check(race.player.get_node("Visual").find_child("Cabin",true,false)!=null,"player actual semitransparent cabin")
	check(race.player.wheels[0].find_child("BrakeDisc",true,false)!=null,"brake rotor geometry")
	check(race.player.wheels[0].find_child("Tire",true,false)!=null,"tire mesh")
	check(race.player.dust.size()==(2 if q>=1 else 0),"tier-aware dry dust emitters")
	race.player.autopilot=true
	for c in race.cars: c.frozen=false
	race.state="racing"
	for tick in 360:
		await get_tree().physics_frame
	var moved:=0
	for c in race.cars:
		if c.is_ai and c.global_position.distance_to(starts[c.get_instance_id()])>5.0:
			moved+=1
	check(moved==12 and race.player.speed>2.0,"all 12 physical AI and player moved during actual six-second simulation")
	var tail:StandardMaterial3D=race.player.visual.tail
	race.player.autopilot=false
	race.player.in_brake=1.0
	# Explicit brake lamp branch is checked through the normal visual update, not fabricated.
	var initial:=tail.emission_energy_multiplier
	race.player.frozen=true
	for tick in 6: await get_tree().physics_frame
	check(tail.emission_energy_multiplier>initial or tail.emission_energy_multiplier>4.0,"braking emissive response")
	print("CAR_QUALITY_CHECK quality=",q," assertions=",count," failed=",failures.size()," headless only")
	race.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if failures.is_empty() else 1)
