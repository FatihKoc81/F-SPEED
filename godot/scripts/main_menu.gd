extends Node3D
## Ana menü: neon ışıklı showroom'da dönen araç; YARIŞ, SERBEST SÜRÜŞ, TUR, RAKİP, RENK, GRAFİK.

var _car_root: Node3D
var _car_paint: Material
var _cam: Camera3D
var _angle := 0.0
var _quality_btn: Button
var _control_btn: Button
var _sens_btn: Button
var _assist_btn: Button
var _laps_btn: Button
var _rivals_btn: Button
var _weather_btn: Button
var _track_btn: Button
var _tod_btn: Button
var _stats: Label
var _first_btn: Button
var _menu_col: VBoxContainer
# Garaj
var _garage: VBoxContainer
var _view_idx := 0
var _g_money: Label
var _g_name: Label
var _g_desc: Label
var _g_bars := {}
var _g_action: Button
var _g_style := {}
var _g_upg := {}
var _g_prev: Button
var _garage_btn: Button
var _pad_btn: Button
var _update_btn: Button
var _updater: Updater
var _settings: VBoxContainer
var _settings_btn: Button
var _career_desc: Label
var _race_desc: Label
var _lv_label: Label
var _xp_bar: ProgressBar
var _money_label: Label
var _star_label: Label
var _title_glow: Label
var _car_card: PanelContainer
var _car_name: Label
var _car_class: Label
var _car_desc: Label
var _car_bars := {}
# Kariyer (SHIFT 2.0.0)
var _career: VBoxContainer
var _ach: VBoxContainer
var _music_btn: Button
var _menu_col_daily: Control
var _reset_btn: Button
var _daily_box: VBoxContainer
var _daily_lines: Array = []
var _ach_btn: Button
var _ach_head: Label
var _ach_stats: Label
var _ach_grid: GridContainer
var _ach_back: Button
var _career_btn: Button
var _c_tier := 0
var _c_head: Label
var _c_info: Label
var _c_tiers: Array = []
var _c_events: Array = []

func _ready() -> void:
	GameState.apply_quality(get_viewport())
	_build_scene()
	_build_ui()
	GameState.play_music("menu")

func _build_scene() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.015, 0.02, 0.04)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.25, 0.28, 0.4)
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	e.glow_intensity = 0.9
	e.glow_hdr_threshold = 0.9
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.fog_enabled = true
	e.fog_light_color = Color(0.05, 0.04, 0.1)
	e.fog_density = 0.02
	# 3.0: boya ve camlar gökyüzünü yansıtsın (arka plan yine koyu renk)
	var sky := Sky.new()
	sky.sky_material = FX.sky_material(GameState.TOD_NIGHT)
	sky.sky_material.set_shader_parameter("energy", 0.55)
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	e.sky = sky
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	we.environment = e
	add_child(we)
	# Parlak zemin ve neon halkalar
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.02, 0.024, 0.035)
	fm.roughness = 0.32
	fm.metallic = 0.0
	floor_mi.material_override = fm
	add_child(floor_mi)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.6
	cm.bottom_radius = 3.7
	cm.height = 0.12
	cm.radial_segments = 96
	disc.mesh = cm
	var dm := Track.pbr(Color(0.05, 0.055, 0.07, 0.72), 0.12, 0.8)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material_override = dm
	disc.position.y = 0.06
	add_child(disc)
	for r: float in [3.75, 5.2]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r
		tm.outer_radius = r + 0.06
		tm.rings = 128
		ring.mesh = tm
		ring.material_override = Track.glow(Color(1.0, 0.35, 0.12) if r < 4.0 else Color(0.2, 0.8, 1.0), 4.0)
		ring.position.y = 0.04
		add_child(ring)
	# Arka planda neon çizgiler
	for i in 9:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 6.0, 0.12)
		bar.mesh = bm
		bar.material_override = Track.glow(Color(1.0, 0.3, 0.1) if i % 2 == 0 else Color(0.2, 0.75, 1.0), 3.5)
		var a := -1.3 + i * 0.32
		bar.position = Vector3(sin(a) * 14.0, 3.0, -cos(a) * 14.0)
		add_child(bar)
	_car_root = Node3D.new()
	add_child(_car_root)
	_rebuild_car()
	for p in [[Vector3(5, 6, 5), Color(1.0, 0.55, 0.35), 40.0], [Vector3(-6, 5, 3), Color(0.4, 0.7, 1.0), 40.0], [Vector3(0, 7, -6), Color(1, 1, 1), 30.0]]:
		var l := SpotLight3D.new()
		l.position = p[0]
		l.light_color = p[1]
		l.light_energy = p[2] * 0.12
		l.spot_range = 20.0
		l.spot_angle = 35.0
		l.shadow_enabled = not GameState.low_gpu
		add_child(l)
		l.look_at(Vector3(0, 0.5, 0), Vector3.UP)
	# Showroom ışığı: aracın yanını ve jantları aydınlatan yumuşak ön ışık
	var key := OmniLight3D.new()
	key.position = Vector3(-1.0, 2.6, 6.5)
	key.light_color = Color(0.95, 0.97, 1.0)
	key.light_energy = 2.2
	key.omni_range = 14.0
	key.shadow_enabled = false
	add_child(key)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_cam.make_current()
	_place_camera()

func _shown_car_id() -> String:
	if _garage != null and _garage.visible:
		return CarCatalog.CARS[_view_idx]["id"]
	return GameState.car_id

