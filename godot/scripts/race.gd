extends Node3D
## Yarış sahnesi: ortam (gece göğü, sis, glow), pist, araçlar, kamera, HUD; geri sayım, tur ve bitiş akışı.

const COUNTDOWN := 3.0

var track: Track
var player: RaceCar
var cars: Array = []
var camera: ChaseCamera
var post_fx: PostFX
var skid_marks: SkidMarks
var rain: GPUParticles3D
var hud: RaceHUD
var audio: EngineAudio
var env: WorldEnvironment
var state := "intro" # intro, countdown, racing, finished
var _timer := 0.0
var _last_count := 99
var _final_lap_shown := false
var _wrong_shown := 0.0
var skip_intro := false

func _ready() -> void:
	GameState.apply_quality(get_viewport())
	_build_environment()
	track = Track.new()
	track.name = "Track"
	add_child(track)
	track.build(GameState.quality)
	skid_marks = SkidMarks.new()
	add_child(skid_marks)
	_spawn_cars()
	camera = ChaseCamera.new()
	camera.target = player
	add_child(camera)
	camera.make_current()
	camera.snap()
	post_fx = PostFX.new()
	post_fx.target = player
	add_child(post_fx)
	if GameState.weather == GameState.WEATHER_RAIN:
		_build_rain()
	audio = EngineAudio.new()
	audio.car = player
	add_child(audio)
	hud = RaceHUD.new()
	add_child(hud)
	var laps := GameState.laps if GameState.mode == GameState.MODE_RACE else 0
	hud.bind(player, cars, track, maxi(laps, 1), GameState.mode)
	hud.pause_pressed.connect(_toggle_pause)
	hud.resume_pressed.connect(_toggle_pause)
	hud.restart_pressed.connect(_restart)
	hud.menu_pressed.connect(_to_menu)
	hud.camera_pressed.connect(func(): camera.cycle_mode())
	state = "intro"
	_timer = 0.0 if not skip_intro else 1.2

func _build_environment() -> void:
	env = WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.012, 0.02, 0.05)
	sm.sky_horizon_color = Color(0.16, 0.09, 0.2)
	sm.sky_curve = 0.12
	sm.ground_bottom_color = Color(0.01, 0.012, 0.02)
	sm.ground_horizon_color = Color(0.12, 0.07, 0.14)
	sm.sun_angle_max = 6.0
	sm.sun_curve = 0.05
	sm.sky_energy_multiplier = 1.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.7
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.05
	e.tonemap_white = 6.0
	e.glow_enabled = GameState.quality > 0
	e.glow_intensity = 0.85
	e.glow_strength = 1.0
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 0.95
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.set_glow_level(0, 0.0)
	e.set_glow_level(1, 1.0)
	e.set_glow_level(2, 0.8)
	e.set_glow_level(3, 0.6)
	e.set_glow_level(4, 0.4)
	e.fog_enabled = true
	e.fog_light_color = Color(0.09, 0.08, 0.16)
	e.fog_light_energy = 1.0
	e.fog_density = 0.0028
	e.fog_sky_affect = 0.35
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.08
	e.adjustment_saturation = 1.12
	env.environment = e
	add_child(env)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.62, 0.72, 1.0)
	moon.light_energy = 0.55
	moon.rotation = Vector3(deg_to_rad(-38), deg_to_rad(-35), 0)
	moon.shadow_enabled = GameState.quality > 0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 70.0
	moon.shadow_blur = 1.2
	add_child(moon)

