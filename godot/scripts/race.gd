extends Node3D
## Yarış sahnesi: ortam (gece göğü, sis, glow), pist, araçlar, kamera, HUD; geri sayım, tur ve bitiş akışı.

const COUNTDOWN := 3.0
## 7.0: trafikte dolaşan sıradan araçlar (hatchback, sedan, SUV, kamyonet, station wagon)
const TRAFFIC_CARS := ["riva58", "heritage72", "grandtour", "regents", "trailforge", "zevran", "atmaca", "pasa", "kaya"]  # 8.4: kalan filodan hafif modeller

var track: Track
var player: RaceCar
var cars: Array = []
var camera: ChaseCamera
var post_fx: PostFX
var skid_marks: SkidMarks
var rain: GPUParticles3D
var hud: RaceHUD
var rehber: ViraRehberi  # 8.8: ideal çizgi ve bölüm süreleri
var audio: EngineAudio
var env: WorldEnvironment
var state := "intro" # intro, countdown, racing, finished
var _timer := 0.0
var _last_count := 99
var _final_lap_shown := false
var _wrong_shown := 0.0
# 3. aşama: trafik ve polis kovalamacası
var traffic: Array = []
var police: Array = []
var siren: SirenAudio
var heat := 1
var _heat_time := 0.0
var _bust := 0.0
var _escape := 0.0
var _chase_label: Label
var _chase_time := 0.0
# Jiroskop yönünü kendiliğinden bulma (sahip: "onu düzelt")
var _tilt_score := 0.0
var _tilt_time := 0.0
var _tilt_checked := false
var skip_intro := false
## SHIFT puanları (2.0.0)
var points: ShiftPoints
## 3.0 sinematik sunum (tanıtım, bitiş yörüngesi)
var cine: Cinematic
## 3.1: zamana karşı hayaleti, drift puanı, eleme, hız radarları, istatistik
var ghost: Ghost
var drift: DriftScore
var eliminated: Array = []
var _elim_t := 0.0
var _mode_label: Label
var radars: Array = []
var _radar_prev := -1
var _ghost_beaten := false
var _new_record := false
var replay: Replay
var photo: PhotoMode

func _ready() -> void:
	net_mode = RaceNet.phase == "loading" and RaceNet.slot(RaceNet.uid) >= 0
	skip_intro = skip_intro or net_mode
	GameState.apply_quality(get_viewport())
	_build_environment()
	track = Track.new()
	track.name = "Track"
	add_child(track)
	track.build(GameState.quality, GameState.race_track())
	if track.is_coast() and not net_mode and GameState.mode == GameState.MODE_RACE and GameState.coast_sprint:
		track.sprint_end = int(Dunya.veri("sahil_sehri")["sprint"])
		preload("res://scripts/sahil_sehri.gd").finish_gate(track)
	skid_marks = SkidMarks.new()
	add_child(skid_marks)
	if net_mode:
		_net_araclar()
	else:
		_spawn_cars()
	camera = ChaseCamera.new()
	camera.target = player
	camera.mode = clampi(GameState.race_camera_mode(), 0, ChaseCamera.MODES.size() - 1)
	add_child(camera)
	camera.make_current()
	camera.snap()
	post_fx = PostFX.new()
	post_fx.target = player
	add_child(post_fx)
	if GameState.race_weather() == GameState.WEATHER_RAIN:
		_build_rain()
	elif GameState.race_weather() == GameState.WEATHER_SNOW:
		preload("res://scripts/nivalis.gd").snowfall(camera, GameState.quality)
	elif GameState.race_weather() == GameState.WEATHER_FOG and GameState.is_world_track():
		Dunya.hava(self, env, track, false)
	elif GameState.race_weather() == GameState.WEATHER_FOG and env:
		env.environment.fog_enabled = true # zayıf GPU'da da (sis ucuz, havanın kendisi)
		env.environment.fog_density *= 4.2
		env.environment.fog_light_color = Color(0.16, 0.16, 0.2) if GameState.race_tod() == GameState.TOD_NIGHT else Color(0.45, 0.35, 0.36)
		env.environment.fog_sky_affect = 0.9
		if env.environment.volumetric_fog_enabled:
			env.environment.volumetric_fog_density *= 3.0
	audio = EngineAudio.new()
	audio.car = player
	audio.rakipler = cars
	add_child(audio)
	hud = RaceHUD.new()
	add_child(hud)
	var lapped: bool = GameState.mode in [GameState.MODE_RACE, GameState.MODE_TIME, GameState.MODE_DRIFT]
	var laps := GameState.race_laps() if lapped else 0
	hud.bind(player, cars, track, maxi(laps, 1), GameState.MODE_RACE if lapped else GameState.MODE_FREE)
	if not net_mode and track.sprint_end < 0 and GameState.mode in [GameState.MODE_RACE, GameState.MODE_TIME, GameState.MODE_FREE, GameState.MODE_ELIM]:
		rehber = ViraRehberi.new()
		add_child(rehber)
		rehber.kur(track, player, hud.rehber_yazi, GameState.mode in [GameState.MODE_RACE, GameState.MODE_TIME])
	if GameState.mode == GameState.MODE_CHASE:
		hud.minimap.cars = [player] + police
		siren = SirenAudio.new()
		add_child(siren)
		_build_chase_hud()
	points = ShiftPoints.new()
	add_child(points)
	points.bind(player, cars, traffic + police, track)
	points.awarded.connect(func(text, value, prec): hud.add_points(text, value, prec); hud.set_points(points.prec, points.agg); _nitro_odulu(text, value))
	hud.set_points(0, 0)
	_setup_modes()
	_build_radars()
	replay = Replay.new()
	replay.name = "Replay"
	add_child(replay)
	replay.bind(track, cars + police, player)
	hud.replay_pressed.connect(_watch_replay)
	replay.done.connect(func(): hud.visible = true; hud.reopen_results())
	GameState.play_music("race")
	hud.pause_pressed.connect(_toggle_pause)
	hud.resume_pressed.connect(_toggle_pause)
	hud.restart_pressed.connect(_restart)
	hud.menu_pressed.connect(_to_menu)
	hud.camera_pressed.connect(_cycle_camera)
	photo = PhotoMode.new()
	photo.name = "PhotoMode"
	add_child(photo)
	hud.photo_pressed.connect(_open_photo)
	photo.closed.connect(_close_photo)
	state = "intro"
	_timer = 0.0 if not skip_intro else 1.2
	cine = Cinematic.new()
	add_child(cine)
	if net_mode:
		_net_kur()
		return
	if not skip_intro and DisplayServer.get_name() != "headless":
		# PS5 tarzı açılış: siyahtan açılış + üç planlık tanıtım, sonra geri sayım
		state = "cinematic"
		hud.visible = false
		cine.fade_in()
		var base := track.transform_at(player.track_idx, 0.0, 0.0)
		var side := 1.0 if track.lateral_offset(player.global_position, player.track_idx) >= 0.0 else -1.0
		var tx := _intro_texts()
		cine.iz = track
		cine.iz_idx = player.track_idx
		cine.play_intro(player, camera, base, side, tx[0], tx[1], tx[2])
		cine.intro_done.connect(_on_intro_done)
	else:
		_event_flash(0.3)

