extends SceneTree
## Geliştirici aracı (dışa aktarılmaz): araçların stüdyo resmi (<id>.jpg 1152x648) ve saydam küçük görseli (<id>.png). CEKIM=klasör ARABA=id,id

func _initialize() -> void:
	call_deferred("_run")

func _arac(ana: Node3D, car: Dictionary, renk: Color, jant: Color) -> void:
	var body: Dictionary = car["body"]
	var r := CarCatalog.wheel_r(body)
	var vis := Node3D.new()
	vis.position.y = r - 0.29
	ana.add_child(vis)
	CarVisual.build(vis, renk, false, body, {"wing": body.get("wing", 0), "interior": true})
	for spec in CarCatalog.wheel_specs(body):
		var w := Node3D.new()
		w.position = Vector3(spec[0] * float(body.get("W", 1.0)), r, spec[1])
		ana.add_child(w)
		CarVisual.build_wheel(w, r, spec[0] > 0, jant, int(body.get("rim", 0)), body)

func _run() -> void:
	var out := OS.get_environment("CEKIM")
	var gs := root.get_node("GameState")
	gs.quality = 2
	gs.set_process(false)
	root.msaa_3d = Viewport.MSAA_DISABLED
	root.size = Vector2i(2304, 1296)
	var d := Node3D.new()
	root.add_child(d)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.053, 0.062)
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.053, 0.062)
	env.fog_density = 0.045
	env.sky = FX.studyo_gok()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.3
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
	var we := WorldEnvironment.new()
	we.environment = env
	d.add_child(we)
	for k: Array in [[-48.0, 28.0, 1.5, Color(1.0, 0.97, 0.93)], [-22.0, -125.0, 1.1, Color(0.65, 0.78, 1.0)], [-18.0, 100.0, 0.7, Color(1.0, 0.6, 0.45)]]:
		var l := DirectionalLight3D.new()
		l.rotation = Vector3(deg_to_rad(k[0]), deg_to_rad(k[1]), 0)
		l.light_energy = k[2]
		l.light_color = k[3]
		l.shadow_enabled = k[2] > 1.4
		d.add_child(l)
	var zemin := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	zemin.mesh = pm
	var zm := StandardMaterial3D.new()
	zm.albedo_color = Color(0.045, 0.048, 0.055, 0.80)
	zm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zm.roughness = 0.35
	zemin.material_override = zm
	d.add_child(zemin)
	var cam := Camera3D.new()
	cam.fov = 24.0
	d.add_child(cam)
	cam.make_current()
	var idler := OS.get_environment("ARABA").split(",", false)
	if idler.is_empty():  # boşsa bütün araçlar
		for c: Dictionary in CarCatalog.CARS:
			idler.append(str(c["id"]))
	for id in idler:
		var car := CarCatalog.by_id(id)
		var st: Dictionary = gs.style_for(id)
		var tut := Node3D.new()
		d.add_child(tut)
		_arac(tut, car, st["paint"], st["rim"])
		var ayna := Node3D.new()
		ayna.scale = Vector3(1, -1, 1)
		tut.add_child(ayna)
		_arac(ayna, car, st["paint"], st["rim"])
		var L := float(car["body"]["L"])
		var boy := maxf(float(car["body"].get("H", 1.0)), 0.95)
		for aci: Array in [["", 34.0], ["_arka", 214.0]]:
			var a := deg_to_rad(aci[1])
			var uz := 8.7 * maxf(L, 0.98) + (0.9 if boy > 1.2 else 0.0)
			cam.position = Vector3(-sin(a) * uz, 1.15 + boy * 0.45, cos(a) * uz)
			cam.look_at(Vector3(0, 0.40 * boy + 0.02, 0), Vector3.UP)
			root.transparent_bg = false
			zemin.visible = true
			ayna.visible = true
			for i in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.resize(1152, 648, Image.INTERPOLATE_LANCZOS)
			im.save_jpg("%s/%s%s.jpg" % [out, id, aci[0]], 0.93)
		var a2 := deg_to_rad(36.0)
		cam.position = Vector3(-sin(a2) * 12.0 * maxf(L, 1.0), 2.5, cos(a2) * 12.0 * maxf(L, 1.0))
		cam.look_at(Vector3(0, 0.6 * boy, 0), Vector3.UP)
		zemin.visible = false
		ayna.visible = false
		env.background_mode = Environment.BG_CLEAR_COLOR
		root.transparent_bg = true
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var t := root.get_texture().get_image()
		var used := t.get_used_rect().grow(6).intersection(Rect2i(Vector2i.ZERO, t.get_size()))
		t = t.get_region(used)
		t.resize(440, int(440.0 * used.size.y / used.size.x), Image.INTERPOLATE_LANCZOS)
		t.save_png("%s/%s.png" % [out, id])
		env.background_mode = Environment.BG_COLOR
		root.transparent_bg = false
		print("RESIM ", id)
		tut.queue_free()
		await process_frame
	quit()