func _rebuild_car() -> void:
	for c in _car_root.get_children():
		c.queue_free()
	var id := _shown_car_id()
	var car := CarCatalog.by_id(id)
	var style := GameState.style_for(id)
	var vis := Node3D.new()
	_car_root.add_child(vis)
	var body_node := Node3D.new()
	# Yarıştaki gibi: tekerlek merkezi gövdeye göre ~0,29 m (0,35 yarıçaplı lastik yere basar)
	body_node.position.y = RaceCar.WHEEL_RADIUS - 0.29
	vis.add_child(body_node)
	var d := CarVisual.build(body_node, style["paint"], false, car["body"], style)
	_car_paint = d["paint"]
	var L: float = car["body"]["L"]
	var W: float = car["body"]["W"]
	for spec in [[0.93, 1.38], [-0.93, 1.38], [0.95, -1.33], [-0.95, -1.33]]:
		var w := Node3D.new()
		w.position = Vector3(spec[0] * W, 0.35, spec[1] * L)
		CarVisual.build_wheel(w, RaceCar.WHEEL_RADIUS, spec[0] > 0, style["rim"])
		vis.add_child(w)
	vis.position.y = 0.12
	_car_root.position = Vector3(1.9, 0, -0.4)
	# 3.0 parlak zemin yansıması: aracın y=0,12 düzlemine göre ayna kopyası (yarı saydam zeminin altında)
	if not GameState.low_gpu:
		var mirror := Node3D.new()
		mirror.position.y = 0.24
		mirror.scale = Vector3(1, -1, 1)
		_car_root.add_child(mirror)
		var mvis := Node3D.new()
		mvis.position.y = 0.12
		mirror.add_child(mvis)
		var mbody := Node3D.new()
		mbody.position.y = RaceCar.WHEEL_RADIUS - 0.29
		mvis.add_child(mbody)
		CarVisual.build(mbody, style["paint"], false, car["body"], style)
		for spec in [[0.93, 1.38], [-0.93, 1.38], [0.95, -1.33], [-0.95, -1.33]]:
			var w2 := Node3D.new()
			w2.position = Vector3(spec[0] * W, 0.35, spec[1] * L)
			CarVisual.build_wheel(w2, RaceCar.WHEEL_RADIUS, spec[0] > 0, style["rim"])
			mvis.add_child(w2)

func _place_camera() -> void:
	if _garage != null and _garage.visible:
		# Garaj: araç sağ yarıda, daha yakın ve büyük
		_cam.position = Vector3(-0.6, 2.3, 10.6)
		_cam.look_at(Vector3(-1.6, 0.45, 0), Vector3.UP)
		return
	# Araç ekranın sağ ortasında, mod kartlarının sağında
	_cam.position = Vector3(-2.6, 1.9, 9.6)
	_cam.look_at(Vector3(-1.0, 0.75, 0), Vector3.UP)

func _process(delta: float) -> void:
	_angle += delta * 0.35
	_car_root.rotation.y = _angle
	if _car_card:
		_car_card.visible = _menu_col.visible
		_menu_col_daily.visible = _menu_col.visible

