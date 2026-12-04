extends Node3D
## Ana menü: neon ışıklı showroom'da dönen araç; YARIŞ, SERBEST SÜRÜŞ, TUR, RAKİP, RENK, GRAFİK.

var _car_root: Node3D
var _car_paint: StandardMaterial3D
var _cam: Camera3D
var _angle := 0.0
var _quality_btn: Button
var _control_btn: Button
var _sens_btn: Button
var _assist_btn: Button
var _laps_btn: Button
var _rivals_btn: Button
var _weather_btn: Button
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
# Kariyer (SHIFT 2.0.0)
var _career: VBoxContainer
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
	we.environment = e
	add_child(we)
	# Parlak zemin ve neon halkalar
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.03, 0.035, 0.05)
	fm.roughness = 0.08
	fm.metallic = 0.4
	floor_mi.material_override = fm
	add_child(floor_mi)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.6
	cm.bottom_radius = 3.7
	cm.height = 0.12
	cm.radial_segments = 96
	disc.mesh = cm
	disc.material_override = Track.pbr(Color(0.06, 0.065, 0.08), 0.2, 0.8)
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
	_car_root.position = Vector3(1.6, 0, 0)

func _place_camera() -> void:
	if _garage != null and _garage.visible:
		# Garaj: araç sağ yarıda, daha yakın ve büyük
		_cam.position = Vector3(-0.6, 2.3, 10.6)
		_cam.look_at(Vector3(-1.6, 0.45, 0), Vector3.UP)
		return
	_cam.position = Vector3(-1.5, 2.2, 10.8)
	_cam.look_at(Vector3(0.6, 0.7, 0), Vector3.UP)