func _event_flash(delay: float) -> void:
	var ev := GameState.event()
	if ev.is_empty():
		return
	var goal := "HEDEF: %s / %s / %s" % [GameState.format_time(ev["times"][0]), GameState.format_time(ev["times"][1]), GameState.format_time(ev["times"][2])] if ev["type"] == "time" else "HEDEF: 1. ol + %d puan" % int(ev["pts"])
	get_tree().create_timer(delay).timeout.connect(func(): hud.flash(ev["name"], Color(1.0, 0.85, 0.3), 1.6, goal))

func _on_intro_done() -> void:
	hud.visible = true
	state = "intro"
	_timer = 0.4
	_event_flash(0.05)

## Tanıtım yazıları: [üst etiket, başlık, alt satır]
func _intro_texts() -> Array:
	var tr := GameState.track_name(GameState.race_track()) + " PİSTİ"
	var cond := "%s  ·  %s" % [GameState.tod_name(GameState.race_tod()), GameState.WEATHER_NAMES[GameState.race_weather()]]
	var ev := GameState.event()
	if not ev.is_empty():
		var kind: String = {"race": "YARIŞ", "duel": "DÜELLO", "time": "ZAMANA KARŞI"}.get(ev["type"], "YARIŞ")
		return ["KARİYER  ·  KADEME %d  ·  %s" % [int(ev["tier"]) + 1, kind], ev["name"], "%s  ·  %d TUR  ·  %s" % [tr, GameState.race_laps(), cond]]
	if GameState.mode == GameState.MODE_CHASE:
		return ["KOVALAMACA", tr, "POLİSTEN KAÇ  ·  " + cond]
	if GameState.mode == GameState.MODE_TIME:
		return ["ZAMANA KARŞI", tr, "%d TUR  ·  HAYALETİNİ YEN  ·  %s" % [GameState.race_laps(), cond]]
	if GameState.mode == GameState.MODE_DRIFT:
		return ["DRİFT YARIŞMASI", tr, "%d TUR  ·  KOMBO ÇARPANI  ·  %s" % [GameState.race_laps(), cond]]
	if GameState.mode == GameState.MODE_ELIM:
		return ["ELEME", tr, "HER %d SN SONUNCU ELENİR  ·  %s" % [int(GameState.ELIM_INTERVAL), cond]]
	if GameState.mode == GameState.MODE_FREE:
		return ["SERBEST SÜRÜŞ", tr, "TRAFİK  ·  " + cond]
	if track.sprint_end >= 0:
		return ["NOKTADAN NOKTAYA", "SAHİL ŞEHRİ", "2,41 KM  ·  VEYRA ÇARŞISI  ·  " + cond]
	return ["HIZLI YARIŞ", tr, "%d TUR  ·  %d RAKİP  ·  %s" % [GameState.race_laps(), GameState.race_rivals(), cond]]

## Bitiş sinematiği: sürüş arayüzü gizlenir, araç çevresinde dönen kamera; yarışta kısa ağır çekim
func _finish_cinematic(title: String, slow: bool) -> void:
	if rehber:
		rehber.hide()
	if cine == null or skip_intro or DisplayServer.get_name() == "headless":
		return
	hud.visible = false
	cine.orbit(player, title)
	if slow:
		Engine.time_scale = 0.3
		get_tree().create_timer(1.9, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

func _show_results(title: String, body: String) -> void:
	Engine.time_scale = 1.0
	if cine:
		cine.hide_title()
	hud.visible = true
	hud.show_results(title, body)

func _build_environment() -> void:
	if GameState.is_world_track():
		env = Dunya.ortam(self)
		return
	var tod := GameState.race_tod()
	var dusk := tod == GameState.TOD_DUSK
	env = WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	# 3.0: kodla çizilen gök (şehir parıltısı, bulut, yıldız, ay / gün batımı güneşi); araç boyası bunu yansıtır
	sky.sky_material = FX.sky_material(tod)
	sky.radiance_size = Sky.RADIANCE_SIZE_256 if GameState.quality >= 2 else Sky.RADIANCE_SIZE_128
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.6 if dusk else 0.24
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.05
	e.tonemap_white = 6.0
	e.glow_enabled = GameState.quality > 0 and not GameState.low_gpu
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
	e.fog_enabled = not GameState.low_gpu
	e.fog_light_color = Color(0.09, 0.08, 0.16)
	e.fog_light_energy = 1.0
	e.fog_density = 0.0028
	e.fog_sky_affect = 0.35
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.1
	e.adjustment_saturation = 1.14
	if dusk:
		e.fog_light_color = Color(0.4, 0.27, 0.3)
		e.fog_density = 0.0021
	# Kıyı/liman: deniz havası daha açık, uzak köprü ve şehir görünsün
	e.fog_density *= float(Track.LAYOUTS[GameState.race_track()].get("fog", 1.0))
	if dusk:
		e.fog_sun_scatter = 0.3
		e.fog_sky_affect = 0.2
		e.adjustment_saturation = 1.08
	# OpenGL'e düşüldüyse (Vulkan'sız TV, ör. TCL) parlama/derinlik daha zayıf: renk ve pozlamayı canlandır
	# (sahip 2026-11-29 TV'de "donuk")
	if RenderingServer.get_rendering_device() == null:
		e.tonemap_exposure = 1.3
		e.adjustment_contrast = 1.18
		e.adjustment_saturation = 1.35
		e.adjustment_brightness = 1.08
		e.glow_intensity = 1.2
		e.glow_hdr_threshold = 0.7
	env.environment = e
	add_child(env)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.62, 0.72, 1.0)
	moon.light_energy = 0.55
	moon.rotation = Vector3(deg_to_rad(-38), deg_to_rad(-35), 0)
	if dusk:
		# Alçak gün batımı güneşi: uzun gölgeler, sıcak yan ışık
		moon.light_color = Color(1.0, 0.66, 0.42)
		moon.light_energy = 1.35
		moon.basis = Basis.looking_at(-FX.sun_direction(tod), Vector3.UP)
	moon.shadow_enabled = GameState.quality > 0 and not GameState.low_gpu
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
	if GameState.is_world_track():
		Dunya.hava(self, env, track, true)
		track.set_wet(1.0)
		return
	if track.road_mat:
		track.road_mat.set_shader_parameter("rain_wet", 1.0)
	track.set_wet(1.0)
	env.environment.fog_density *= 1.9
	env.environment.fog_light_color = Color(0.11, 0.12, 0.17)