## Yağmur (2. aşama): kameraya bağlı yağmur çizgileri, ıslak yol ve daha yoğun sis
func _build_rain() -> void:
	rain = GPUParticles3D.new()
	var amt: int = [600, 900, 1600, 2600][clampi(GameState.quality, 0, 3)]
	rain.amount = amt
	rain.lifetime = 0.9
	rain.local_coords = false
	rain.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 2, 22)
	pm.direction = Vector3(0.05, -1, 0)
	pm.spread = 3.0
	pm.initial_velocity_min = 26.0
	pm.initial_velocity_max = 32.0
	pm.gravity = Vector3.ZERO
	rain.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.75)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.82, 0.95, 0.38)
	# Kameraya çok yakın damlalar kalın çubuk gibi görünmesin: yakında saydam
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 2.0
	m.distance_fade_max_distance = 7.0
	q.material = m
	rain.draw_pass_1 = q
	rain.position = Vector3(0, 14, 0)
	camera.add_child(rain)
	if track.road_mat:
		track.road_mat.set_shader_parameter("rain_wet", 1.0)
	env.environment.fog_density *= 1.9
	env.environment.fog_light_color = Color(0.11, 0.12, 0.17)

func _spawn_cars() -> void:
	var rivals := GameState.rivals if GameState.mode == GameState.MODE_RACE else 0
	var total := rivals + 1
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var names: Array = GameState.RIVAL_NAMES.duplicate()
	names.shuffle()
	var rival_colors: Array = []
	for i in GameState.PAINTS.size():
		if i != GameState.paint_index:
			rival_colors.append(GameState.PAINTS[i]["color"])
	rival_colors.shuffle()
	for slot in total:
		var is_player := slot == total - 1 # oyuncu en arkadan başlar
		var car := RaceCar.new()
		var color: Color = GameState.paint_color() if is_player else rival_colors[slot % rival_colors.size()]
		var spec: Dictionary = GameState.car() if is_player else CarCatalog.rival_car(CarCatalog.index_of(GameState.car_id), rng)
		var stats: Dictionary = GameState.car_stats() if is_player else spec["stats"]
		var style: Dictionary = GameState.style_for() if is_player else {"wing": int(spec["body"]["wing"])}
		car.setup(track, color, not is_player, "SEN" if is_player else names[slot % names.size()], spec, stats, style)
		car.name = "Player" if is_player else "Rival%d" % slot
		car.ai_skill = 1.0 if is_player else rng.randf_range(0.9, 0.99) - slot * 0.015
		var row := slot / 2
		var lateral := -3.6 if slot % 2 == 0 else 3.6
		car.lane = lateral * 0.6
		add_child(car)
		var idx := track.widx(-5 - row * 6)
		car.global_transform = track.transform_at(idx, lateral, 0.55)
		car.skid = skid_marks
		car.track_idx = idx
		cars.append(car)
		if is_player:
			player = car
			car.add_to_group("player")
	for c in cars:
		c.ai_neighbors = cars
		c.lap_completed.connect(_on_lap)

func _process(delta: float) -> void:
	_read_input()
	match state:
		"intro":
			_timer += delta
			if _timer > 1.2:
				state = "countdown"
				_timer = 0.0
				GameState.calibrate_tilt()
		"countdown":
			_timer += delta
			var left := int(ceil(COUNTDOWN - _timer))
			if left != _last_count:
				_last_count = left
				hud.set_countdown(maxi(left, 0))
			if _timer >= COUNTDOWN:
				_start_race()
		"racing":
			_check_messages(delta)
		"finished":
			pass

func _start_race() -> void:
	state = "racing"
	hud.set_countdown(0)
	for c in cars:
		c.frozen = false
	get_tree().create_timer(1.2).timeout.connect(func(): hud.set_countdown(-1))

func _read_input() -> void:
	if player == null:
		return
	if Input.is_action_just_pressed("camera"):
		camera.cycle_mode()
	if player.autopilot or state == "finished":
		if state == "finished":
			player.autopilot = true
		return
	var t := hud.touch
	var steer := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	if GameState.control == GameState.CONTROL_TILT:
		steer += GameState.tilt_steer(get_physics_process_delta_time())
		t.tilt = steer
	elif GameState.control == GameState.CONTROL_WHEEL:
		steer += t.steer
	player.in_steer = clampf(steer, -1.0, 1.0)
	player.in_throttle = clampf(Input.get_action_strength("throttle") + t.throttle, 0.0, 1.0)
	player.in_brake = clampf(Input.get_action_strength("brake") + t.brake, 0.0, 1.0)
	player.in_nitro = Input.is_action_pressed("nitro") or t.nitro
	player.in_handbrake = Input.is_action_pressed("handbrake") or t.handbrake
	if Input.is_action_just_pressed("reset_car"):
		player.reset_to_track()