## Modern ana sayfa (sahip 2026-12-04: "ana sayfayı güzelleştir, modern oyunlar gibi"): üstte sürücü/para/yıldız çubuğu,
## solda F-SPEED başlığı ve büyük mod kartları, sağ altta seçili araç kartı; ayarlar ayrı AYARLAR panelinde.
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	_shade(root, Vector2(0, 0), Vector2(1250, 1080), Vector2(0, 0), Vector2(1, 0), 0.95)
	_shade(root, Vector2(0, 760), Vector2(1920, 320), Vector2(0, 1), Vector2(0, 0), 0.85)
	_shade(root, Vector2(0, 0), Vector2(1920, 150), Vector2(0, 0), Vector2(0, 1), 0.7)

	# Üst çubuk: sürücü seviyesi + XP, para, yıldız, güncelleme
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top.offset_left = -1000
	top.offset_right = -40
	top.offset_top = 34
	top.alignment = BoxContainer.ALIGNMENT_END
	top.add_theme_constant_override("separation", 14)
	root.add_child(top)
	var lv_chip := _chip(top, Color(1.0, 0.85, 0.3))
	var lv_box := VBoxContainer.new()
	lv_box.add_theme_constant_override("separation", 4)
	lv_chip.add_child(lv_box)
	_lv_label = _label("", 26, Color.WHITE, 900, true)
	lv_box.add_child(_lv_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(230, 10)
	_xp_bar.show_percentage = false
	_xp_bar.max_value = 1.0
	_xp_bar.step = 0.001
	var xb := StyleBoxFlat.new()
	xb.bg_color = Color(1, 1, 1, 0.12)
	xb.set_corner_radius_all(5)
	var xf := StyleBoxFlat.new()
	xf.bg_color = Color(1.0, 0.75, 0.2)
	xf.set_corner_radius_all(5)
	_xp_bar.add_theme_stylebox_override("background", xb)
	_xp_bar.add_theme_stylebox_override("fill", xf)
	lv_box.add_child(_xp_bar)
	var money_chip := _chip(top, Color(0.45, 1.0, 0.6))
	_money_label = _label("", 30, Color(0.55, 1.0, 0.68), 900, true)
	money_chip.add_child(_money_label)
	var star_chip := _chip(top, Color(1.0, 0.6, 0.2))
	_star_label = _label("", 30, Color(1.0, 0.8, 0.35), 900, true)
	star_chip.add_child(_star_label)
	_updater = Updater.new()
	add_child(_updater)
	_updater.closed.connect(func(): if _settings.visible and _update_btn: _update_btn.grab_focus())

	# Sağ üst: günlük görevler
	var dp := PanelContainer.new()
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.02, 0.035, 0.065, 0.78)
	dsb.set_corner_radius_all(14)
	dsb.border_width_left = 8
	dsb.border_color = Color(1.0, 0.45, 0.85)
	dsb.content_margin_left = 22
	dsb.content_margin_right = 18
	dsb.content_margin_top = 10
	dsb.content_margin_bottom = 12
	dp.add_theme_stylebox_override("panel", dsb)
	dp.position = Vector2(1222, 118)
	dp.custom_minimum_size = Vector2(658, 0)
	dp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dp)
	_daily_box = VBoxContainer.new()
	_daily_box.add_theme_constant_override("separation", 4)
	dp.add_child(_daily_box)
	_daily_box.add_child(_label("GÜNLÜK GÖREVLER", 26, Color(1.0, 0.55, 0.9), 900, true))
	for i in 3:
		var l := _label("", 22, Color.WHITE, 700)
		_daily_box.add_child(l)
		_daily_lines.append(l)
	_menu_col_daily = dp

	# Sol sütun: başlık + mod kartları
	var col := VBoxContainer.new()
	_menu_col = col
	col.position = Vector2(72, 36)
	col.size = Vector2(660, 1000)
	col.add_theme_constant_override("separation", 14)
	root.add_child(col)
	var title_box := Control.new()
	title_box.custom_minimum_size = Vector2(660, 150)
	col.add_child(title_box)
	_title_glow = _label(GameState.GAME_NAME, 132, Color(1.0, 0.35, 0.1, 0.0), 900, true)
	_title_glow.add_theme_constant_override("outline_size", 46)
	_title_glow.add_theme_color_override("font_outline_color", Color(1.0, 0.32, 0.08, 0.35))
	_title_glow.visible = false  # sahip: parlama yok
	title_box.add_child(_title_glow)
	var title := RichTextLabel.new()
	title.bbcode_enabled = true
	title.fit_content = true
	title.scroll_active = false
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.custom_minimum_size = Vector2(660, 150)
	title.add_theme_font_override("normal_font", GameState.ui_font(900, true))
	title.add_theme_font_size_override("normal_font_size", 132)
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	var parts: PackedStringArray = GameState.GAME_NAME.split("-")
	title.text = "%s-[color=#ff5a24]%s[/color]" % [parts[0], parts[1]] if parts.size() == 2 else GameState.GAME_NAME
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_child(title)
	var sub := _label("GECE PİST YARIŞI  ·  SÜRÜCÜ PROFİLİ", 26, Color(0.43, 0.91, 1.0), 800, true)
	col.add_child(sub)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 10)
	col.add_child(sp)
	_career_btn = _card(col, "KARİYER", "", Color(1.0, 0.38, 0.14), Vector2(660, 150), 64)
	_career_desc = _career_btn.get_meta("desc")
	_first_btn = _career_btn
	_career_btn.pressed.connect(_open_career)
	var race_btn := _card(col, "HIZLI YARIŞ", "", Color(1.0, 0.62, 0.15), Vector2(660, 100), 40)
	_race_desc = race_btn.get_meta("desc")
	race_btn.pressed.connect(func(): _start(GameState.MODE_RACE))
	var row0 := HBoxContainer.new()
	row0.add_theme_constant_override("separation", 14)
	col.add_child(row0)
	var free_btn := _card(row0, "SERBEST", "Trafik · yakın geçiş", Color(0.43, 0.91, 1.0), Vector2(323, 96), 34)
	free_btn.pressed.connect(func(): _start(GameState.MODE_FREE))
	var chase_btn := _card(row0, "KOVALAMACA", "Polisten kaç", Color(1.0, 0.3, 0.3), Vector2(323, 96), 34)
	chase_btn.pressed.connect(func(): _start(GameState.MODE_CHASE))
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 14)
	col.add_child(row1)
	var time_btn := _card(row1, "ZAMAN", "Hayaletini yen", Color(0.35, 0.85, 1.0), Vector2(210, 96), 30)
	time_btn.pressed.connect(func(): _start(GameState.MODE_TIME))
	var drift_btn := _card(row1, "DRİFT", "Kombo çarpanı", Color(1.0, 0.45, 0.85), Vector2(210, 96), 30)
	drift_btn.pressed.connect(func(): _start(GameState.MODE_DRIFT))
	var elim_btn := _card(row1, "ELEME", "Sonuncu elenir", Color(1.0, 0.55, 0.2), Vector2(212, 96), 30)
	elim_btn.pressed.connect(func(): _start(GameState.MODE_ELIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	_garage_btn = _card(row, "GARAJ", "Araç · parça", Color(1.0, 0.85, 0.25), Vector2(210, 96), 30)
	_garage_btn.pressed.connect(_open_garage)
	_ach_btn = _card(row, "BAŞARIM", "Ödül · istatistik", Color(0.55, 1.0, 0.6), Vector2(210, 96), 30)
	_ach_btn.pressed.connect(_open_ach)
	_settings_btn = _card(row, "AYARLAR", "Kontrol · grafik", Color(0.75, 0.8, 0.95), Vector2(212, 96), 30)
	_settings_btn.pressed.connect(_open_settings)
	var hint := _label("A / dokun: seç  ·  B: geri  ·  RB: kamera  ·  D-pad ▲▼: vites", 22, Color(0.6, 0.65, 0.75), 600)
	col.add_child(hint)

	# Sağ alt: seçili araç kartı
	_car_card = PanelContainer.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color(0.015, 0.025, 0.05, 0.82)
	cs.border_color = Color(1.0, 0.4, 0.15, 0.55)
	cs.border_width_left = 6
	cs.set_corner_radius_all(18)
	cs.set_content_margin_all(26)
	_car_card.add_theme_stylebox_override("panel", cs)
	_car_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_car_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_car_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_car_card.offset_left = -650
	_car_card.offset_top = -370
	_car_card.offset_right = -40
	_car_card.offset_bottom = -90
	root.add_child(_car_card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	_car_card.add_child(cv)
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 16)
	cv.add_child(nrow)
	_car_name = _label("", 44, Color.WHITE, 900, true)
	nrow.add_child(_car_name)
	_car_class = _label("", 30, Color(0.05, 0.05, 0.07), 900, true)
	var badge := PanelContainer.new()
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(1.0, 0.75, 0.2)
	bs.set_corner_radius_all(8)
	bs.content_margin_left = 14
	bs.content_margin_right = 14
	badge.add_theme_stylebox_override("panel", bs)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_child(_car_class)
	nrow.add_child(badge)
	_car_desc = _label("", 22, Color(0.7, 0.75, 0.85), 600)
	_car_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_car_desc.custom_minimum_size = Vector2(558, 0)
	cv.add_child(_car_desc)
	for k in ["HIZ", "İVME", "YOL TUTUŞ", "NİTRO"]:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 12)
		cv.add_child(r)
		var l := _label(k, 22, Color(0.75, 0.8, 0.9), 800)
		l.custom_minimum_size = Vector2(150, 0)
		r.add_child(l)
		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(400, 12)
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pb.show_percentage = false
		pb.max_value = 1.0
		pb.step = 0.001
		var b1 := StyleBoxFlat.new()
		b1.bg_color = Color(1, 1, 1, 0.1)
		b1.set_corner_radius_all(6)
		var b2 := StyleBoxFlat.new()
		b2.bg_color = Color(1.0, 0.42, 0.15)
		b2.set_corner_radius_all(6)
		pb.add_theme_stylebox_override("background", b1)
		pb.add_theme_stylebox_override("fill", b2)
		r.add_child(pb)
		_car_bars[k] = pb

	_build_settings(root)
	_build_garage(root)
	_build_career(root)
	_build_ach(root)
	_build_diag(root)
	Input.joy_connection_changed.connect(func(_d, _c): _diag_refresh())
	_refresh()
	if GameState.pad_active:
		_first_btn.call_deferred("grab_focus")
	GameState.input_mode_changed.connect(_on_input_mode)
	if not TitleScreen.shown:
		var intro := TitleScreen.new()
		add_child(intro)
		intro.dismissed.connect(func(): _first_btn.grab_focus())

func _shade(root: Control, pos: Vector2, sz: Vector2, from: Vector2, to: Vector2, a: float) -> void:
	var tr := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.005, 0.01, 0.025, a))
	g.set_color(1, Color(0.005, 0.01, 0.025, 0.0))
	gt.gradient = g
	gt.fill_from = from
	gt.fill_to = to
	tr.texture = gt
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.position = pos
	tr.size = sz
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tr)