func _spawn_cars() -> void:
	var rivals := GameState.race_rivals() if GameState.mode == GameState.MODE_RACE or GameState.mode == GameState.MODE_ELIM else 0
	var total := rivals + 1
	var gt := GameState.is_gt_track() and GameState.mode == GameState.MODE_RACE
	var coast := track.is_coast() and GameState.mode == GameState.MODE_RACE
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# Share the light rival meshes on large grids, keeping the player's original car.
	var crowded := coast or (not gt and rivals > 6)
	var coast_pool := CarCatalog.CARS.filter(func(c): return c["id"] != GameState.car_id)
	coast_pool.shuffle()
	var names: Array = GameState.COAST_DRIVERS.duplicate() if crowded else GameState.RIVAL_NAMES.duplicate()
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
		var spec: Dictionary = GameState.car() if is_player else (coast_pool[slot % coast_pool.size()] if coast else (CarCatalog.gt_rival(slot, GameState.car_stats()) if gt or crowded else CarCatalog.rival_car(GameState.car_stats(), rng)))
		var stats: Dictionary = GameState.car_stats() if is_player else spec["stats"]
		var style: Dictionary = GameState.style_for() if is_player else {"wing": int(spec["body"]["wing"]), "livery": rng.randi_range(0, CarCatalog.LIVERIES.size() - 1), "lcolor": CarCatalog.LIVERY_COLORS[rng.randi_range(0, CarCatalog.LIVERY_COLORS.size() - 1)]["color"]}
		if coast and not is_player:
			style["coast_catalog"] = true
			style["livery"] = 0
		elif crowded and not is_player:
			style["coast_body"] = slot % CarCatalog.GT_IDS.size()
			style["livery"] = 0 if slot % 4 else 1
		if gt:
			style = style.duplicate()
			style["gt_number"] = 81 if is_player else slot + 11
			style["gt_sponsor"] = "FK GAME" if is_player else CarCatalog.GT_SPONSORS[slot % CarCatalog.GT_SPONSORS.size()]
			style["wing"] = int(style.get("wing", 2)) if is_player else 2
			style["livery"] = 1 + slot % 4 if not is_player else 1
			style["lcolor"] = Color.WHITE if slot % 3 != 1 else Color(0.07,0.12,0.19)
		car.setup(track, color, not is_player, "SEN" if is_player else names[slot % names.size()], spec, stats, style)
		car.name = "Player" if is_player else "Rival%d" % slot
		# 7.6: rakipler yolun izin verdiği hıza yakın sürer (eskiden 0,90-0,99 ve sıraya göre düşüyordu)
		car.ai_skill = 1.0 if is_player else rng.randf_range(0.97, 1.03) - (slot % 4 if gt or crowded else slot) * 0.008
		if not is_player:
			car.ai_rubber = [0.55, 1.0, 1.25][clampi(GameState.ai_level, 0, 2)] if GameState.career_event < 0 else 1.0
		if not is_player and GameState.career_event < 0:
			car.ai_skill += GameState.ai_skill_offset()
		if not is_player and GameState.career_event >= 0:
			var tier: int = GameState.event()["tier"]
			car.ai_skill = minf(car.ai_skill + float(GameState.TIERS[tier]["skill"]) + (0.03 if GameState.event()["type"] == "duel" else 0.0), 1.08)
		if is_player:
			car.manual = GameState.gearbox == GameState.GEARBOX_MANUAL
		var row := slot / 2
		var lateral := (-2.25 if slot % 2 == 0 else 2.25) if gt else (-3.6 if slot % 2 == 0 else 3.6)
		car.lane = lateral if gt else lateral * 0.6
		if coast:
			row = slot / 3
			lateral = [-4.5, 4.5, 0.0][slot % 3]
			car.lane = lateral
			car.sprint_completed.connect(_on_sprint)
		add_child(car)
		var idx := track.widx(-5 - row * (5 if coast else 6))
		car.global_transform = track.transform_at(idx, lateral, 0.55)
		car.skid = skid_marks
		car.track_idx = idx
		cars.append(car)
		if is_player:
			player = car
			car.add_to_group("player")
	for c in cars:
		c.lap_completed.connect(_on_lap)
		if c != player:
			c.rubber_ref = player
	if GameState.mode == GameState.MODE_FREE or GameState.mode == GameState.MODE_CHASE:
		_spawn_traffic(rng)
	if GameState.mode == GameState.MODE_CHASE:
		for k in 2:
			_spawn_police(k)
	var everyone: Array = cars + traffic + police
	for c in everyone:
		c.ai_neighbors = everyone

## Sivil trafik: pist boyunca dağılmış, yavaş giden araçlar (serbest sürüş ve kovalamaca)
func _spawn_traffic(rng: RandomNumberGenerator) -> void:
	var n: int = [5, 7, 9, 12][clampi(GameState.quality, 0, 3)]
	var cols := [Color(0.75, 0.76, 0.78), Color(0.12, 0.13, 0.15), Color(0.55, 0.12, 0.1), Color(0.15, 0.25, 0.45), Color(0.85, 0.8, 0.7), Color(0.3, 0.32, 0.3)]
	for k in n:
		var car := RaceCar.new()
		var spec: Dictionary = CarCatalog.by_id(TRAFFIC_CARS[rng.randi_range(0, TRAFFIC_CARS.size() - 1)])
		car.role = "traffic"
		car.setup(track, cols[k % cols.size()], true, "SİVİL", spec, spec["stats"], {"wing": 0})
		car.ai_skill = 1.0
		var lane: float = [-5.4, -1.8, 1.8, 5.4][rng.randi_range(0, 3)]
		car.lane = lane
		car.name = "Traffic%d" % k
		add_child(car)
		var idx := track.widx(int(track.count() * (k + 0.5) / n) + rng.randi_range(-10, 10))
		car.global_transform = track.transform_at(idx, lane, 0.55)
		car.track_idx = idx
		car.skid = skid_marks
		car.frozen = false
		traffic.append(car)

## Polis aracı: oyuncunun arkasında, görüş dışında belirir
func _spawn_police(k: int) -> void:
	var car := RaceCar.new()
	var spec: Dictionary = CarCatalog.by_id("vanguard")
	car.role = "police"
	car.chase_target = player
	var st: Dictionary = spec["stats"].duplicate()
	st["top"] = st["top"] * (0.92 + heat * 0.03)
	car.setup(track, Color(0.08, 0.09, 0.12) if k % 2 == 0 else Color(0.92, 0.93, 0.95), true, "POLİS", spec, st, {"wing": 0})
	car.ai_skill = 1.0
	car.name = "Police%d" % police.size()
	add_child(car)
	var back := 45 + k * 12 if state != "racing" else 75
	var idx := track.widx(maxi(player.track_idx, 0) - back)
	car.global_transform = track.transform_at(idx, -3.6 if k % 2 == 0 else 3.6, 0.55)
	car.track_idx = idx
	car.skid = skid_marks
	car.frozen = state != "racing"
	police.append(car)
	var everyone: Array = cars + traffic + police
	for c in everyone:
		c.ai_neighbors = everyone
	if hud:
		hud.minimap.cars = [player] + police
	if points:
		points.others = traffic + police