var _prev_speed := 0.0

## Oyun kolu titreşimi: çarpışma (ani hız kaybı), nitro, drift
func _rumble(delta: float) -> void:
	if player == null:
		return
	var drop := (_prev_speed - player.speed) / maxf(delta, 0.001)
	_prev_speed = player.speed
	# Çarpışma: kamera sarsıntısı ve ekran parlaması (kol olmasa da)
	if (drop > 45.0 and player.speed > 3.0) or player.impact > 0.5:
		var amt := maxf(clampf(drop / 140.0, 0.0, 1.0), player.impact)
		camera.impact(amt)
		post_fx.impact(amt * 0.6)
		player.impact = 0.0
	if not GameState.pad_active:
		return
	if drop > 45.0 and player.speed > 3.0:
		GameState.rumble(0.6, clampf(drop / 120.0, 0.3, 1.0), 0.25)
	elif player.nitro_active:
		GameState.rumble(0.25, 0.0, 0.1)
	elif player.drifting:
		GameState.rumble(0.18 * player.drift_amount + 0.05, 0.0, 0.1)

func _check_messages(delta: float) -> void:
	_rumble(delta)
	if player.wrong_way_time > 1.2 and _wrong_shown <= 0.0:
		hud.flash("TERS YÖN!", Color(1, 0.2, 0.2), 1.0)
		_wrong_shown = 2.5
	_wrong_shown -= delta
	if player.nitro_active and Engine.get_process_frames() % 240 == 0:
		pass

func _on_lap(car: RaceCar, lap_time: float) -> void:
	if GameState.mode == GameState.MODE_RACE and car.lap > GameState.laps:
		car.mark_finished()
		if car == player:
			_player_finished()
		return
	if car != player:
		return
	var record := GameState.record_lap(lap_time)
	if record:
		hud.flash("EN İYİ TUR!", Color(0.4, 0.9, 1.0), 1.4, GameState.format_time(lap_time))
	else:
		hud.flash(GameState.format_time(lap_time), Color.WHITE, 1.0, "TUR SÜRESİ")
	if GameState.mode == GameState.MODE_RACE and car.lap == GameState.laps and not _final_lap_shown:
		_final_lap_shown = true
		get_tree().create_timer(1.6).timeout.connect(func(): hud.flash("SON TUR!", Color(1.0, 0.4, 0.15), 1.4))

func _player_finished() -> void:
	state = "finished"
	var order := hud.standings()
	var pos := order.find(player) + 1
	var record := GameState.record_race(player.finish_time, pos)
	var reward := GameState.race_reward(pos, order.size())
	var title := "%d. OLDUN!" % pos if pos > 1 else "KAZANDIN!"
	var lines := ["Toplam süre  %s" % GameState.format_time(player.finish_time), "En iyi tur  %s" % GameState.format_time(player.best_lap),
		"Ödül  +%s ₺   (Toplam %s ₺)" % [GameState.format_money(reward), GameState.format_money(GameState.money)]]
	if record:
		lines.append("YENİ YARIŞ REKORU!")
	lines.append("")
	for i in order.size():
		var c: RaceCar = order[i]
		lines.append("%d.  %s" % [i + 1, c.driver_name])
	get_tree().create_timer(1.8).timeout.connect(func(): hud.show_results(title, "\n".join(lines)))
	hud.flash("FİNİŞ!", Color(1.0, 0.85, 0.25), 1.5)

func _toggle_pause() -> void:
	if state == "finished":
		return
	var p := not get_tree().paused
	get_tree().paused = p
	hud.show_pause(p)
	if audio:
		audio.stream_paused = p

func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
