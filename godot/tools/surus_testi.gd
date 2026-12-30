extends SceneTree
## Geliştirici aracı (8.9): sürüş dinamiği ölçümü, düz kuru zemin. Hızlanma, fren mesafesi, yanal ivme, direksiyon tepkisi,
## kayışa giriş/açı/çıkış, gövde yatması. ARABA=stormline,kaya godot --headless --fixed-fps 60 --path godot --script res://tools/surus_testi.gd
var p
var yer: StaticBody3D

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	load("res://scripts/title_screen.gd").shown = true
	var gs := root.get_node("GameState")
	gs.set_process(false)
	gs.quality = 0
	gs.kayma = 1
	var ids: Array = []
	if OS.get_environment("ARABA") != "":
		ids = Array(OS.get_environment("ARABA").split(","))
	else:
		for c in CarCatalog.CARS:
			ids.append(c["id"])
	for ar: String in ids:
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
		p = race.get("player")
		for c in race.find_children("*", "VehicleBody3D", true, false):
			if c != p:
				c.process_mode = Node.PROCESS_MODE_DISABLED
		yer = StaticBody3D.new()
		var sek := CollisionShape3D.new()
		var kutu := BoxShape3D.new()
		kutu.size = Vector3(9000, 2, 9000)
		sek.shape = kutu
		yer.add_child(sek)
		race.add_child(yer)
		yer.global_position = Vector3(0, 899, 0)
		p.set("sinav", true)
		p.frozen = false
		var o := {}
		await _hizlan(o)
		await _fren(o)
		for v: float in [100.0, 200.0]:
			await _viraj(o, v)
		await _tepki(o)
		await _kay(o, "gaz", 1.0, false)
		await _kay(o, "yarim", 0.5, false)
		await _kay(o, "fren", 0.6, true)
		print("SURUS %s | 0-100=%.2f 0-200=%.1f | fren100=%.1f fren200=%.0f m | yanal100=%.2f yanal200=%.2f g (%.0f, %.0f km/s) | tepki=%.2f sn | kay gaz=%.0f° yarim=%.0f° fren=%.0f° giris=%.2f cikis=%.2f sn | yatma=%.1f° dalma=%.1f°" % [ar, o.y100, o.y200, o.f100, o.f200, o.g100, o.g200, o.h100, o.h200, o.tepki, o.gaz, o.yarim, o.fren, o.giris, o.cikis, o.yatma, o.dalma])
		race.queue_free()
		await process_frame
		await process_frame
	quit()

func _bas(v: float) -> void:
	p.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 900.6, -3800))
	p.linear_velocity = Vector3(0, 0, v)
	p.angular_velocity = Vector3.ZERO
	p.steer_angle = 0.0
	p.kay_mod = 0
	p.kay_hedef = 0.0
	p.kay_w = 0.0
	p.nitro = 0.0
	p.in_steer = 0.0
	p.in_brake = 0.0
	p.in_throttle = 0.0
	p.in_handbrake = false
	p.in_nitro = false
	for i in 50:
		p.linear_velocity = Vector3(0, minf(p.linear_velocity.y, 0.5), v)
		p.nitro = 0.0
		await physics_frame

func _hizlan(o: Dictionary) -> void:
	await _bas(0.0)
	o.y100 = 99.0
	o.y200 = 99.0
	p.in_throttle = 1.0
	for i in 60 * 45:
		p.nitro = 0.0
		await physics_frame
		if p.speed >= 27.778 and o.y100 > 98.0:
			o.y100 = (i + 1) / 60.0
		if p.speed >= 55.556:
			o.y200 = (i + 1) / 60.0
			break

func _fren(o: Dictionary) -> void:
	o.dalma = 0.0
	for v: float in [100.0, 200.0]:
		await _bas(v / 3.6)
		var z0: float = p.global_position.z
		p.in_brake = 1.0
		for i in 60 * 12:
			await physics_frame
			o.dalma = maxf(o.dalma, rad_to_deg(absf(p._vis.rotation.x) + absf(asin(clampf(p.global_transform.basis.z.y, -1, 1)))))
			if p.speed < 0.6:
				break
		o["f%d" % int(v)] = p.global_position.z - z0

func _viraj(o: Dictionary, v: float) -> void:
	await _bas(v / 3.6)
	# Yanal ivme = hız x hız yönünün dönme hızı (tek karelik ivme farkı titreşimi de sayıp şişiriyordu)
	var enb := 0.0
	var donus := 0.0
	var hiz := 0.0
	var n := 0
	var onceki := Vector3(0, 0, 1)
	for i in 60 * 4:
		p.in_steer = minf(i / 12.0, 1.0)
		p.in_throttle = 1.0 if p.speed * 3.6 < v else 0.0
		p.nitro = 0.0
		await physics_frame
		var yon := Vector3(p.linear_velocity.x, 0.0, p.linear_velocity.z).normalized()
		if i > 60 and i < 200:
			donus += onceki.signed_angle_to(yon, Vector3.UP)
			hiz += p.speed
			n += 1
		onceki = yon
		if v < 150.0:
			enb = maxf(enb, rad_to_deg(absf(p._vis.rotation.z)))
	o["g%d" % int(v)] = absf(donus) * 60.0 / maxf(n, 1) * hiz / maxf(n, 1) / 9.81
	o["h%d" % int(v)] = hiz / maxf(n, 1) * 3.6
	if v < 150.0:
		o.yatma = enb

func _tepki(o: Dictionary) -> void:
	await _bas(100.0 / 3.6)
	var dizi: Array[float] = []
	for i in 90:
		p.in_steer = 0.6
		p.in_throttle = 0.4
		await physics_frame
		dizi.append(absf(p.angular_velocity.y))
	var son := 0.0
	for i in range(60, 90):
		son += dizi[i] / 30.0
	o.tepki = 9.0
	for i in 90:
		if dizi[i] >= son * 0.8:
			o.tepki = (i + 1) / 60.0
			break

func _kay(o: Dictionary, ad: String, s: float, fren: bool) -> void:
	await _bas(140.0 / 3.6)
	var enb := 0.0
	var gir := 9.0
	var cik := 9.0
	for i in 60 * 5:
		var t := i / 60.0
		p.in_steer = minf(t / 0.2, 1.0) * s if t < 3.0 else 0.0
		p.in_throttle = 1.0
		p.in_brake = 0.0
		p.nitro = 0.0
		if fren and t >= 0.3 and t < 0.6:
			p.in_brake = 1.0
			p.in_throttle = 0.0
		await physics_frame
		var aci := rad_to_deg(absf(atan2(p.lateral_speed, maxf(absf(p.forward_speed), 1.0))))
		if t < 3.0:
			enb = maxf(enb, aci)
			if aci > 8.0 and gir > 8.0:
				gir = t - (0.3 if fren else 0.0)
		elif aci < 2.0 and cik > 8.0:
			cik = t - 3.0
	o[ad] = enb
	if fren:
		o.giris = gir
		o.cikis = cik