func _build_chase_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_chase_label = Label.new()
	_chase_label.add_theme_font_override("font", GameState.ui_font(900, true))
	_chase_label.add_theme_font_size_override("font_size", 38)
	_chase_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_chase_label.add_theme_constant_override("outline_size", 10)
	_chase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chase_label.position = Vector2((get_viewport().get_visible_rect().size.x - 800.) * .5, 200.)
	_chase_label.size = Vector2(800, 120)
	layer.add_child(_chase_label)

func _bar(v: float, n: int = 10) -> String:
	var k := clampi(int(round(v * n)), 0, n)
	return "█".repeat(k) + "░".repeat(n - k)

## Kovalamaca: aranma seviyesi zamanla ve polise çarptıkça artar; dururken polis yanındaysa YAKALANMA dolar,
## hiçbir polis 140 m içinde değilse KAÇIŞ dolar (seviye yükseldikçe daha uzun sürer).
func _update_chase(delta: float) -> void:
	_chase_time += delta
	_heat_time += delta
	if _heat_time > 35.0 and heat < 5:
		heat += 1
		_heat_time = 0.0
		hud.flash("ARANMA SEVİYESİ %d" % heat, Color(1.0, 0.3, 0.25), 1.4)
	while police.size() < mini(1 + heat, 5):
		_spawn_police(police.size())
	var nearest := 1e9
	var close := 0
	for p in police:
		var d: float = p.global_position.distance_to(player.global_position)
		nearest = minf(nearest, d)
		if d < 9.0:
			close += 1
	if siren:
		siren.level = clampf(1.0 - nearest / 160.0, 0.0, 1.0)
	if close > 0 and player.speed < 5.0:
		_bust += delta / maxf(2.2 - close * 0.4, 0.8)
	else:
		_bust = maxf(0.0, _bust - delta * 0.6)
	if nearest > 140.0:
		_escape += delta / (6.0 + heat * 2.0)
	else:
		_escape = maxf(0.0, _escape - delta * 0.5)
	var stars := "★".repeat(heat) + "☆".repeat(5 - heat)
	var line2 := "YAKALANIYOR  " + _bar(_bust) if _bust > 0.05 else ("KAÇIŞ  " + _bar(_escape) if _escape > 0.02 else "POLİS %d m" % int(nearest))
	_chase_label.text = "ARANIYOR  %s
%s" % [stars, line2]
	_chase_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3) if _bust > 0.05 else (Color(0.45, 1.0, 0.6) if _escape > 0.02 else Color.WHITE))
	if _bust >= 1.0:
		_end_chase(false)
	elif _escape >= 1.0:
		_end_chase(true)

func _end_chase(escaped: bool) -> void:
	state = "finished"
	player.autopilot = true
	if siren:
		siren.level = 0.0
	var reward := 0
	if escaped:
		reward = 1200 * heat + int(_chase_time) * 10
		GameState.money += reward
		GameState.best_escape_heat = maxi(GameState.best_escape_heat, heat)
		GameState.escapes += 1
		GameState.save_data()
	var lines := ["Kovalamaca süresi  %s" % GameState.format_time(_chase_time), "Aranma seviyesi  %d / 5" % heat]
	lines.append(_points_line(points.bank()))
	lines.append_array(_achievement_lines())
	if escaped:
		lines.append("Ödül  +%s ₺   (Toplam %s ₺)" % [GameState.format_money(reward), GameState.format_money(GameState.money)])
	else:
		lines.append("Ödül yok. Polisten uzak dur, durma!")
	hud.flash("KAÇTIN!" if escaped else "YAKALANDIN!", Color(0.45, 1.0, 0.6) if escaped else Color(1.0, 0.25, 0.2), 1.6)
	_finish_cinematic("KAÇTIN!" if escaped else "YAKALANDIN!", false)
	get_tree().create_timer(2.4, true, false, true).timeout.connect(func(): _show_results("KAÇTIN!" if escaped else "YAKALANDIN!", "\n".join(lines)))

func _process(delta: float) -> void:
	if net_mode:
		_net_tik()
	if net_mode and hud.is_paused_panel():
		player.in_throttle = 0.0
		player.in_steer = 0.0
		player.in_brake = 1.0
		player.in_handbrake = false
		player.in_nitro = false
	else:
		_read_input()
	_kamera_onu()
	if state == "racing":
		GameState.adaptive_tick(get_viewport(), delta)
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
			_kalkis_oku()
			if _timer >= COUNTDOWN:
				_start_race()
		"racing":
			_kalkis_ver(delta)
			_check_messages(delta)
			points.tick(delta, true)
			_track_stats(delta)
			if GameState.mode == GameState.MODE_CHASE:
				_update_chase(delta)
			elif GameState.mode == GameState.MODE_ELIM:
				_update_elim(delta)
			elif GameState.mode == GameState.MODE_DRIFT:
				_update_drift_label()
		"finished":
			pass

## 8.7: kalkış zamanlaması. Gaza ışık sönerken (en çok 0,35 sn önce, 0,30 sn sonra) basan güçlü kalkar; erken basana ceza yok.
var _gaz_basik := false
var _gaz_an := -9.0
var _kalkis_t := -1.0
var _kalkis_guc := 0.0
func _kalkis_oku() -> void:
	var g := player != null and player.in_throttle > 0.5
	if g and not _gaz_basik:
		_gaz_an = _timer - COUNTDOWN
	_gaz_basik = g

func _kalkis_ver(delta: float) -> void:
	if player == null or _kalkis_t < 0.0:
		return
	_kalkis_t += delta
	if _kalkis_guc <= 0.0:
		var g := player.in_throttle > 0.5
		if g and not _gaz_basik:
			_gaz_an = _kalkis_t
		_gaz_basik = g
		if g and _gaz_an >= -0.35 and _gaz_an <= 0.30:
			_kalkis_guc = 1.0 if absf(_gaz_an) < 0.18 else 0.6
			_kalkis_t = 0.0
			player.nitro = minf(1.0, player.nitro + 0.15 * _kalkis_guc)
			hud.flash("MÜKEMMEL KALKIŞ" if _kalkis_guc > 0.9 else "İYİ KALKIŞ", Color(0.45, 1.0, 0.6), 1.0)
		elif _kalkis_t > 0.4:
			_kalkis_t = -1.0
		return
	if _kalkis_t < 1.1 and player.in_throttle > 0.5:
		player.apply_central_force(player.global_transform.basis.z * player.mass * 5.0 * _kalkis_guc * (1.0 - _kalkis_t / 1.1))
	else:
		_kalkis_t = -1.0

