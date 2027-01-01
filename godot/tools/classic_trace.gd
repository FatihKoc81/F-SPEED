extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	GameState.quality = 0
	GameState.track_id = 0
	GameState.weather = GameState.WEATHER_CLEAR
	GameState.kayma = 1
	GameState.career_event = -1
	if GameState.get("drift_assist") != null:
		GameState.set("drift_assist",true)
	var road := Track.new()
	add_child(road)
	road._compute_samples()
	road._compute_speeds()
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1400,2,1400)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -1.
	add_child(ground)
	for id in ["meridian","aerion"]:
		var p := RaceCar.new()
		var car := CarCatalog.by_id(id)
		p.setup(road,Color.RED,false,"QA",car,car["stats"])
		p.sinav = true
		add_child(p)
		p.position = Vector3(0,.55,-250.)
		p.frozen = false
		p.linear_velocity = Vector3.BACK*30.
		for i in 235:
			p.in_handbrake = i >= 35 and i < 53
			p.in_throttle = 1. if i >= 35 and i < 124 else 0.
			p.in_steer = .73 if i >= 35 and i < 124 else 0.
			await get_tree().physics_frame
			if i in [29,54,80,115,150,234]:
				print("CLASSIC_TRACE ",id," ",i," ", JSON.stringify([p.kmh(), p.lateral_speed, p.kay_hedef, p.kay_w, p.steer_angle, p.wheels[0].wheel_friction_slip, p.angular_velocity.y, p.global_position.x, p.global_position.z]))
		p.queue_free()
		await get_tree().process_frame
	get_tree().quit()