func _chip(parent: Control, accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.06, 0.85)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.6)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	return p

## Mod kartı: büyük başlık + açıklama satırı, solda renkli şerit; kol odağında parlar
func _card(parent: Control, title: String, desc: String, accent: Color, sz: Vector2, title_px: int) -> Button:
	var b := _menu_button("", 20, sz, accent)
	for st in ["normal", "hover", "focus", "pressed"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
		sb.border_width_left = 10
		if st == "normal":
			sb.bg_color = Color(0.02, 0.035, 0.065, 0.78)
		b.add_theme_stylebox_override(st, sb)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 30
	v.offset_top = 6
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var t := _label(title, title_px, Color.WHITE, 900, true)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var d := _label(desc, 22 if sz.x > 250 else 18, Color(accent.r, accent.g, accent.b).lightened(0.2), 700)
	d.clip_text = true
	t.clip_text = true
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(d)
	b.set_meta("desc", d)
	parent.add_child(b)
	return b

## AYARLAR paneli: yarış ve kontrol ayarları (kol ve dokunmatik)
func _build_settings(root: Control) -> void:
	_settings = VBoxContainer.new()
	_settings.position = Vector2(72, 60)
	_settings.size = Vector2(660, 960)
	_settings.add_theme_constant_override("separation", 14)
	_settings.visible = false
	root.add_child(_settings)
	_settings.add_child(_label("AYARLAR", 64, Color(0.8, 0.85, 1.0), 900, true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	_settings.add_child(grid)
	var mk := func(accent: Color, cb: Callable) -> Button:
		var b := _menu_button("", 26, Vector2(323, 88), accent)
		b.pressed.connect(cb)
		grid.add_child(b)
		return b
	_track_btn = mk.call(Color(1.0, 0.62, 0.15), func(): GameState.cycle_track(); _refresh())
	_tod_btn = mk.call(Color(0.85, 0.55, 1.0), func(): GameState.cycle_tod(); _refresh())
	_laps_btn = mk.call(Color(0.8, 0.85, 0.95), _cycle_laps)
	_rivals_btn = mk.call(Color(0.8, 0.85, 0.95), _cycle_rivals)
	_weather_btn = mk.call(Color(0.43, 0.91, 1.0), func(): GameState.cycle_weather(); _refresh())
	_pad_btn = mk.call(Color(1.0, 0.62, 0.15), func(): GameState.cycle_control(); _refresh())
	_quality_btn = mk.call(Color(0.8, 0.85, 0.95), _cycle_quality)
	_control_btn = mk.call(Color(1.0, 0.62, 0.15), func(): GameState.cycle_gearbox(); _refresh())
	_sens_btn = mk.call(Color(1.0, 0.62, 0.15), func(): GameState.cycle_sens(); _refresh())
	_assist_btn = mk.call(Color(0.5, 1.0, 0.6), func(): GameState.cycle_assist(); _refresh())
	_music_btn = mk.call(Color(1.0, 0.45, 0.85), func(): GameState.cycle_music(); _refresh())
	_reset_btn = mk.call(Color(0.6, 0.65, 0.75), func(): GameState.cycle_camera_default(); _refresh())
	# Güncelleme denetimi AYARLAR içinde (sahip 2026-12-04)
	_update_btn = _menu_button("GÜNCELLEME DENETLE  ·  SÜRÜM %s" % GameState.VERSION_NAME, 28, Vector2(660, 90), Color(0.3, 0.6, 1.0))
	_update_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_update_btn.pressed.connect(func(): _updater.check_manual())
	_settings.add_child(_update_btn)
	var back := _menu_button("GERİ", 30, Vector2(660, 80), Color(0.75, 0.8, 0.9))
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.pressed.connect(_close_settings)
	_settings.add_child(back)

func _open_settings() -> void:
	_menu_col.visible = false
	_settings.visible = true
	_refresh()
	_track_btn.grab_focus()

func _close_settings() -> void:
	_settings.visible = false
	_menu_col.visible = true
	_refresh()
	_settings_btn.grab_focus()

func _on_input_mode(pad: bool) -> void:
	if pad and get_viewport().gui_get_focus_owner() == null:
		_first_btn.grab_focus()

func _menu_button(text: String, size_px: int, min_size: Vector2, accent: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	RaceHUD.style_button(b, size_px, accent)
	# Dokunmatik ekranda ve gamepad odağında belirgin, yüksek kontrastlı butonlar.
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.025, 0.045, 0.075, 0.96)
	normal.border_color = accent.darkened(0.12)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(13)
	normal.content_margin_left = 22
	normal.content_margin_right = 18
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	var hover := StyleBoxFlat.new()
	hover.bg_color = accent.darkened(0.72)
	hover.border_color = accent.lightened(0.18)
	hover.set_border_width_all(3)
	hover.set_corner_radius_all(13)
	hover.content_margin_left = 22
	hover.content_margin_right = 18
	hover.content_margin_top = 10
	hover.content_margin_bottom = 10
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = accent.darkened(0.48)
	pressed.border_color = accent
	pressed.set_border_width_all(3)
	pressed.set_corner_radius_all(13)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	return b

func _refresh() -> void:
	_laps_btn.text = "TUR\n%d" % GameState.laps
	_rivals_btn.text = "RAKİP\n%d" % GameState.rivals
	_weather_btn.text = "HAVA\n" + GameState.weather_name()
	_track_btn.text = "PİST\n" + GameState.track_name()
	_tod_btn.text = "SAAT\n" + GameState.tod_name()
	_quality_btn.text = "GRAFİK\n" + GameState.quality_name()
	_pad_btn.text = "KONTROL\n" + GameState.control_name()
	_control_btn.text = "VİTES\n" + GameState.gearbox_name()
	_sens_btn.text = "HASSASİYET\n" + GameState.sens_name()
	_assist_btn.text = "SÜRÜŞ YARDIMI\n" + GameState.assist_name()
	_music_btn.text = "MÜZİK\n" + GameState.music_name()
	_reset_btn.text = "KAMERA\n" + ChaseCamera.MODE_NAMES[clampi(GameState.camera_mode, 0, ChaseCamera.MODE_NAMES.size() - 1)]
	_daily_refresh()
	_lv_label.text = "SÜRÜCÜ SV %d" % GameState.driver_level()
	_xp_bar.value = GameState.level_progress()
	_money_label.text = GameState.format_money(GameState.money) + " ₺"
	_star_label.text = "★ %d / %d" % [GameState.total_stars(), GameState.CAREER.size() * 3]
	var done := 0
	for ev in GameState.CAREER:
		if int(GameState.career_stars.get(ev["id"], 0)) > 0:
			done += 1
	_career_desc.text = "%d / %d etkinlik  ·  4 kademe  ·  düello  ·  zamana karşı" % [done, GameState.CAREER.size()]
	_race_desc.text = "%s  ·  %d tur  ·  %d rakip  ·  %s  ·  %s" % [GameState.track_name(), GameState.laps, GameState.rivals, _low(GameState.tod_name()), GameState.format_time(GameState.best_for(GameState.track_id)[0])]
	var car := GameState.car()
	_car_name.text = car["name"]
	_car_class.text = car["class"]
	_car_desc.text = car["desc"]
	var r := CarCatalog.ratings(GameState.car_stats())
	for k in _car_bars:
		_car_bars[k].value = r[k]

func _daily_refresh() -> void:
	GameState.check_daily()
	for i in mini(3, GameState.daily.size()):
		var t: Dictionary = GameState.daily[i]
		var pr := GameState.daily_progress(t)
		var r := int(GameState.daily_def(t["id"])["reward"])
		_daily_lines[i].text = "%s  %s   %d%%   +%s ₺" % ["✔" if t["done"] else "○", GameState.daily_text(t), int(pr * 100.0), GameState.format_money(r)]
		_daily_lines[i].add_theme_color_override("font_color", Color(0.6, 1.0, 0.7) if t["done"] else Color(0.88, 0.9, 0.96))

func _cycle_laps() -> void:
	var opts := [1, 3, 5]
	GameState.laps = opts[(opts.find(GameState.laps) + 1) % opts.size()]
	_refresh()

func _cycle_rivals() -> void:
	GameState.rivals = (GameState.rivals % 5) + 1
	_refresh()

# ---- Garaj ------------------------------------------------------------------------------------------------

func _label(text: String, size_px: int, color := Color.WHITE, weight := 800, italic := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", GameState.ui_font(weight, italic))
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	return l

func _build_garage(root: Control) -> void:
	_garage = VBoxContainer.new()
	_garage.position = Vector2(90, 50)
	_garage.size = Vector2(820, 980)
	_garage.add_theme_constant_override("separation", 12)
	_garage.visible = false
	root.add_child(_garage)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	_garage.add_child(top)
	top.add_child(_label("GARAJ", 64, Color(1.0, 0.85, 0.25), 900, true))
	_g_money = _label("", 40, Color(0.5, 1.0, 0.6), 900, true)
	_g_money.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_g_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_g_money)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 14)
	_garage.add_child(nav)
	_g_prev = _menu_button("◀", 40, Vector2(96, 96), Color(0.43, 0.91, 1.0))
	_g_prev.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_g_prev.pressed.connect(func(): _view(-1))
	nav.add_child(_g_prev)
	var namebox := VBoxContainer.new()
	namebox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(namebox)
	_g_name = _label("", 50, Color.WHITE, 900, true)
	_g_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	namebox.add_child(_g_name)
	_g_desc = _label("", 22, Color(0.7, 0.76, 0.88), 600)
	_g_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_g_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_g_desc.custom_minimum_size = Vector2(560, 0)
	namebox.add_child(_g_desc)
	var next := _menu_button("▶", 40, Vector2(96, 96), Color(0.43, 0.91, 1.0))
	next.alignment = HORIZONTAL_ALIGNMENT_CENTER
	next.pressed.connect(func(): _view(1))
	nav.add_child(next)
	for k in ["HIZ", "İVME", "YOL TUTUŞ", "NİTRO"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		_garage.add_child(row)
		var l := _label(k, 26, Color(0.85, 0.88, 0.95), 800)
		l.custom_minimum_size = Vector2(200, 0)
		row.add_child(l)
		var bar := ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 1.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(580, 22)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.1, 0.12, 0.18, 0.9)
		bg.set_corner_radius_all(11)
		var fg := StyleBoxFlat.new()
		fg.bg_color = Color(1.0, 0.45, 0.15)
		fg.set_corner_radius_all(11)
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fg)
		row.add_child(bar)
		_g_bars[k] = bar
	_g_action = _menu_button("", 40, Vector2(820, 96), Color(1.0, 0.38, 0.14))
	_g_action.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_g_action.pressed.connect(_garage_action)
	_garage.add_child(_g_action)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 12)
	_garage.add_child(srow)
	for key in ["paint", "rim", "wing", "neon", "livery", "lcolor"]:
		if key == "livery":
			srow = HBoxContainer.new()
			srow.add_theme_constant_override("separation", 12)
			_garage.add_child(srow)
		var b := _menu_button("", 22, Vector2(196 if key not in ["livery", "lcolor"] else 404, 72), Color(0.8, 0.85, 0.95) if key not in ["livery", "lcolor"] else Color(1.0, 0.45, 0.85))
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(func(): _style(key))
		srow.add_child(b)
		_g_style[key] = b
	var urow := HBoxContainer.new()
	urow.add_theme_constant_override("separation", 12)
	_garage.add_child(urow)
	for part in ["motor", "nitro", "lastik"]:
		var b2 := _menu_button("", 21, Vector2(265, 86), Color(0.5, 1.0, 0.6))
		b2.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b2.pressed.connect(func(): _upgrade(part))
		urow.add_child(b2)
		_g_upg[part] = b2
	var back := _menu_button("GERİ", 30, Vector2(820, 76), Color(0.75, 0.8, 0.9))
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.pressed.connect(_close_garage)
	_garage.add_child(back)

