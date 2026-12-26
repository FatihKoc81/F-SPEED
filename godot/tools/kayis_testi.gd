extends SceneTree
## Geliştirici aracı: düz zeminde kayma ölçümü. Hazır girdilerle (gaz, frene dokunma, DRİFT, ters kırma) açı, çizgi, toparlanma.
## ARABA=stormline,bozkir godot --headless --fixed-fps 60 --path godot --script res://tools/kayis_testi.gd

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	load("res://scripts/title_screen.gd").shown = true
	var gs := root.get_node("GameState")
	gs.set_process(false)
	gs.quality = 0
	var arabalar := OS.get_environment("ARABA") if OS.get_environment("ARABA") != "" else "stormline,bozkir"
	for ar in arabalar.split(","):
		gs.track_id = 3
		gs.career_event = -1
		gs.car_id = ar
		var race: Node = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
		race.set("skip_intro", true)
		root.add_child(race)
		current_scene = race
		await process_frame
		race.set_process(false)
		race.set_physics_process(false)
		var p = race.get("player")
		for c in race.find_children("*", "VehicleBody3D", true, false):
			if c != p:
				c.process_mode = Node.PROCESS_MODE_DISABLED
		var zemin := StaticBody3D.new()
		var sek := CollisionShape3D.new()
		var kutu := BoxShape3D.new()
		kutu.size = Vector3(9000, 2, 9000)
		sek.shape = kutu
		zemin.add_child(sek)
		race.add_child(zemin)
		zemin.global_position = Vector3(0, 899, 0)
		p.set("sinav", true)
		p.frozen = false
		for kad in [0, 1, 2]:
			gs.kayma = kad
			for sen in (["gaz", "fren"] if kad != 1 else ["gaz", "gazaz", "fren", "frenaz", "drift", "ters"]):
				for v0 in ([200] if kad != 1 else [110, 200, 300]):
					await _dene(p, ar, sen, float(v0) / 3.6, kad)
		gs.kayma = 1
		race.queue_free()
		await process_frame
		await process_frame
	quit()

func _dene(p, ar: String, sen: String, v0: float, kad: int) -> void:
	p.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 900.6, -3500))
	p.linear_velocity = Vector3(0, 0, v0)
	p.angular_velocity = Vector3.ZERO
	p.steer_angle = 0.0
	p.kay_mod = 0
	p.kay_hedef = 0.0
	p.kay_w = 0.0
	p.nitro = 0.0
	var enb := 0.0
	var enb_t := 0.0
	var toplan := -1.0
	var satir := ""
	var yon0 := 0.0
	var enspin := 0.0
	var ivme := 0.0
	var onceki := 0.0
	for i in 390:
		var t := i / 60.0 - 0.5
		p.in_throttle = 0.6 if t < 0.0 else 1.0
		p.in_brake = 0.0
		p.in_handbrake = false
		var s := 0.0
		if t >= 0.0 and t < 3.0:
			s = minf(t / 0.2, 1.0) * (0.55 if sen in ["gazaz", "frenaz"] else 1.0)
		if sen == "ters" and t >= 1.8 and t < 3.6:
			s = -1.0
		if sen in ["fren", "frenaz", "ters"] and t >= 0.35 and t < 0.75:
			p.in_brake = 1.0
			p.in_throttle = 0.0
		if sen == "drift" and t >= 0.3 and t < 0.9:
			p.in_handbrake = true
		p.in_steer = s
		await physics_frame
		var ac: float = rad_to_deg(atan2(-p.lateral_speed, maxf(absf(p.forward_speed), 1.0)))  # + = burun sola, - = sağa
		var kay := -ac
		var yon: float = rad_to_deg(atan2(-p.linear_velocity.x, p.linear_velocity.z))  # + = sağa dönüş
		if t > 0.0:
			var om := wrapf(yon - onceki, -180.0, 180.0) * 60.0
			ivme = lerpf(ivme, deg_to_rad(om) * p.speed, 0.1)
		onceki = yon
		if absf(kay) > enb and t < 3.0:
			enb = absf(kay)
			enb_t = t
		enspin = maxf(enspin, absf(kay))
		if t > 3.0 and toplan < 0.0 and absf(kay) < 2.0 and sen != "ters":
			toplan = t - 3.0
		if i % 20 == 10 and t > -0.1:
			satir += " %.1f:%d/%.0f°/%.0f°/%.0f" % [t, int(p.speed * 3.6), kay, yon, ivme]
	print("KAYIS %s kad=%d %s v0=%d enb=%.1f° t=%.1f toplanma=%.2f sn en_büyük=%.1f° dik=%.2f |%s" % [ar, kad, sen, int(v0 * 3.6), enb, enb_t, toplan, enspin, p.global_transform.basis.y.y, satir])