func _process(delta: float) -> void:
	_angle += delta * 0.35
	_car_root.rotation.y = _angle

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var grad := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.01, 0.015, 0.03, 0.92))
	g.set_color(1, Color(0.01, 0.015, 0.03, 0.0))
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	grad.texture = gt
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	grad.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	grad.size = Vector2(1100, 1080)
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(grad)

	# Premium yarış menüsü: cam görünümlü koyu panel ve ince neon çerçeve
	var panel := PanelContainer.new()
	panel.position = Vector2(72, 48)
	panel.size = Vector2(850, 980)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.012, 0.02, 0.038, 0.91)
	panel_style.border_color = Color(0.22, 0.82, 1.0, 0.42)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(28)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.68)
	panel_style.shadow_size = 24
	panel_style.shadow_offset = Vector2(8, 10)
	panel.add_theme_stylebox_override("panel", panel_style)
	root.add_child(panel)

	var col := VBoxContainer.new()
	_menu_col = col
	col.position = Vector2(110, 78)
	col.size = Vector2(760, 900)
	col.add_theme_constant_override("separation", 14)
	root.add_child(col)
	var title := RichTextLabel.new()
	title.bbcode_enabled = true
	title.fit_content = true
	title.scroll_active = false
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.custom_minimum_size = Vector2(760, 170)
	title.add_theme_font_override("normal_font", GameState.ui_font(900, true))
	title.add_theme_font_size_override("normal_font_size", 116)
	var nm: PackedStringArray = GameState.GAME_NAME.split(" ")
	title.text = "%s [color=#ff5a24]%s[/color]" % [nm[0], " ".join(nm.slice(1))] if nm.size() > 1 else GameState.GAME_NAME
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title)
	var sub := Label.new()
	sub.text = "GECE PİST YARIŞI · SHIFT"
	sub.add_theme_font_override("font", GameState.ui_font(800, true))
	sub.add_theme_font_size_override("font_size", 36)
	sub.add_theme_color_override("font_color", Color(0.43, 0.91, 1.0))
	col.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	col.add_child(spacer)
	_career_btn = _menu_button("KARİYER", 52, Vector2(620, 104), Color(1.0, 0.38, 0.14))
	_first_btn = _career_btn
	_career_btn.pressed.connect(_open_career)
	_career_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(_career_btn)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 14)
	col.add_child(mrow)
	var race_btn := _menu_button("HIZLI YARIŞ", 26, Vector2(197, 88), Color(1.0, 0.62, 0.15))
	race_btn.pressed.connect(func(): _start(GameState.MODE_RACE))
	mrow.add_child(race_btn)
	var free_btn := _menu_button("SERBEST", 26, Vector2(197, 88), Color(0.43, 0.91, 1.0))
	free_btn.pressed.connect(func(): _start(GameState.MODE_FREE))
	mrow.add_child(free_btn)
	var chase_btn := _menu_button("KOVALAMACA", 24, Vector2(197, 88), Color(1.0, 0.3, 0.3))
	chase_btn.pressed.connect(func(): _start(GameState.MODE_CHASE))
	mrow.add_child(chase_btn)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	_laps_btn = _menu_button("", 26, Vector2(197, 80), Color(0.8, 0.85, 0.95))
	_laps_btn.pressed.connect(_cycle_laps)
	row.add_child(_laps_btn)
	_rivals_btn = _menu_button("", 26, Vector2(197, 80), Color(0.8, 0.85, 0.95))
	_rivals_btn.pressed.connect(_cycle_rivals)
	row.add_child(_rivals_btn)
	_weather_btn = _menu_button("", 26, Vector2(197, 80), Color(0.43, 0.91, 1.0))
	_weather_btn.pressed.connect(func(): GameState.cycle_weather(); _refresh())
	row.add_child(_weather_btn)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 14)
	col.add_child(row2)
	_garage_btn = _menu_button("GARAJ", 30, Vector2(197, 80), Color(1.0, 0.85, 0.25))
	_garage_btn.pressed.connect(_open_garage)
	row2.add_child(_garage_btn)
	_pad_btn = _menu_button("", 22, Vector2(197, 80), Color(1.0, 0.62, 0.15))
	_pad_btn.pressed.connect(func(): GameState.cycle_control(); _refresh())
	row2.add_child(_pad_btn)
	_quality_btn = _menu_button("", 22, Vector2(197, 80), Color(0.8, 0.85, 0.95))
	_quality_btn.pressed.connect(_cycle_quality)
	row2.add_child(_quality_btn)
	# Kontrol seçimi (sahip 2026-11-29): direksiyon simidi, jiroskop (telefonu yatır) ya da oyun kolu; ve hassasiyet
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 14)
	col.add_child(row3)
	_control_btn = _menu_button("", 22, Vector2(250, 80), Color(1.0, 0.62, 0.15))
	_control_btn.pressed.connect(func(): GameState.cycle_gearbox(); _refresh())
	row3.add_child(_control_btn)
	_sens_btn = _menu_button("", 22, Vector2(176, 80), Color(1.0, 0.62, 0.15))
	_sens_btn.pressed.connect(func(): GameState.cycle_sens(); _refresh())
	row3.add_child(_sens_btn)
	_assist_btn = _menu_button("", 22, Vector2(176, 80), Color(0.5, 1.0, 0.6))
	_assist_btn.pressed.connect(func(): GameState.cycle_assist(); _refresh())
	row3.add_child(_assist_btn)
	_stats = Label.new()
	_stats.add_theme_font_override("font", GameState.ui_font(700))
	_stats.add_theme_font_size_override("font_size", 28)
	_stats.add_theme_color_override("font_color", Color(0.75, 0.8, 0.9))
	col.add_child(_stats)
	var hint := Label.new()
	hint.text = "EKRAN: sol direksiyon · sağ GAZ / FREN / NİTRO / DRİFT   ·   KOL: sol analog · RT gaz · LT fren\nX nitro · LB el freni · RB kamera · D-pad ▲▼ manuel vites · Y kurtar · Start duraklat"
	hint.add_theme_font_override("font", GameState.ui_font(600))
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_color", Color(0.55, 0.6, 0.7))
	hint.visible = true
	col.add_child(hint)
	_build_garage(root)
	_build_career(root)
	_build_diag(root)
	_updater = Updater.new()
	add_child(_updater)
	_updater.closed.connect(func(): if _menu_col.visible: _update_btn.grab_focus())
	# Güncelleme düğmesi (sahip 2026-12-04: "güncelleme butonu da koy"): sağ üst
	_update_btn = _menu_button("GÜNCELLEME", 28, Vector2(330, 80), Color(0.3, 0.6, 1.0))
	_update_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_update_btn.position = Vector2(1550, 40)
	_update_btn.pressed.connect(func(): _updater.check_manual())
	root.add_child(_update_btn)
	if not TitleScreen.shown:
		var intro := TitleScreen.new()
		add_child(intro)
		intro.dismissed.connect(func(): _first_btn.grab_focus())
	Input.joy_connection_changed.connect(func(_d, _c): _diag_refresh())
	_refresh()
	if GameState.pad_active:
		_first_btn.call_deferred("grab_focus")
	GameState.input_mode_changed.connect(_on_input_mode)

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
	_laps_btn.text = "TUR: %d" % GameState.laps
	_rivals_btn.text = "RAKİP: %d" % GameState.rivals
	_quality_btn.text = "GRAFİK\n" + GameState.quality_name()
	_pad_btn.text = "KONTROL\n" + GameState.control_name()
	_weather_btn.text = GameState.weather_name()
	_control_btn.text = "VİTES\n" + GameState.gearbox_name()
	_sens_btn.text = "HASSASİYET\n" + GameState.sens_name()
	_assist_btn.text = "YARDIM\n" + GameState.assist_name()
	_stats.text = "SÜRÜCÜ SV %d · %s · ★ %d\n%s  ·  %s ₺  ·  En iyi tur %s" % [GameState.driver_level(), GameState.driver_style(), GameState.total_stars(),
		GameState.car()["name"], GameState.format_money(GameState.money), GameState.format_time(GameState.best_lap)]
	_career_btn.text = "KARİYER   ★ %d / %d" % [GameState.total_stars(), GameState.CAREER.size() * 3]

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
	for key in ["paint", "rim", "wing", "neon"]:
		var b := _menu_button("", 22, Vector2(196, 78), Color(0.8, 0.85, 0.95))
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
	get_tree().change_scene_to_file("res://scenes/Race.tscn")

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
		var b := _menu_button("K%d" % (i + 1), 30, Vector2(178, 76), Color(1.0, 0.85, 0.25))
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
	var types := {"race": "YARIŞ", "duel": "DÜELLO", "time": "ZAMANA KARŞI"}
	for k in _c_events.size():
		var b: Button = _c_events[k]
		if k >= evs.size():
			b.visible = false
			continue
		b.visible = true
		var ev: Dictionary = GameState.CAREER[evs[k]]
		var st := int(GameState.career_stars.get(ev["id"], 0))
		var goal := "altın %s" % GameState.format_time(ev["times"][2]) if ev["type"] == "time" else "%d rakip · hedef %d puan" % [int(ev["rivals"]), int(ev["pts"])]
		b.text = "%s   %s\n%s · %d TUR · %s%s · %s ₺" % ["★".repeat(st) + "☆".repeat(3 - st), ev["name"], types[ev["type"]], int(ev["laps"]), goal,
			" · YAĞMUR" if int(ev["weather"]) == 1 else "", GameState.format_money(int(ev["reward"]))]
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
	GameState.mode = GameState.MODE_RACE
	GameState.career_event = evs[k]
	get_tree().change_scene_to_file("res://scenes/Race.tscn")
