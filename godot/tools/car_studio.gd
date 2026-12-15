extends SceneTree
## Geliştirici aracı (dışa aktarılmaz): arabaları nötr stüdyoda üç açıdan çeker.
## SHOT_DIR=... CARS=0,3,9 xvfb-run godot --rendering-method gl_compatibility --path godot --script res://tools/car_studio.gd

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var gs := root.get_node("GameState")
	gs.quality = int(OS.get_environment("SHOT_Q")) if OS.get_environment("SHOT_Q") != "" else 3
	var out := OS.get_environment("SHOT_DIR")
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.32, 0.34, 0.38)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.58, 0.64)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sky.sky_material = sm
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50), deg_to_rad(35), 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	world.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.2, 0.21, 0.23)
	fm.roughness = 0.6
	floor_mi.material_override = fm
	world.add_child(floor_mi)
	var cam := Camera3D.new()
	cam.fov = 32.0
	world.add_child(cam)
	cam.make_current()
	var ids := OS.get_environment("CARS").split(",") if OS.get_environment("CARS") != "" else PackedStringArray(["0"])
	for sid in ids:
		var car: Dictionary = CarCatalog.CARS[int(sid)]
		var holder := Node3D.new()
		world.add_child(holder)
		var vis := Node3D.new()
		vis.position.y = CarCatalog.wheel_r(car["body"]) - 0.29 - CarVisual.VISUAL_DROP + 0.0
		holder.add_child(vis)
		var body: Dictionary = car["body"]
		var col: Color = gs.PAINTS[int(sid) % gs.PAINTS.size()]["color"]
		CarVisual.build(vis, col, false, body, {"wing": body.get("wing", 0), "interior": true})
		var W: float = body.get("W", 1.0)
		var L: float = body.get("L", 1.0)
		for spec in [[0.93, 1.38], [-0.93, 1.38], [0.95, -1.33], [-0.95, -1.33]]:
			var w := Node3D.new()
			w.position = Vector3(spec[0] * W, CarCatalog.wheel_r(body), spec[1] * L)
			holder.add_child(w)
			CarVisual.build_wheel(w, CarCatalog.wheel_r(body), spec[0] > 0, Color(0.75, 0.77, 0.8), int(body.get("rim", 0)))
		var views := {"34f": Vector3(5.2, 1.5, 6.4), "side": Vector3(9.5, 0.9, 0.0), "34r": Vector3(-5.0, 1.8, -6.6)}
		for vn in views:
			cam.position = views[vn]
			cam.look_at(Vector3(0, 0.55, 0), Vector3.UP)
			for i in 6:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out + "/car%s_%s.png" % [sid, vn])
		holder.queue_free()
		await process_frame
	quit()