## 8.7: temiz ve yakın geçişler, iyi virajlar nitroyu da doldurur (risk alan ödülünü hemen görür)
func _nitro_odulu(text: String, value: int) -> void:
	if player and text in ["YAKIN GEÇİŞ", "TEMİZ GEÇİŞ", "MÜKEMMEL VİRAJ", "TEMİZ VİRAJ", "DRAFT", "MÜKEMMEL VİTES"]:
		player.nitro = minf(1.0, player.nitro + minf(value * 0.0009, 0.14))

func _start_race() -> void:
	state = "racing"
	_kalkis_t = 0.0
	hud.set_countdown(0)
	for c in cars + police:
		c.frozen = false
	get_tree().create_timer(1.2).timeout.connect(func(): hud.set_countdown(-1))

# Private Android QA marker only: prove the real car-control fields, not just
# Android key delivery/InputMap. Normal gameplay emits no trace.
var _native_race_control_last := ""
func _native_race_control_audit() -> void:
	if not GameState._native_pad_audit or player == null or state != "racing":
		return
	var gas := int(roundf(player.in_throttle * 100.0))
	var brake := int(roundf(player.in_brake * 100.0))
	var nitro := int(player.in_nitro)
	var handbrake := int(player.in_handbrake)
	var signature := "%d,%d,%d,%d" % [gas, brake, nitro, handbrake]
	if signature != _native_race_control_last or (gas > 0 and Engine.get_process_frames() % 30 == 0):
		_native_race_control_last = signature
		print("FSPEED_RACE_CONTROL state=racing gas=%d brake=%d nitro=%d handbrake=%d speed=%.3f" % [gas,brake,nitro,handbrake,player.speed])

func _read_input() -> void:
	if player == null or state == "cinematic":
		return
	if Input.is_action_just_pressed("camera"):
		_cycle_camera()
	if player.autopilot or state == "finished":
		if state == "finished":
			player.autopilot = true
		return
	var t := hud.touch
	var steer := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	if GameState.control == GameState.CONTROL_TILT:
		var tilt := GameState.tilt_steer(get_physics_process_delta_time())
		_check_tilt_direction(tilt)
		steer += tilt
		t.tilt = steer
	elif GameState.control == GameState.CONTROL_WHEEL:
		steer += t.steer
	player.in_steer = clampf(steer, -1.0, 1.0)
	player.in_throttle = clampf(Input.get_action_strength("throttle") + t.throttle, 0.0, 1.0)
	player.in_brake = clampf(Input.get_action_strength("brake") + t.brake, 0.0, 1.0)
	player.in_nitro = Input.is_action_pressed("nitro") or t.nitro
	player.in_handbrake = Input.is_action_pressed("handbrake") or t.handbrake
	_native_race_control_audit()
	if Input.is_action_just_pressed("reset_car"):
		player.reset_to_track()

## Manuel vites olay tabanlı (aynı karede bas-bırak da kaçmaz)
func _input(event: InputEvent) -> void:
	if player == null or state != "racing":
		return
	if event.is_action_pressed("shift_up"):
		player.shift_up()
	elif event.is_action_pressed("shift_down"):
		player.shift_down()

## Oyuncu telefonu belirgin yatırırken yolun istediği yönle sürekli ters düşüyorsa jiroskop yönü terstir: çevir ve kaydet.
func _check_tilt_direction(tilt: float) -> void:
	if _tilt_checked or state != "racing" or player.speed < 12.0:
		return
	var need := player.road_steer()
	if absf(tilt) < 0.3 or absf(need) < 0.3:
		return
	var dt := get_process_delta_time()
	_tilt_time += dt
	_tilt_score += dt * signf(tilt) * signf(need)
	if _tilt_time > 4.0:
		_tilt_checked = true
		if _tilt_score / _tilt_time < -0.45:
			GameState.tilt_invert = not GameState.tilt_invert
			GameState.save_data()
			hud.flash("JİROSKOP YÖNÜ DÜZELTİLDİ", Color(0.43, 0.91, 1.0), 1.6)

func _cycle_camera() -> void:
	camera.cycle_mode()
	GameState.set_race_camera_mode(camera.mode)
	hud.flash(ChaseCamera.MODE_NAMES[camera.mode], Color.WHITE, 0.7, "KAMERA")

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
		if amt > 0.3:
			GameState.crash_buzz(amt)
	if not GameState.pad_active:
		return
	if drop > 45.0 and player.speed > 3.0:
		GameState.rumble(0.6, clampf(drop / 120.0, 0.3, 1.0), 0.25)
	elif player.nitro_active:
		GameState.rumble(0.25, 0.0, 0.1)
	elif player.sarsinti > 0.2:
		GameState.rumble(0.10 + 0.25 * player.sarsinti, 0.12 * player.sarsinti, 0.1)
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
	if car == player and rehber:
		rehber.tur_bitti(lap_time)
	var ghost_flash := false
	if car == player and ghost:
		ghost_flash = ghost.lap_done(lap_time)
		if ghost_flash:
			_ghost_beaten = true
			GameState.ghost_beats += 1
			hud.flash("HAYALET YENİLDİ!", Color(0.35, 0.9, 1.0), 1.4, GameState.format_time(lap_time))
	if (GameState.mode == GameState.MODE_TIME or GameState.mode == GameState.MODE_DRIFT) and car == player and car.lap > GameState.race_laps():
		if GameState.record_lap(lap_time):
			_new_record = true
		car.mark_finished()
		if GameState.mode == GameState.MODE_TIME:
			_finish_time()
		else:
			_finish_drift()
		return
	if GameState.mode == GameState.MODE_RACE and car.lap > GameState.race_laps():
		car.mark_finished()
		if car == player:
			_player_finished()
		return
	if car != player:
		return
	var record := GameState.record_lap(lap_time)
	if record:
		_new_record = true
	if ghost_flash:
		pass
	elif record:
		hud.flash("EN İYİ TUR!", Color(0.4, 0.9, 1.0), 1.4, GameState.format_time(lap_time))
	else:
		hud.flash(GameState.format_time(lap_time), Color.WHITE, 1.0, "TUR SÜRESİ")
	if GameState.mode == GameState.MODE_RACE and car.lap == GameState.race_laps() and not _final_lap_shown:
		_final_lap_shown = true
		get_tree().create_timer(1.6).timeout.connect(func(): hud.flash("SON TUR!", Color(1.0, 0.4, 0.15), 1.4))

func _on_sprint(car: RaceCar) -> void:
	if car == player and state == "racing":
		_player_finished()