func _open_garage() -> void:
	_view_idx = CarCatalog.index_of(GameState.car_id)
	_menu_col.visible = false
	_garage.visible = true
	_garage_refresh()
	_rebuild_car()
	_place_camera()
	_g_action.grab_focus()

func _close_garage() -> void:
	_garage.visible = false
	_menu_col.visible = true
	_rebuild_car()
	_place_camera()
	_refresh()
	_garage_btn.grab_focus()

# ---- Kol testi (sahip 2026-11-29: TV'de kol hiç tepki vermiyor) ---------------------------------------------
var _diag: Label
var _diag_last := "—"

func _build_diag(root: Control) -> void:
	_diag = Label.new()
	_diag.add_theme_font_override("font", GameState.ui_font(700))
	_diag.add_theme_font_size_override("font_size", 22)
	_diag.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_diag.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_diag.add_theme_constant_override("outline_size", 6)
	_diag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_diag.position = Vector2(1000, 990)
	_diag.size = Vector2(880, 70)
	root.add_child(_diag)
	_diag_refresh()

func _diag_refresh() -> void:
	if _diag == null:
		return
	var pads := Input.get_connected_joypads()
	var names := []
	for d in pads:
		names.append("%d:%s" % [d, Input.get_joy_name(d)])
	_diag.text = GameState.GAME_NAME + " %s  ·  KOL: %s\nSON GİRİŞ: %s" % [GameState.VERSION_NAME, "bağlı değil" if pads.is_empty() else ", ".join(names), _diag_last]

