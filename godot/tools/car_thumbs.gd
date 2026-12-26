extends SceneTree
## Geliştirici aracı (dışa aktarılmaz): garaj şeridi için araç küçük görselleri (saydam PNG) üretir.
## xvfb-run godot --rendering-method gl_compatibility --path godot --script res://tools/car_thumbs.gd
## Çıktı: res://assets/ui/cars/<id>.png (araç gövdesi değişince yeniden çalıştır).

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(640, 360)
	root.transparent_bg = true
	var gs := root.get_node("GameState")
	gs.quality = 3
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	var sky := Sky.new()
	sky.sky_material = FX.sky_material(FX.TOD_DUSK)
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-40), deg_to_rad(-30), 0)
	key.light_energy = 1.1
	world.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation = Vector3(deg_to_rad(-15), deg_to_rad(150), 0)
	rim.light_color = Color(1.0, 0.5, 0.35)
	rim.light_energy = 0.8
	world.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 26.0
	world.add_child(cam)
	cam.make_current()
	cam.position = Vector3(-6.2, 2.4, 8.4)
	cam.look_at(Vector3(0, 0.55, 0), Vector3.UP)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/ui/cars"))
	var only := OS.get_environment("THUMB_IDS").split(",", false)  # 7.8: yalnız bu araçlar (boşsa hepsi)
	for car in CarCatalog.CARS:
		if not only.is_empty() and not only.has(str(car["id"])):
			continue
		var holder := Node3D.new()
		world.add_child(holder)
		var vis := Node3D.new()
		vis.position.y = CarCatalog.wheel_r(car["body"]) - 0.29
		holder.add_child(vis)
		var body: Dictionary = car["body"]
		var style: Dictionary = gs.style_for(car["id"])
		CarVisual.build(vis, style["paint"], false, body, {"wing": body.get("wing", 0)})
		for spec in CarCatalog.wheel_specs(body):
			var w := Node3D.new()
			w.position = Vector3(spec[0] * float(body.get("W", 1.0)), CarCatalog.wheel_r(body), spec[1])
			holder.add_child(w)
			CarVisual.build_wheel(w, CarCatalog.wheel_r(body), spec[0] > 0, style["rim"], int(body.get("rim", 0)), body)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var used := img.get_used_rect().grow(6).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		img.get_region(used).save_png("res://assets/ui/cars/%s.png" % car["id"])
		holder.queue_free()
		await process_frame
	quit()
