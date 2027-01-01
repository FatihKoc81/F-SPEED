extends Node
## Real VehicleBody3D on an isolated flat pad, 60 Hz. No velocity writes after launch.
var road: Track
var errors := 0

func _ready() -> void:
	call_deferred("_run")

func _check(ok: bool, name: String) -> void:
	if not ok:
		errors += 1
	print("PROBE ", name, " ", "PASS" if ok else "FAIL")

func _run() -> void:
	GameState.quality = 0
	GameState.kayma = 1
	GameState.career_event = -1
	road = Track.new()
	add_child(road)
	road._compute_samples()
	road._compute_speeds()
	var ground := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1400, 2, 1400)
	floor_shape.shape = box
	ground.add_child(floor_shape)
	ground.position.y = -1
	add_child(ground)
	var dry := await _case("dry", 1.0)
	var wet := await _case("wet", 1.0)
	var snow := await _case("snow", 1.0)
	var ice := await _case("ice", 1.0)
	var mild := await _case("modulated", 0.49)
	var counter := await _case("counter", 1.0)
	var awd := await _case("awd", 1.0)
	var manual := await _case("manual", 1.0)
	var lock := await _case("manual_lock", 1.0)
	var flick := await _case("flick", 0.0)
	var transfer := await _case("transfer", 0.65)
	var power := await _case("power", 1.0)
	_check(dry.x > 12.0 and dry.x < 55.0 and dry.y < 4.0, "lift recovery")
	_check(dry.x > mild.x + 3.0 and counter.x + 4.0 < dry.x, "throttle and opposite lock")
	_check(awd.x < dry.x and power.z > 9.0, "power oversteer and drivetrain")
	_check(dry.w > wet.w and wet.w > snow.w and snow.w > ice.w, "four distinct tire limits")
	_check(manual.z > 10.0 and absf(manual.x - dry.x) > 0.1 and lock.z < manual.z, "assistance switch")
	_check(flick.z > 8.0 and transfer.z > 8.0, "flick and pedal transfer")
	print("SLIDE_MATRIX failed=", errors)
	get_tree().quit(1 if errors else 0)

func _case(kind: String, throttle: float) -> Vector4:
	GameState.drift_assist = not kind.begins_with("manual")
	GameState.weather = GameState.WEATHER_RAIN if kind == "wet" else GameState.WEATHER_CLEAR
	road.layout = Track.LAYOUTS[10] if kind in ["snow", "ice"] else Track.LAYOUTS[11]
	road.ice_start = 0
	road.ice_end = road.count() if kind == "ice" else 0
	var p := RaceCar.new()
	var car := CarCatalog.by_id("meridian").duplicate(true)
	car["awd"] = kind == "awd"
	p.setup(road, Color.RED, false, "QA", car, car["stats"])
	p.sinav = true
	add_child(p)
	p.position = Vector3(0, 0.55, -250)
	p.frozen = false
	p.linear_velocity = Vector3.BACK * 30.0
	var peak := 0.0
	var held := 0.0
	var grip := 0.0
	for i in 236:
		var handle := kind not in ["flick","power","transfer"]
		p.in_handbrake = handle and i >= 35 and i < 53
		p.in_brake = 1.0 if kind == "transfer" and i >= 42 and i < 57 else 0.0
		p.in_throttle = throttle if i >= 35 and i < 124 and p.in_brake == 0.0 else 0.0
		var wheel := 0.73 if handle else (1.0 if kind == "flick" else 0.77)
		p.in_steer = wheel if i >= 35 and i < 124 else 0.0
		if kind in ["power", "transfer"]:
			p.in_steer = wheel * clampf((i - 26.0) / 27.0, 0.0, 1.0) if i < 124 else 0.0
		if kind == "manual_lock" and i >= 55 and i < 124:
			p.in_steer = -0.7
		if kind == "counter" and i >= 75 and i < 124:
			p.in_steer = -0.5
		await get_tree().physics_frame
		var a := absf(rad_to_deg(p.slip_angle))
		if i == 30:
			grip = p.wheels[0].wheel_friction_slip
		if i == 115:
			held = a
		peak = maxf(peak, a)
	var end := absf(rad_to_deg(p.slip_angle))
	print("SLIDE %s peak=%.2f hold=%.2f end=%.2f grip=%.3f" % [kind, peak, held, end, grip])
	p.queue_free()
	await get_tree().process_frame
	return Vector4(held, end, peak, grip)
