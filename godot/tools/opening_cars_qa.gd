extends Node
## Real scene QA. `OPENING_SHOTS=/path godot --rendering-method gl_compatibility --path godot res://tools/opening_cars_qa.tscn`.
var failures: Array[String] = []
var n := 0
func check(ok: bool, label: String) -> void:
	n += 1
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures.append(label)
func _ready() -> void:
	call_deferred("_run")
func wait_frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
func _run() -> void:
	var q := clampi(int(OS.get_environment("OPENING_Q")),0,2)
	var out := OS.get_environment("OPENING_SHOTS")
	GameState.quality = q
	GameState.apply_quality(get_viewport())
	check(GameState.VERSION_CODE==106 and GameState.VERSION_NAME=="8.9.0", "version unchanged")
	check(GameState.car_id == CarCatalog.STARTER_ID, "fresh isolated install starts with Rubra VX")
	check(CarCatalog.CARS.size()==27, "22 previous + 5 new cars (27)")
	var ids := {}
	for spec: Dictionary in CarCatalog.CARS:
		ids[spec.id]=true
		check(GameState.owns(spec.id), "garage owns " + spec.id)
	check(ids.size()==27,"no duplicate IDs")
	var menu: Node = load("res://scenes/MainMenu.tscn").instantiate()
	add_child(menu)
	await wait_frames(5)
	for idx in CarCatalog.OPENING_IDS.size():
		var id: String = CarCatalog.OPENING_IDS[idx]
		GameState.car_id=id
		menu.call("_open_garage")
		await wait_frames(4)
		var selected_card = menu.get("_g_cards")[CarCatalog.index_of(id)][0]
		check(selected_card.get_child(1) is TextureRect and selected_card.get_child(1).texture != null, id+" actual small garage card image loaded")
		var first: Node = menu.get("_car_root").get_child(0)
		var model: Node = first.get_child(0).get_child(0)
		check(menu.call("_shown_car_id")==id and model.scene_file_path==CarVisual.model_path(CarCatalog.by_id(id).body), id+" real garage loads original GLB")
		var primary := model.find_child("Body",true,false) as MeshInstance3D
		check(primary != null and primary.mesh != null and primary.visible and primary.mesh.get_aabb().size.z>4, id+" visible complete body")
		if primary:
			check(primary.get_meta("opening_tier")==("Mid" if q==0 else "Near"), id+" quality selects real mesh tier")
		var count := 0
		for spec in CarCatalog.wheel_specs(CarCatalog.by_id(id).body):
			if first.get_child(count+1).get_child_count()>0:
				count+=1
		check(count==4,id+" four physical wheel positions")
		var near_ai := Node3D.new()
		add_child(near_ai)
		var pack: Dictionary = CarVisual.build(near_ai,Color.WHITE,false,CarCatalog.by_id(id).body,{"lod":true})
		var lod_mesh := near_ai.find_child("Body_Far",true,false) as MeshInstance3D
		check(lod_mesh!=null and lod_mesh.visibility_range_begin>0 and lod_mesh.visibility_range_end==0,id+" real distance LOD")
		check(pack.tail is StandardMaterial3D and pack.tail.emission_enabled,id+" shared emissive brake light material")
		near_ai.queue_free()
		if out != "":
			menu.set("_drag_yaw",[0.34,0.43,0.76,1.00,1.09][idx])
			menu.set("_idle_t",0.0)
			await wait_frames(6)
			await RenderingServer.frame_post_draw
			var pic := get_viewport().get_texture().get_image()
			var err := pic.save_jpg(out+"/"+id+".jpg",0.78)
			check(err==OK,id+" actual garage render saved")
	menu.queue_free()
	await wait_frames(3)
	if out != "":
		# Render job captures actual garage only; headless normal-scene tests below cover race players.
		print("OPENING_CHECK quality=%d checks=%d failures=%d" % [q,n,failures.size()])
		get_tree().quit(0 if failures.is_empty() else 1)
		return
	# All five route through RaceCar constructor via actual race scene and four real wheels.
	for id: String in CarCatalog.OPENING_IDS:
		GameState.car_id=id
		GameState.track_id=0
		GameState.mode=GameState.MODE_RACE
		GameState.rivals=1
		GameState.career_event=-1
		var race: Node=load("res://scenes/Race.tscn").instantiate()
		race.skip_intro=true
		add_child(race)
		await wait_frames(3)
		var player: Node=race.get("player")
		check(player!=null and player.car_spec.id==id and player.wheels.size()==4 and player.visual.model,id+" actual race player and physical wheels")
		if player:
			check(player.hood_eye().is_finite(),id+" hood camera remains valid")
		race.queue_free()
		await wait_frames(4)
	print("OPENING_CHECK quality=%d checks=%d failures=%d" % [q,n,failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)