func _player_finished() -> void:
	if net_mode:
		_net_bitir()
		return
	state = "finished"
	var order := hud.standings()
	var pos := order.find(player) + 1
	var record := GameState.record_race(player.finish_time, pos, track.sprint_end >= 0)
	var reward := GameState.race_reward(pos, order.size(), track.sprint_end >= 0)
	var title := "%d. OLDUN!" % pos if pos > 1 else "KAZANDIN!"
	if order.size() <= 1:
		title = "BİTTİ!"
	_finish_cinematic(title, true)
	get_tree().create_timer(2.8, true, false, true).timeout.connect(func():
		var lines := ["Toplam süre  %s  ·  En iyi tur  %s" % [GameState.format_time(player.finish_time), GameState.format_time(player.best_lap)]]
		if track.sprint_end >= 0:
			lines[0] = "Veyra Çarşısı  ·  2,41 km  ·  " + GameState.format_time(player.finish_time)
		if rehber and not rehber.ozet.is_empty():
			lines.append(rehber.ozet)
		var pts := points.total()
		lines.append(_points_line(points.bank()))
		if GameState.career_event >= 0:
			var res := GameState.finish_career(pos, pts, player.best_lap)
			reward += int(res[1])
			lines.append("KARİYER  %s   %s" % ["★".repeat(res[0]) + "☆".repeat(3 - res[0]), "+%s ₺ yıldız ödülü" % GameState.format_money(res[1]) if res[1] > 0 else ""])
		lines.append("Ödül  +%s ₺   (Toplam %s ₺)" % [GameState.format_money(reward), GameState.format_money(GameState.money)])
		if record:
			lines.append("YENİ YARIŞ REKORU!")
		lines.append_array(_achievement_lines())
		if order.size() > 1:
			var names := []
			var first := clampi(pos - 3, 0, order.size() - 5) if order.size() > 5 else 0
			var last := mini(first + 5, order.size()) if order.size() > 5 else order.size()
			for i in range(first, last):
				names.append("%d. %s" % [i + 1, order[i].driver_name])
			lines.append("  ".join(names))
		_show_results(title, "\n".join(lines)))
	hud.flash("FİNİŞ!", Color(1.0, 0.85, 0.25), 1.5)

# ---- 3.1 modları -----------------------------------------------------------------------------------------

func _setup_modes() -> void:
	match GameState.mode:
		GameState.MODE_TIME:
			ghost = Ghost.new()
			ghost.name = "Ghost"
			add_child(ghost)
			ghost.setup(track, GameState.track_key(), GameState.car().get("body", {}), GameState.style_for())
			_build_chase_hud()
		GameState.MODE_DRIFT:
			drift = points.slide
			drift.combo_lost.connect(func(): hud.flash("KOMBO KAYBI!", Color(1.0, 0.3, 0.25), 0.8))
			_build_chase_hud()
		GameState.MODE_ELIM:
			_build_chase_hud()

## Kamera ile oyuncu arasına giren araç görüşü kapatmasın: kameranın içinden geçtiği rakip o an çizilmez (fizik sürer)
func _kamera_onu() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var acik := state == "racing" and cam == camera
	for grup: Array in [cars, police, traffic]:
		for c in grup:
			if c == player or not is_instance_valid(c) or not c is Node3D or c in eliminated or (net_mode and c.driver_name == "AYRILDI"):
				continue
			var y: Vector3 = (c as Node3D).to_local(cam.global_position)
			var pay := 0.0 if (c as Node3D).visible else 0.35
			var gizle := acik and (absf(y.x) < 1.25 + pay and absf(y.z) < 2.75 + pay and y.y < 3.2)
			if (c as Node3D).visible == gizle:
				(c as Node3D).visible = not gizle

func _physics_process(delta: float) -> void:
	if player == null or state != "racing":
		return
	if not net_mode:
		replay.tick(delta)
	if rehber and not player.is_finished:
		rehber.tik(delta)
	if ghost and player.lap >= 1 and not player.is_finished:
		ghost.tick(player, delta)
		var d := ghost.delta_at(player.track_idx)
		if ghost.has_best():
			if is_nan(d):
				_chase_label.text = "HAYALET  %s" % GameState.format_time(ghost.best_time)
				_chase_label.add_theme_color_override("font_color", Color(0.4, 0.85, 1.0))
			else:
				_chase_label.text = "HAYALET  %s%.2f" % ["+" if d >= 0.0 else "−", absf(d)]
				_chase_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3) if d > 0.0 else Color(0.45, 1.0, 0.6))
		else:
			_chase_label.text = "İLK TURUN HAYALET OLARAK KAYDEDİLİYOR"
			_chase_label.add_theme_color_override("font_color", Color(0.4, 0.85, 1.0))
	_check_radars()

## İstatistik: en yüksek hız, toplam yol
func _track_stats(delta: float) -> void:
	if player.autopilot:
		return
	GameState.top_kmh = maxf(GameState.top_kmh, player.kmh())
	GameState.total_km += player.speed * delta / 1000.0

func _update_drift_label() -> void:
	var t := "TOPLAM  %s" % GameState.format_money(drift.score)
	if drift.combo > 0.0:
		t = "DRİFT +%d\n%d°   ·   %.1f sn   ·   ×%d" % [int(drift.combo), roundi(absf(rad_to_deg(player.slip_angle))), drift.duration, drift.mult]
	_chase_label.text = t
	_chase_label.add_theme_color_override("font_color", AGG_COLORS[clampi(drift.mult - 1, 0, 4)])

const AGG_COLORS := [Color.WHITE, Color(1.0, 0.85, 0.3), Color(1.0, 0.6, 0.2), Color(1.0, 0.38, 0.2), Color(1.0, 0.2, 0.45)]

## Eleme: ilk eleme 35. saniyede, sonra her ELIM_INTERVAL saniyede bir; sondaki elenir.
func _update_elim(delta: float) -> void:
	_elim_t += delta
	var first := 10.0
	var left := first + GameState.ELIM_INTERVAL - _elim_t
	var order := hud.standings()
	var last: RaceCar = order[order.size() - 1]
	_chase_label.text = "ELEME  %d sn\nSON: %s" % [int(ceil(maxf(left, 0.0))), last.driver_name]
	_chase_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.25) if left < 5.0 or last == player else Color.WHITE)
	if left > 0.0:
		return
	_elim_t = first
	eliminate(last)

func eliminate(c: RaceCar) -> void:
	if c == player:
		var pos := cars.size()
		hud.flash("ELENDİN!", Color(1.0, 0.25, 0.2), 1.6)
		_finish_elim(pos)
		return
	eliminated.append(c)
	cars.erase(c)
	c.ai_neighbors.erase(c)
	c.frozen = true
	c.freeze = true
	c.collision_layer = 0
	c.collision_mask = 0
	c.visible = false
	c.global_position = Vector3(0, -400, 0)
	c.process_mode = Node.PROCESS_MODE_DISABLED
	hud.flash("%s ELENDİ" % c.driver_name, Color(1.0, 0.55, 0.2), 1.2, "%d ARAÇ KALDI" % cars.size())
	hud.refresh_total()
	if cars.size() <= 1:
		_finish_elim(1)