func _input(event: InputEvent) -> void:
	var t := ""
	if event is InputEventJoypadButton and event.pressed:
		t = "kol %d tuş %d" % [event.device, event.button_index]
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		t = "kol %d eksen %d %.1f" % [event.device, event.axis, event.axis_value]
	elif event is InputEventKey and event.pressed:
		t = "tuş %s (cihaz %d)" % [OS.get_keycode_string(event.keycode), event.device]
	if t != "":
		_diag_last = t
		_diag_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if _garage != null and _garage.visible and event.is_action_pressed("ui_cancel"):
		_close_garage()
		get_viewport().set_input_as_handled()
	elif _settings != null and _settings.visible and event.is_action_pressed("ui_cancel"):
		_close_settings()
		get_viewport().set_input_as_handled()
	elif _ach != null and _ach.visible and event.is_action_pressed("ui_cancel"):
		_close_ach()
		get_viewport().set_input_as_handled()
	elif _career != null and _career.visible and event.is_action_pressed("ui_cancel"):
		_close_career()
		get_viewport().set_input_as_handled()

func _view(d: int) -> void:
	_view_idx = posmod(_view_idx + d, CarCatalog.CARS.size())
	_garage_refresh()
	_rebuild_car()

func _garage_action() -> void:
	var id: String = CarCatalog.CARS[_view_idx]["id"]
	if GameState.owns(id):
		GameState.select_car(id)
	elif not GameState.buy_car(id):
		_g_desc.text = "Yeterli paran yok. Yarış kazanarak para kazan."
		return
	_garage_refresh()
	_rebuild_car()

func _style(key: String) -> void:
	var id: String = CarCatalog.CARS[_view_idx]["id"]
	if not GameState.owns(id):
		return
	GameState.cycle_style(key, id)
	_garage_refresh()
	_rebuild_car()

func _upgrade(part: String) -> void:
	var id: String = CarCatalog.CARS[_view_idx]["id"]
	if not GameState.owns(id):
		return
	if not GameState.buy_upgrade(part, id):
		_g_desc.text = "Yeterli paran yok ya da parça en üst seviyede."
		return
	_garage_refresh()

func _garage_refresh() -> void:
	var car: Dictionary = CarCatalog.CARS[_view_idx]
	var id: String = car["id"]
	var owned := GameState.owns(id)
	var cfg := GameState.car_cfg(id)
	_g_money.text = GameState.format_money(GameState.money) + " ₺"
	_g_name.text = "%s   [%s]" % [car["name"], car["class"]]
	_g_desc.text = car["desc"]
	var r := CarCatalog.ratings(GameState.car_stats(id))
	for k in _g_bars:
		_g_bars[k].value = r[k]
	if GameState.car_id == id:
		_g_action.text = "✔ KULLANILIYOR"
	elif owned:
		_g_action.text = "BU ARACI SEÇ"
	else:
		_g_action.text = "SATIN AL   %s ₺" % GameState.format_money(int(car["price"]))
	_g_style["paint"].text = "RENK\n" + GameState.PAINTS[int(cfg["paint"]) % GameState.PAINTS.size()]["name"].to_upper()
	_g_style["rim"].text = "JANT\n" + CarCatalog.RIMS[int(cfg["rim"]) % CarCatalog.RIMS.size()]["name"]
	_g_style["wing"].text = "KANAT\n" + CarCatalog.WINGS[int(cfg["wing"]) % CarCatalog.WINGS.size()]
	_g_style["neon"].text = "NEON\n" + CarCatalog.NEONS[int(cfg["neon"]) % CarCatalog.NEONS.size()]["name"]
	_g_style["livery"].text = "KAPLAMA\n" + CarCatalog.LIVERIES[int(cfg.get("livery", 0)) % CarCatalog.LIVERIES.size()]
	_g_style["lcolor"].text = "KAPLAMA RENGİ\n" + CarCatalog.LIVERY_COLORS[int(cfg.get("lcolor", 0)) % CarCatalog.LIVERY_COLORS.size()]["name"]
	for key in _g_style:
		_g_style[key].disabled = not owned
	for part in _g_upg:
		var lvl := int(cfg.get(part, 0))
		var nm: String = CarCatalog.UPGRADES[part]["name"]
		var bars := "■".repeat(lvl) + "□".repeat(CarCatalog.MAX_LEVEL - lvl)
		_g_upg[part].text = "%s %s\n%s" % [nm, bars, "EN ÜST" if lvl >= CarCatalog.MAX_LEVEL else GameState.format_money(GameState.upgrade_price(part, id)) + " ₺"]
		_g_upg[part].disabled = not owned or lvl >= CarCatalog.MAX_LEVEL

