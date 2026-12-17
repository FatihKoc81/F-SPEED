extends Node3D
## Yarış sahnesi: ortam (gece göğü, sis, glow), pist, araçlar, kamera, HUD; geri sayım, tur ve bitiş akışı.

const COUNTDOWN := 3.0

var track: Track
var player: RaceCar
var cars: Array = []
var camera: ChaseCamera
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
	_configure_quality_visuals()

	track = Track.new()
	track.name = "Track"
	add_child(track)
	track.build(GameState.quality)
	_spawn_cars()
	camera = ChaseCamera.new()
	camera.target = player
	add_child(camera)
	camera.make_current()
	camera.snap()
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

func _configure_quality_visuals() -> void:
	var quality := GameState.quality
	if env != null and env.environment != null:
		var e := env.environment
		e.tonemap_mode = Environment.TONE_MAPPER_ACES
		e.tonemap_exposure = 1.0
		e.glow_enabled = quality >= 1
		e.glow_intensity = 0.9 if quality >= 1 else 0.0
		e.glow_bloom = 0.15 if quality >= 1 else 0.0
		e.glow_hdr_threshold = 0.9 if quality >= 1 else 1.0
		e.fog_enabled = quality == 2
		if quality == 2:
			e.fog_density = 0.004
			e.fog_light_color = Color(0.2, 0.0, 0.3)
		var sky_material := ProceduralSkyMaterial.new()
		if quality == 2:
			sky_material.sky_top_color = Color(0.0, 0.0, 0.2)
			sky_material.sky_horizon_color = Color(0.3, 0.0, 0.4)
		else:
			sky_material.sky_top_color = Color(0.1, 0.1, 0.15)
			sky_material.sky_horizon_color = Color(0.2, 0.1, 0.25)
		sky_material.sky_curve = 0.12
		sky_material.ground_bottom_color = Color(0.01, 0.012, 0.02)
		sky_material.ground_horizon_color = Color(0.12, 0.07, 0.14)
		sky_material.sun_angle_max = 6.0
		sky_material.sun_curve = 0.05
		sky_material.sky_energy_multiplier = 1.0
		if e.sky != null:
			e.sky.sky_material = sky_material

	var vp := get_viewport()
	if quality == 2:
		vp.msaa_3d = Viewport.MSAA_4X
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		vp.scaling_3d_scale = 1.0
	elif quality == 1:
		vp.msaa_3d = Viewport.MSAA_2X
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		vp.scaling_3d_scale = 0.85
	else:
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		vp.scaling_3d_scale = 0.7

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
		car.setup(track, color, not is_player, "SEN" if is_player else names[slot % names.size()])
		car.name = "Player" if is_player else "Rival%d" % slot
		car.ai_skill = 1.0 if is_player else rng.randf_range(0.9, 0.99) - slot * 0.015
		var row := slot / 2
		var lateral := -3.6 if slot % 2 == 0 else 3.6
		car.lane = lateral * 0.6
		add_child(car)
		var idx := track.widx(-5 - row * 6)
		car.global_transform = track.transform_at(idx, lateral, 0.55)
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
	var steer := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left") + t.steer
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
	if not GameState.pad_active or player == null:
		return
	var drop := (_prev_speed - player.speed) / maxf(delta, 0.001)
	_prev_speed = player.speed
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
	var title := "%d. OLDUN!" % pos if pos > 1 else "KAZANDIN!"
	var lines := ["Toplam süre  %s" % GameState.format_time(player.finish_time), "En iyi tur  %s" % GameState.format_time(player.best_lap)]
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