func _finish_elim(pos: int) -> void:
	if state == "finished":
		return
	state = "finished"
	player.autopilot = true
	var won := pos == 1
	var reward: int = [12000, 6000, 3500, 2000, 1000, 500][clampi(pos - 1, 0, 5)]
	GameState.races += 1
	GameState.ensure_daily()
	GameState.day_elim_best = mini(GameState.day_elim_best, pos)
	if won:
		GameState.wins += 1
		GameState.elim_wins += 1
	GameState.money += reward
	GameState.save_data()
	var title := "SON KALAN SENSİN!" if won else "%d. OLDUN" % pos
	_finish_cinematic(title, won)
	var lines := ["Eleme sırası  %d / %d   ·   Süre  %s" % [pos, GameState.race_rivals() + 1, GameState.format_time(player.race_time)]]
	lines.append_array(_career_lines(pos, points.total(), 0.0))
	lines.append(_points_line(points.bank()))
	lines.append("Ödül  +%s ₺   (Toplam %s ₺)" % [GameState.format_money(reward), GameState.format_money(GameState.money)])
	lines.append_array(_achievement_lines())
	get_tree().create_timer(2.6, true, false, true).timeout.connect(func(): _show_results(title, "\n".join(lines)))

func _finish_time() -> void:
	state = "finished"
	GameState.races += 1
	var reward := 1500 + (2500 if _ghost_beaten else 0) + (2000 if _new_record else 0)
	GameState.money += reward
	GameState.save_data()
	var title := "HAYALET YENİLDİ!" if _ghost_beaten else ("YENİ REKOR!" if _new_record else "SÜRE BİTTİ")
	_finish_cinematic(title, _ghost_beaten)
	var lines := ["En iyi tur  %s   ·   Pist rekoru  %s" % [GameState.format_time(player.best_lap), GameState.format_time(GameState.best_for(GameState.race_track())[0])]]
	lines.append("Toplam  %s   ·   Hayalet  %s" % [GameState.format_time(player.finish_time), GameState.format_time(ghost.best_time) if ghost else "--"])
	if rehber and not rehber.ozet.is_empty():
		lines.append(rehber.ozet)
	lines.append(_points_line(points.bank()))
	lines.append("Ödül  +%s ₺   (Toplam %s ₺)" % [GameState.format_money(reward), GameState.format_money(GameState.money)])
	lines.append_array(_achievement_lines())
	get_tree().create_timer(2.6, true, false, true).timeout.connect(func(): _show_results(title, "\n".join(lines)))

func _finish_drift() -> void:
	state = "finished"
	drift.bank()
	GameState.races += 1
	var rec := GameState.record_drift(drift.score)
	var reward := drift.score / 4
	GameState.money += reward
	GameState.save_data()
	var title := "DRİFT REKORU!" if rec else "DRİFT BİTTİ"
	_finish_cinematic(title, false)
	var lines := ["Drift puanı  %s   ·   En büyük kombo  %s" % [GameState.format_money(drift.score), GameState.format_money(drift.best_combo)]]
	lines.append_array(_career_lines(1, drift.score, 0.0))
	lines.append("Pist rekoru  %s" % GameState.format_money(int(GameState.drift_best.get(GameState.track_key(), 0))))
	lines.append(_points_line(points.bank()))
	lines.append("Ödül  +%s ₺   (Toplam %s ₺)" % [GameState.format_money(reward), GameState.format_money(GameState.money)])
	lines.append_array(_achievement_lines())
	get_tree().create_timer(2.6, true, false, true).timeout.connect(func(): _show_results(title, "\n".join(lines)))

## Yeni açılan başarımlar sonuç ekranına
func _achievement_lines() -> Array:
	var out: Array = []
	for d in GameState.check_daily():
		out.append("GÜNLÜK GÖREV ✔  %s  +%s ₺" % [d["text"], GameState.format_money(int(d["reward"]))])
	for a in GameState.check_achievements():
		out.append("BAŞARIM  %s  +%s ₺" % [a["name"], GameState.format_money(int(a["reward"]))])
	return out

## Kariyer etkinliğiyse yıldız ve ödül satırı
func _career_lines(pos: int, pts: int, best: float) -> Array:
	if GameState.career_event < 0:
		return []
	var res := GameState.finish_career(pos, pts, best)
	return ["KARİYER  %s   %s" % ["★".repeat(res[0]) + "☆".repeat(3 - res[0]), "+%s ₺ yıldız ödülü" % GameState.format_money(res[1]) if res[1] > 0 else ""]]

func _watch_replay() -> void:
	if replay.frames() < 30:
		return
	hud.hide_results()
	hud.visible = false
	if cine:
		cine.hide_title()
	replay.start()

## Hız radarları: pistin en hızlı iki düzlüğüne kurulan köprü; geçişte hız ölçülür, rekor kaydedilir
func _build_radars() -> void:
	var n := track.count()
	for part in [[0.12, 0.48], [0.55, 0.9]]:
		var best := -1
		for i in range(int(n * part[0]), int(n * part[1])):
			if best < 0 or track.target_speed[i] > track.target_speed[best]:
				best = i
		if best < 0:
			continue
		radars.append({"idx": best, "key": "R%d" % (radars.size() + 1)})
		_radar_visual(best)

func _radar_visual(idx: int) -> void:
	var root := Node3D.new()
	root.name = "Radar%d" % radars.size()
	add_child(root)
	root.global_transform = track.transform_at(idx, 0.0, 0.0)
	var dark := Track.pbr(Color(0.08, 0.09, 0.11), 0.4, 0.8)
	var glow := Track.glow(Color(1.0, 0.25, 0.15), 3.0)
	var gunduz := track.is_world()
	var half := maxf(track.wall_at(idx, 1.0), track.wall_at(idx, -1.0)) + (0.9 if gunduz else -0.2)
	if gunduz:
		dark = Track.pbr(Color(0.30, 0.31, 0.33), 0.5, 0.6)
		glow = Track.pbr(Color(0.75, 0.10, 0.06), 0.5, 0.0)
	for side in [-1.0, 1.0]:
		var pole := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.4, 7.4, 0.4)
		pole.mesh = pm
		pole.material_override = dark
		pole.position = Vector3(side * half, 3.7, 0)
		root.add_child(pole)
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(half * 2.0 + 0.4, 1.3 if gunduz else 0.7, 0.5)
	bar.mesh = bm
	bar.material_override = dark
	bar.position = Vector3(0, 7.2, 0)
	root.add_child(bar)
	var strip := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(half * 2.0, 0.16 if gunduz else 0.12, 0.55)
	strip.mesh = sm
	strip.material_override = glow
	strip.position = Vector3(0, 6.55 if gunduz else 6.82, 0)
	root.add_child(strip)
	var sign := Label3D.new()
	sign.text = "HIZ RADARI"
	sign.font = GameState.ui_font(900, true)
	sign.font_size = 90 if gunduz else 140
	sign.pixel_size = 0.01
	sign.modulate = Color(0.92, 0.93, 0.95) if gunduz else Color(1.0, 0.5, 0.35)
	sign.outline_size = 0
	sign.position = Vector3(0, 7.2, -0.27)
	sign.rotation_degrees = Vector3(0, 180, 0)
	root.add_child(sign)