func _cycle_quality() -> void:
	GameState.cycle_quality()
	GameState.apply_quality(get_viewport())
	_refresh()

static func _low(t: String) -> String:
	return t.replace("I", "ı").replace("İ", "i").to_lower()

const TIPS := [
	"Rakibin arkasında kal: DRAFT ile güç ve son hız artar.",
	"Virajdan duvara değmeden çık: HASSAS puan kazanırsın.",
	"Manuel viteste ışıklar kırmızıyken vites at: MÜKEMMEL VİTES.",
	"Yağmurda fren mesafesi uzar; virajdan önce erken fren yap.",
	"Polisten kaçmak için 140 m uzaklaş ve orada kal.",
	"Garajda motor, nitro ve lastik yükselt; sınıfın yükselsin.",
	"Çarpmalar araçta göçük ve çizik bırakır. Temiz sür!",
	"KAMERA ya da RB ile araç içi kameraya geç.",
	"Kariyer yıldızları yeni kademeleri açar.",
]

## 3.0 yükleme ekranı: pist, mod ve ipucu; yarış sahnesi kurulurken görünür
func _go_race(title: String) -> void:
	var ld := CanvasLayer.new()
	ld.layer = 40
	add_child(ld)
	var bg := ColorRect.new()
	bg.color = Color(0.008, 0.01, 0.02)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	ld.add_child(bg)
	var stripe := ColorRect.new()
	stripe.color = Color(1.0, 0.36, 0.14)
	stripe.position = Vector2(96, 600)
	stripe.size = Vector2(10, 150)
	ld.add_child(stripe)
	var lt := _label(title, 84, Color.WHITE, 900, true)
	lt.position = Vector2(132, 590)
	ld.add_child(lt)
	var info := "%s PİSTİ  ·  %s  ·  %s" % [GameState.track_name(GameState.race_track()), GameState.tod_name(GameState.race_tod()), GameState.weather_name() if GameState.career_event < 0 else GameState.WEATHER_NAMES[GameState.race_weather()]]
	var li := _label(info, 34, Color(0.72, 0.8, 0.92), 800, true)
	li.position = Vector2(136, 700)
	ld.add_child(li)
	var tip := _label("İPUCU: " + TIPS[randi() % TIPS.size()], 30, Color(1.0, 0.8, 0.4), 700, false)
	tip.position = Vector2(96, 930)
	ld.add_child(tip)
	var lo := _label("YÜKLENİYOR…", 30, Color(0.6, 0.65, 0.75), 800, true)
	lo.position = Vector2(1560, 990)
	ld.add_child(lo)
	var brand := _label("F-SPEED", 44, Color(1.0, 0.36, 0.14), 900, true)
	brand.position = Vector2(1640, 60)
	ld.add_child(brand)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/Race.tscn")

func _start(mode: String) -> void:
	# Kol bağlı değilken de yarış sahnesi açılabilsin; kullanıcı kolu oyun sırasında bağlayabilir.
	# Sürüş girdileri yine yalnızca Bluetooth gamepad üzerinden gelir.
	if Input.get_connected_joypads().is_empty():
		_diag_last = "KOL BAĞLI DEĞİL - YARIŞ AÇILIYOR"
	else:
		_diag_last = "GAMEPAD HAZIR"
	_diag_refresh()
	GameState.mode = mode
	GameState.career_event = -1
	_go_race({GameState.MODE_RACE: "HIZLI YARIŞ", GameState.MODE_FREE: "SERBEST SÜRÜŞ", GameState.MODE_CHASE: "KOVALAMACA", GameState.MODE_TIME: "ZAMANA KARŞI", GameState.MODE_DRIFT: "DRİFT YARIŞMASI", GameState.MODE_ELIM: "ELEME"}.get(mode, "YARIŞ"))

# ---- Başarımlar ve istatistik (3.1.0) ---------------------------------------------------------------------

func _build_ach(root: Control) -> void:
	_ach = VBoxContainer.new()
	_ach.position = Vector2(72, 50)
	_ach.size = Vector2(1060, 980)
	_ach.add_theme_constant_override("separation", 10)
	_ach.visible = false
	root.add_child(_ach)
	_ach_head = _label("BAŞARIMLAR", 56, Color(0.55, 1.0, 0.6), 900, true)
	_ach.add_child(_ach_head)
	_ach_stats = _label("", 24, Color(0.75, 0.8, 0.9), 700)
	_ach.add_child(_ach_stats)
	_ach_grid = GridContainer.new()
	_ach_grid.columns = 2
	_ach_grid.add_theme_constant_override("h_separation", 12)
	_ach_grid.add_theme_constant_override("v_separation", 8)
	_ach.add_child(_ach_grid)
	for a in Achievements.LIST:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(520, 62)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.02, 0.035, 0.065, 0.8)
		sb.set_corner_radius_all(10)
		sb.border_width_left = 6
		sb.content_margin_left = 18
		sb.content_margin_top = 4
		p.add_theme_stylebox_override("panel", sb)
		var l := _label("", 22, Color.WHITE, 800)
		p.add_child(l)
		p.set_meta("label", l)
		p.set_meta("style", sb)
		p.set_meta("id", a["id"])
		_ach_grid.add_child(p)
	_ach_back = _menu_button("GERİ", 30, Vector2(1052, 72), Color(0.75, 0.8, 0.9))
	_ach_back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ach_back.pressed.connect(_close_ach)
	_ach.add_child(_ach_back)