func _check_radars() -> void:
	var cur := player.track_idx
	var prev := _radar_prev
	_radar_prev = cur
	if prev < 0 or cur == prev or player.autopilot:
		return
	for r in radars:
		var i: int = r["idx"]
		if prev < i and cur >= i and cur - prev < 40:
			var k := player.kmh()
			var rec := GameState.record_radar(r["key"], k)
			hud.flash("%d km/s" % int(k), Color(1.0, 0.45, 0.3) if not rec else Color(1.0, 0.85, 0.3), 0.9, "HIZ RADARI" + ("  ·  REKOR!" if rec else ""))
			points.award("RADAR", int(maxf(k - 150.0, 0.0)), false)

func _points_line(res: Array) -> String:
	var s := "HASSAS %d  ·  AGRESİF %d  ·  SÜRÜCÜ SV %d" % [points.prec, points.agg, GameState.driver_level()]
	if int(res[0]) > 0:
		s += "\nSEVİYE ATLADIN!  +%s ₺" % GameState.format_money(res[1])
	return s

func _open_photo() -> void:
	if not get_tree().paused:
		return
	if rehber:
		rehber.hide()
	hud.show_pause(false)
	hud.visible = false
	if post_fx:
		post_fx.visible = false
	photo.open(player, env.environment)

func _close_photo() -> void:
	camera.make_current()
	hud.visible = true
	if post_fx:
		post_fx.visible = true
	hud.show_pause(true)

func _toggle_pause() -> void:
	if net_mode:  # çevrim içi yarış durmaz; yalnız panel açılır
		if state != "finished":
			hud.show_pause(not hud.is_paused_panel())
		return
	if state == "finished" or (photo and photo.active):
		return
	var p := not get_tree().paused
	get_tree().paused = p
	hud.show_pause(p)
	if audio:
		audio.stream_paused = p

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _restart() -> void:
	if net_mode:
		_to_menu()
		return
	Engine.time_scale = 1.0
	get_tree().paused = false
	if points and GameState.mode == GameState.MODE_FREE:
		points.bank()
	get_tree().reload_current_scene()

func _to_menu() -> void:
	if net_mode:
		RaceNet.close_room()
	Engine.time_scale = 1.0
	get_tree().paused = false
	if points and GameState.mode == GameState.MODE_FREE:
		points.bank()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

# ---- 8.8: çevrim içi yarış (F-SPEED Chroma 9.6.0'dan). Her cihaz kendi aracını sürer; öbürleri temassız gösterilir. --------

var net_mode := false
var net_rakip := {}
var net_yazi: Label
var net_kesildi := false
var _net_sonuc_an := 0
var _net_tablo := ""

func _net_araclar() -> void:
	for i in RaceNet.drivers.size():
		var d: Array = RaceNet.drivers[i]
		var ben: bool = d[0] == RaceNet.uid
		var spec: Dictionary = CarCatalog.CARS[int(d[1])]
		var style := {"rim": CarCatalog.RIMS[int(d[3])]["color"], "wing": int(d[4]), "livery": int(d[5]), "lcolor": CarCatalog.LIVERY_COLORS[int(d[6])]["color"]}
		var car := RaceCar.new()
		car.setup(track, GameState.PAINTS[int(d[2])]["color"], not ben, "SEN" if ben else "SÜRÜCÜ %d" % (i + 1), spec, spec["stats"], style)
		car.name = "Player" if ben else "Uzak%d" % i
		if ben:
			car.manual = GameState.gearbox == GameState.GEARBOX_MANUAL
			player = car
			car.add_to_group("player")
		else:
			car.freeze = true
			car.collision_layer = 0
			car.collision_mask = 0
			net_rakip[str(d[0])] = car
		add_child(car)
		car.track_idx = track.widx(-6)
		car.global_transform = track.transform_at(car.track_idx, (i - (RaceNet.drivers.size() - 1) * 0.5) * 3.3, 0.55)
		if ben:
			car.lap_completed.connect(_on_lap)
			car.skid = skid_marks
		else:
			car.set_physics_process(false)
			for w in car.wheels:  # süspansiyonu karşı cihaz hesaplar; burada dingil sabit
				w.position.y = 0.27
		cars.append(car)

func _net_kur() -> void:
	state = "esitle"
	net_yazi = Label.new()
	net_yazi.set_anchors_preset(Control.PRESET_CENTER_TOP)
	net_yazi.offset_left = -420
	net_yazi.offset_right = 420
	net_yazi.offset_top = 168
	net_yazi.offset_bottom = 226
	net_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	net_yazi.add_theme_font_size_override("font_size", 30)
	net_yazi.add_theme_color_override("font_color", Color("71dffe"))
	net_yazi.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	net_yazi.add_theme_constant_override("outline_size", 8)
	net_yazi.add_theme_font_override("font", GameState.ui_font(800))
	net_yazi.text = "SÜRÜCÜLER BEKLENİYOR"
	hud.add_child(net_yazi)
	RaceNet.lost.connect(_net_koptu)
	RaceNet.ready_to_race()

func _net_koptu(_neden: String) -> void:
	if _net_sonuc_an == 0:
		get_tree().call_deferred("change_scene_to_file", "res://scenes/MainMenu.tscn")
	else:
		RaceNet.error_info = ""
		net_kesildi = true

func _net_tik() -> void:
	if net_kesildi or RaceNet.link == null:
		return
	if RaceNet.phase == "race" and state == "esitle":
		var kalan := ceili(-RaceNet.elapsed() / 1000.0)
		net_yazi.text = "ÇEVRİM İÇİ   •   %d SÜRÜCÜ" % cars.size()
		if kalan <= 3 and kalan != _last_count:
			_last_count = kalan
			hud.set_countdown(maxi(0, kalan))
		if kalan <= 0:
			_start_race()
			net_yazi.text = ""
	if state == "racing":
		if RaceNet.link.reconnecting:
			net_yazi.text = "YENİDEN BAĞLANILIYOR…"
		else:
			net_yazi.text = ""
		RaceNet.send_drive(player)
	for id: String in net_rakip:
		RaceNet.draw_remote(net_rakip[id], id)
	if state == "finished" and _net_sonuc_an > 0:
		var l := PackedStringArray()
		var sira := hud.standings()
		for i in sira.size():
			var c: RaceCar = sira[i]
			l.append("%d.   %s      %s" % [i + 1, c.driver_name, GameState.format_time(c.finish_time) if c.is_finished else ("—" if c.driver_name == "AYRILDI" else "PİSTTE")])
		var tablo := "\n".join(l)
		if tablo != _net_tablo:
			hud.show_results("FİNİŞ", tablo)
			_net_tablo = tablo

func _net_bitir() -> void:
	RaceNet.finish()
	state = "finished"
	player.finish_time = float(RaceNet.done[RaceNet.uid]) * 0.001
	player.autopilot = true
	_net_sonuc_an = Time.get_ticks_msec()
	hud.show_pause(false)
	_net_tik()