func _ach_refresh() -> void:
	GameState.check_achievements()
	_ach_head.text = "BAŞARIMLAR   %d / %d" % [Achievements.count(GameState), Achievements.LIST.size()]
	var drift_rec := 0
	for k in GameState.drift_best:
		drift_rec = maxi(drift_rec, int(GameState.drift_best[k]))
	_ach_stats.text = "Galibiyet %d / %d yarış  ·  En yüksek %d km/s  ·  Toplam %.1f km  ·  Drift rekoru %s  ·  Yakın geçiş %d" % [GameState.wins, GameState.races, int(GameState.top_kmh), GameState.total_km, GameState.format_money(drift_rec), GameState.near_misses]
	for p in _ach_grid.get_children():
		var a := Achievements.by_id(p.get_meta("id"))
		var done := GameState.achievements.has(a["id"])
		var l: Label = p.get_meta("label")
		l.text = "%s %s   +%s ₺\n%s" % ["✔" if done else "○", a["name"], GameState.format_money(int(a["reward"])), a["desc"]]
		l.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7) if done else Color(0.75, 0.78, 0.85))
		var sb: StyleBoxFlat = p.get_meta("style")
		sb.border_color = Color(0.45, 1.0, 0.55) if done else Color(0.35, 0.38, 0.45)

func _open_ach() -> void:
	_menu_col.visible = false
	_car_card.visible = false
	_ach.visible = true
	_ach_refresh()
	_ach_back.grab_focus()

func _close_ach() -> void:
	_ach.visible = false
	_menu_col.visible = true
	_car_card.visible = true
	_refresh()
	_ach_btn.grab_focus()

# ---- Kariyer (SHIFT tarzı kademeler; yıldızlarla açılır) -----------------------------------------------------

func _build_career(root: Control) -> void:
	_career = VBoxContainer.new()
	_career.position = Vector2(110, 70)
	_career.size = Vector2(760, 920)
	_career.add_theme_constant_override("separation", 12)
	_career.visible = false
	root.add_child(_career)
	_c_head = _label("KARİYER", 60, Color(1.0, 0.38, 0.14), 900, true)
	_career.add_child(_c_head)
	var tr := HBoxContainer.new()
	tr.add_theme_constant_override("separation", 12)
	_career.add_child(tr)
	for i in GameState.TIERS.size():
		var b := _menu_button("K%d" % (i + 1), 28, Vector2(142, 76), Color(1.0, 0.85, 0.25))
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var ti := i
		b.pressed.connect(func(): _c_tier = ti; _career_refresh())
		tr.add_child(b)
		_c_tiers.append(b)
	_c_info = _label("", 28, Color(0.75, 0.8, 0.9), 800, true)
	_career.add_child(_c_info)
	for k in 4:
		var b := _menu_button("", 25, Vector2(760, 112), Color(1.0, 0.38, 0.14))
		var kk := k
		b.pressed.connect(func(): _start_event(kk))
		_career.add_child(b)
		_c_events.append(b)
	var back := _menu_button("GERİ", 30, Vector2(760, 76), Color(0.75, 0.8, 0.9))
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.pressed.connect(_close_career)
	_career.add_child(back)

func _tier_events(tier: int) -> Array:
	var out := []
	for i in GameState.CAREER.size():
		if int(GameState.CAREER[i]["tier"]) == tier:
			out.append(i)
	return out

func _career_refresh() -> void:
	_c_head.text = "KARİYER   ★ %d / %d" % [GameState.total_stars(), GameState.CAREER.size() * 3]
	var tier: Dictionary = GameState.TIERS[_c_tier]
	var open := GameState.tier_unlocked(_c_tier)
	_c_info.text = tier["name"] + ("" if open else "   ·   KİLİTLİ: %d ★ gerekli" % int(tier["need"]))
	for i in _c_tiers.size():
		_c_tiers[i].text = "K%d" % (i + 1) if GameState.tier_unlocked(i) else "K%d  ★%d" % [i + 1, int(GameState.TIERS[i]["need"])]
	var evs := _tier_events(_c_tier)
	var types := {"race": "YARIŞ", "duel": "DÜELLO", "time": "ZAMANA KARŞI", "drift": "DRİFT", "elim": "ELEME"}
	for k in _c_events.size():
		var b: Button = _c_events[k]
		if k >= evs.size():
			b.visible = false
			continue
		b.visible = true
		var ev: Dictionary = GameState.CAREER[evs[k]]
		var st := int(GameState.career_stars.get(ev["id"], 0))
		var goal := ""
		match ev["type"]:
			"time": goal = "altın %s" % GameState.format_time(ev["times"][2])
			"drift": goal = "altın %s puan" % GameState.format_money(int(ev["scores"][2]))
			"elim": goal = "%d rakip · son kalan ol" % int(ev["rivals"])
			_: goal = "%d rakip · %d puan" % [int(ev["rivals"]), int(ev["pts"])]
		# Zamana karşı her zaman MERKEZ'de (hedef süreler ona göre); diğerlerinde pist adı yazılır
		b.text = "%s   %s\n%s%s · %s · %s%s · %s ₺" % ["★".repeat(st) + "☆".repeat(3 - st), ev["name"], types[ev["type"]],
			"" if ev["type"] == "time" else " · " + GameState.track_name(int(ev.get("track", 0))), "HER 25 SN" if ev["type"] == "elim" else "%d TUR" % int(ev["laps"]), goal,
			(" · " + GameState.WEATHER_NAMES[int(ev["weather"])] if int(ev["weather"]) > 0 else "") + (" · AKŞAM" if int(ev.get("tod", 0)) == GameState.TOD_DUSK else ""),
			GameState.format_money(int(ev["reward"]))]
		b.disabled = not open

func _open_career() -> void:
	_c_tier = 0
	for i in GameState.TIERS.size():
		if GameState.tier_unlocked(i):
			_c_tier = i
	_menu_col.visible = false
	_career.visible = true
	_career_refresh()
	if _c_events[0].disabled:
		_c_tiers[_c_tier].grab_focus()
	else:
		_c_events[0].grab_focus()

func _close_career() -> void:
	_career.visible = false
	_menu_col.visible = true
	_refresh()
	_career_btn.grab_focus()

func _start_event(k: int) -> void:
	var evs := _tier_events(_c_tier)
	if k >= evs.size() or not GameState.tier_unlocked(_c_tier):
		return
	GameState.career_event = evs[k]
	GameState.mode = {"drift": GameState.MODE_DRIFT, "elim": GameState.MODE_ELIM}.get(GameState.CAREER[evs[k]]["type"], GameState.MODE_RACE)
	_go_race(GameState.event()["name"])
