extends Node3D
## Ana menü: neon ışıklı showroom'da dönen araç; YARIŞ, SERBEST SÜRÜŞ, TUR, RAKİP, RENK, GRAFİK.

var _car_root: Node3D
var _car_paint: Material
var _cam: Camera3D
var _angle := 0.0
var _quality_btn: Button
var _control_btn: Button
var _sens_btn: Button
var _dead_btn: Button
var _ai_btn: Button
var _assist_btn: Button
var _kayma_btn: Button
var _ayna_btn: Button
var _direksiyon_btn: Button
var _cizgi_btn: Button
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
var _g_perf: Label
var _g_desc: Label
var _g_bars := {}
var _g_action: Button
var _g_style := {}
var _g_upg := {}
var _g_prev: Button
var _garage_btn: Button
var _steering_buttons: Array[Button] = []
var _update_btn: Button
var _updater: Updater
var _settings: VBoxContainer
var _settings_bg: ColorRect
var _garage_bg: ColorRect
var _settings_btn: Button
var _career_desc: RichTextLabel
var _race_desc: RichTextLabel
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
var _career: CareerMap
var _env: EnvPicker
var _env_mode := ""
var _env_back: Control
var _env_hidden: Array = []
const _MODE_TITLES := {"race": "HIZLI YARIŞ", "free": "SERBEST SÜRÜŞ", "chase": "KOVALAMACA", "time": "ZAMANA KARŞI", "drift": "DRİFT YARIŞMASI", "elim": "ELEME"}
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

func _ready() -> void:
	GameState.apply_quality(get_viewport())
	_build_scene()
	_build_ui()
	GameState.play_music("menu")

## 4.3 (sahip 2026-12-13, tasarım referansı): gün batımı gökyüzü, uzakta dağ silüeti ve ışıklı gökdelenler, ıslak parlak
## zemin (aracın ayna yansıması), sağda kırmızı neon ok bariyeri; araç ortada sağda, alçak 3/4 ön açıdan.
func _build_scene() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	sky.sky_material = FX.sky_material(GameState.TOD_DUSK)
	sky.sky_material.set_shader_parameter("sun_dir", Vector3(0.62, 0.035, -0.78).normalized())
	# 7.7 (sahip 2026-12-17 görseli): koyu lacivert gece gökyüzü, sağ ufukta dar turuncu gün batımı, mavi bulutlar
	sky.sky_material.set_shader_parameter("top_color", Color(0.012, 0.025, 0.08))
	sky.sky_material.set_shader_parameter("mid_color", Color(0.05, 0.07, 0.17))
	sky.sky_material.set_shader_parameter("horizon_color", Color(0.11, 0.12, 0.28))
	sky.sky_material.set_shader_parameter("glow_energy", 0.5)
	sky.sky_material.set_shader_parameter("cloud_color", Color(0.1, 0.12, 0.22))
	sky.sky_material.set_shader_parameter("sun_size", 0.025)
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.3
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.95
	e.glow_enabled = true
	e.glow_intensity = 0.8
	e.glow_hdr_threshold = 0.95
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.fog_enabled = true
	e.fog_light_color = Color(0.1, 0.12, 0.22)
	e.fog_density = 0.0035
	e.fog_sky_affect = 0.0
	we.environment = e
	_ortam = e
	add_child(we)
	# Islak zemin: yarı saydam koyu asfalt; altında aracın ayna kopyası yansıma gibi görünür
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2000, 2000)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.015, 0.018, 0.026)
	fm.albedo_color.a = 1.0 if GameState.low_gpu else 0.72
	fm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if GameState.low_gpu else BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.roughness = 0.12
	fm.metallic = 0.0
	fm.metallic_specular = 0.2
	floor_mi.material_override = fm
	add_child(floor_mi)
	_yer = floor_mi
	_build_showroom()
	_car_root = Node3D.new()
	add_child(_car_root)
	_rebuild_car()
	# 8.4: açılış ekranı sahibin resmi olduğundan 3B yan araç dizisi kurulmaz (_build_side_cars)
	# Işıklar: soğuk anahtar ışık, sıcak arka kontur (gün batımı), kırmızı ve mavi neon dolgular
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-20), deg_to_rad(160), 0)
	sun.light_color = Color(1.0, 0.6, 0.42)
	sun.light_energy = 0.55
	_gun = sun
	# 7.7: sıradaki tüm araçları aydınlatan geniş soğuk ön ışık (ay ışığı / sokak lambası)
	var front := DirectionalLight3D.new()
	front.rotation = Vector3(deg_to_rad(-30), deg_to_rad(-6), 0)
	front.light_color = Color(0.62, 0.72, 1.0)
	front.light_energy = 0.8
	front.shadow_enabled = false
	add_child(front)
	_on_isik = front
	sun.shadow_enabled = not GameState.low_gpu
	add_child(sun)
	for p in [[Vector3(-3.0, 5.0, 7.5), Color(0.85, 0.92, 1.0), 1.0]]:
		var l := SpotLight3D.new()
		l.position = p[0]
		l.light_color = p[1]
		l.light_energy = p[2]
		l.spot_range = 22.0
		l.spot_angle = 38.0
		l.shadow_enabled = false
		add_child(l)
		l.look_at(Vector3(1.6, 0.6, -0.4), Vector3.UP)
	_cam = Camera3D.new()
	_cam.fov = 34.0
	add_child(_cam)
	_cam.make_current()
	_place_camera()
	_set_showroom(true)  # 8.6: yarış menüsünde de stüdyo; düz dağ silueti ve ok levhası kalktı

var _gun: DirectionalLight3D
var _on_isik: DirectionalLight3D
var _ortam: Environment
var _gok_acik: Sky
var _showroom: Node3D
const CAR_POS := Vector3(1.6, 0, -0.4)

## 4.4 garaj showroom'u (sahip: "karanlık, lüks ve modern showroom, zeminde yansıma, sinematik ışık"): aracın etrafında
## koyu silindir duvar, yerde kırmızı ışıklı döner platform, tavanda halka ışıklar, duvarda dikey ışık panelleri.
## Garajda ve yarış menüsünde görünür; zemin ve araç yansıması ana sahneyle ortaktır.
func _build_showroom() -> void:
	_showroom = Node3D.new()
	_showroom.position = CAR_POS
	_showroom.visible = false
	add_child(_showroom)
	# 8.8: aydınlık stüdyo (F-SPEED Chroma 9.6.0'dan): ışık çizgili kavisli duvar, halkalı döner zemin; koyu araçlar da seçilir
	_st_duvar = ShaderMaterial.new()
	_st_duvar.shader = load("res://shaders/studyo.gdshader")
	_st_duvar.render_priority = -8
	var wall := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 12.0
	cm.bottom_radius = 12.0
	cm.height = 10.0
	cm.radial_segments = 128
	cm.cap_bottom = false
	cm.flip_faces = true  # 8.9: yalnız içten çizilir; uzun araçta kamera duvarın dışına çıkınca duvar aracın üstünü boyuyordu (simsiyah 6x6)
	wall.mesh = cm
	wall.material_override = _st_duvar
	wall.position.y = 5.0
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_showroom.add_child(wall)
	_st_zemin = ShaderMaterial.new()
	_st_zemin.shader = _st_duvar.shader
	_st_zemin.render_priority = 1
	_st_zemin.set_shader_parameter("turntable", true)
	_st_zemin.set_shader_parameter("mirror", not GameState.low_gpu)
	var plat := MeshInstance3D.new()
	var pcm := PlaneMesh.new()
	pcm.size = Vector2(25, 25)
	plat.mesh = pcm
	plat.material_override = _st_zemin
	plat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_showroom.add_child(plat)
	# Tavandan dar spot (sinematik üst ışık) ve kırmızı kontur ışığı
	var top := SpotLight3D.new()
	top.position = Vector3(0, 7.5, 0.5)
	top.rotation = Vector3(-PI * 0.5, 0, 0)
	top.spot_angle = 28.0
	top.spot_range = 12.0
	top.light_energy = 6.0
	top.light_color = Color(1.0, 0.96, 0.9)
	top.shadow_enabled = not GameState.low_gpu
	_showroom.add_child(top)
	_st_isik.clear()
	# 8.6: önden beyaz stüdyo ışığı; boya kendi renginde görünür
	for an: Array in [[Vector3(-5.0, 4.2, 6.5), 5.2], [Vector3(5.5, 2.6, 6.0), 2.6]]:  # 8.9: ışık azaldı, parlaklığı vernikteki yansıma verir
		var key := SpotLight3D.new()
		key.position = an[0]
		key.light_energy = an[1]
		key.light_color = Color(1.0, 0.985, 0.96)
		key.spot_range = 18.0
		key.spot_angle = 30.0
		_showroom.add_child(key)
		_st_isik.append(key)
		key.basis = Basis.looking_at(Vector3(0, 0.6, 0) - an[0], Vector3.UP)
	var rim := OmniLight3D.new()
	rim.position = Vector3(0, 1.2, -6.0)
	rim.light_color = Color("a1c3ff")
	rim.light_energy = 2.2
	rim.omni_range = 10.0
	_showroom.add_child(rim)
	_st_isik.append(top)
	_st_isik.append(rim)

func _set_showroom(on: bool) -> void:
	_showroom.visible = on
	_yer.visible = not on
	# 8.6: garajda stüdyo yansıması; arkadan gelen turuncu gün batımı ışığı zeminde leke yapıyordu
	_gun.visible = not on
	# 8.7: mavi ön ışık açık boyayı düz ve mat gösteriyordu; stüdyoda parlaklığı ışık kutularının yansıması verir
	_on_isik.light_energy = 0.25 if on else 0.8
	if _gok_acik == null:
		_gok_acik = _ortam.sky
	_ortam.sky = FX.studyo_gok() if on else _gok_acik
	_ortam.ambient_light_energy = 1.3 if on else 0.3

var _st_duvar: ShaderMaterial
var _st_zemin: ShaderMaterial
var _yer: MeshInstance3D  # açılış sahnesinin ıslak zemini (stüdyoda gizli)
var _kiyas := ""  # garaja girerken kullanılan araç; değerler ona göre kıyaslanır
var _st_isik: Array = []  # 8.8: stüdyo ışıkları [ana, yan, üst, kontur]
var _inceleme: GarajInceleme
var _serit := GarajSeridi.new()
var _odalar: Node

## 8.8: STÜDYO, BUZ, GÜN BATIMI ışığı (garaj incelemesi)
func studyo_isigi(k: int) -> void:
	if _st_isik.size() < 4:
		return
	var ana: Color = [Color(1.0, 0.985, 0.96), Color(0.76, 0.90, 1.0), Color(1.0, 0.76, 0.55)][k]
	_st_isik[0].light_color = ana
	_st_isik[1].light_color = ana
	_st_isik[2].light_color = [Color(1.0, 0.96, 0.9), Color(0.80, 0.93, 1.0), Color(1.0, 0.80, 0.62)][k]
	_st_isik[3].light_color = [Color("a1c3ff"), Color("4f98ff"), Color("ff713c")][k]
	_st_isik[3].light_energy = [2.2, 3.4, 3.8][k]
	var kenar: Vector3 = [Vector3(0.61, 0.79, 1.0), Vector3(0.27, 0.74, 1.0), Vector3(1.0, 0.51, 0.235)][k]
	_st_duvar.set_shader_parameter("tint", kenar)
	_st_zemin.set_shader_parameter("tint", kenar)

var _swap: Tween

## Garajda araç değişince: yeni araç yandan kayarak gelir
func _swap_anim(d: int) -> void:
	if _swap != null:
		_swap.kill()
	_car_root.position = CAR_POS + Vector3(-1.4 * d, 0, 0)
	_car_root.scale = Vector3.ONE * 0.92
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_swap = tw
	tw.tween_property(_car_root, "position", CAR_POS, 0.24)
	tw.tween_property(_car_root, "scale", Vector3.ONE, 0.24)

func _shown_car_id() -> String:
	if _garage != null and _garage.visible:
		return CarCatalog.CARS[_view_idx]["id"]
	return GameState.car_id

func _rebuild_car() -> void:
	for c in _car_root.get_children():
		c.free()
	var id := _shown_car_id()
	var car := CarCatalog.by_id(id)
	var style := GameState.style_for(id)
	var vis := Node3D.new()
	_car_root.add_child(vis)
	var body_node := Node3D.new()
	# Gövdeyi modelin aks yüksekliğine göre yere oturt.
	var wr := CarCatalog.wheel_r(car["body"])
	body_node.position.y = wr - CarCatalog.hub_height(car["body"])
	vis.add_child(body_node)
	var st2: Dictionary = style.duplicate()
	st2["interior"] = true
	var d := CarVisual.build(body_node, style["paint"], false, car["body"], st2)
	_car_paint = d["paint"]
	CarVisual.yansima_garaj(_car_paint)
	var L: float = car["body"]["L"]
	var W: float = car["body"]["W"]
	for spec in CarCatalog.wheel_specs(car["body"]):
		var w := Node3D.new()
		w.position = Vector3(spec[0] * W, wr, spec[1])
		CarVisual.build_wheel(w, wr, spec[0] > 0, style["rim"], int(car["body"].get("rim", 0)), car["body"])
		vis.add_child(w)
	vis.position.y = 0.0
	_headlight_pool(vis, car["body"])
	CarVisual.temas_golgesi(vis, car["body"], 0.021)
	if not (_garage != null and _garage.visible):
		_car_root.position = CAR_POS
	# 3.0 parlak zemin yansıması: aracın y=0,12 düzlemine göre ayna kopyası (yarı saydam zeminin altında)
	if not GameState.low_gpu:
		var mirror := Node3D.new()
		mirror.position.y = 0.0
		mirror.scale = Vector3(1, -1, 1)
		_car_root.add_child(mirror)
		var mvis := Node3D.new()
		mvis.position.y = 0.0
		mirror.add_child(mvis)
		var mbody := Node3D.new()
		mbody.position.y = wr - CarCatalog.hub_height(car["body"])
		mvis.add_child(mbody)
		CarVisual.yansima_garaj(CarVisual.build(mbody, style["paint"], false, car["body"], style)["paint"])
		for spec in CarCatalog.wheel_specs(car["body"]):
			var w2 := Node3D.new()
			w2.position = Vector3(spec[0] * W, wr, spec[1])
			CarVisual.build_wheel(w2, wr, spec[0] > 0, style["rim"], int(car["body"].get("rim", 0)), car["body"])
			mvis.add_child(w2)

func _place_camera() -> void:
	if _inceleme != null and _inceleme.acik:
		_inceleme._yerlestir()
		return
	if _garage != null and _garage.visible:
		# Garaj: araç sağ yarıda, daha yakın ve büyük
		# 7.1: araç sol menü ile sağ sütun arasındaki boşluğun ortasında
		# 8.6: uzun ve yüksek araçta kamera biraz geri çekilir
		var gov: Dictionary = CarCatalog.by_id(_shown_car_id())["body"]
		var boy := maxf(float(gov["L"]), 0.98)
		# 8.10: altı tekerli uzun kamyonetler de ekranı doldursun
		var k := minf(boy, 1.36) + maxf(boy - 1.36, 0.0) * 0.35 + maxf(float(gov["H"]) - 1.1, 0.0) * 0.35
		# 8.7: araç daha büyük ve SEÇ düğmesinin üstünde durur
		var hedef := Vector3(1.88, -0.12 + 0.10 * (k - 1.0), -0.4)
		_cam.position = hedef + Vector3(-1.30, 1.42, 7.9) * k
		_cam.look_at(hedef, Vector3.UP)
		return
	if _home_active:
		# 7.2 açılış ekranı: araç ortada, iki yanında sedan ve arazi aracı
		_cam.position = Vector3(CAR_POS.x, 1.7, 10.4)
		_cam.look_at(Vector3(CAR_POS.x, 0.5, -1.6), Vector3.UP)
		return
	# 4.3: alçak 3/4 ön açı; araç ekranın sağ ortasında (sol sütun ve alttaki YARIŞA BAŞLA ile çakışmaz)
	_cam.position = Vector3(-0.9, 1.35, 7.4)
	_cam.look_at(Vector3(0.75, 0.62, -0.4), Vector3.UP)

const MENU_YAW := -0.78
var _drag_yaw := 0.0
var _idle_t := 0.0

func _process(delta: float) -> void:
	_angle += delta
	_idle_t += delta
	# Ana sayfa ve garaj: sabit 3/4 duruş, hafif salınım; sürüklenince döner, bırakınca yavaşça geri gelir
	var incele := _inceleme != null and _inceleme.acik
	for dev in Input.get_connected_joypads():
		if incele:
			break
		var ax := Input.get_joy_axis(dev, JOY_AXIS_RIGHT_X)
		if absf(ax) > 0.2:
			_drag_yaw += ax * delta * 2.2
			_idle_t = 0.0
	if _idle_t > 2.5:
		_drag_yaw = lerpf(_drag_yaw, 0.0, 1.0 - exp(-delta * 1.2))
	_car_root.rotation.y = _inceleme.donus(delta) if incele else (HOME_YAW if _home_active and not (_garage != null and _garage.visible) else MENU_YAW) + _drag_yaw + sin(_angle * 0.4) * 0.06
	if _car_card:
		var home := _menu_col.visible
		_car_card.visible = home
		_menu_col_daily.visible = home
		_start_btn.visible = home
		_hints.visible = home
		var gar := _garage != null and _garage.visible
		# 7.2: YARIŞ ORTAMI ve KARİYER HARİTASI kendi üst barını çizer
		for sc in [get("_career"), get("_env")]:
			if sc is Control and (sc as Control).visible:
				gar = true
		_top_chips.visible = not gar
		if _diag:
			_diag.visible = not gar
	_home_tick()

var _start_btn: Button
var _top_chips: Control
var _hints: Control
const RED := Color(1.0, 0.16, 0.12)
const ORANGE_N := Color(1.0, 0.55, 0.12)

static func _tex(name: String) -> Texture2D:
	var path := "res://assets/ui/%s.png" % name
	return load(path) if ResourceLoader.exists(path) else null

## Neon çerçeveli eğik panel (tasarım referansı): koyu cam zemin, renkli kenar ve dış parlama
static func neon_box(accent: Color, glow := 10, bg := Color(0.02, 0.025, 0.04, 0.82), skew := 0.0, border := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = accent
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.45)
	sb.shadow_size = glow
	sb.skew = Vector2(skew, 0)
	sb.anti_aliasing = true
	return sb

## 4.3 ana sayfa (sahip 2026-12-13 tasarım referansı): sol üstte F-SPEED logosu, altında neon mod kartları (KARİYER,
## HIZLI YARIŞ, SERBEST, KOVALAMACA, ZAMAN, DRİFT, ELEME, GARAJ, BAŞARIM, AYARLAR); sağ üstte sürücü seviyesi, para,
## yıldız; ortada günlük görevler; sağ altta seçili araç kartı; altta YARIŞA BAŞLA; en altta kol ipuçları ve sürüm.
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	_shade(root, Vector2(0, 0), Vector2(1100, 1080), Vector2(0, 0), Vector2(1, 0), 0.92)
	_shade(root, Vector2(0, 820), Vector2(2600, 260), Vector2(0, 1), Vector2(0, 0), 0.85)
	_shade(root, Vector2(0, 0), Vector2(2600, 130), Vector2(0, 0), Vector2(0, 1), 0.6)
	# Araç sürüklenerek döndürülür (dokunmatik)
	var drag := Control.new()
	drag.set_anchors_preset(Control.PRESET_FULL_RECT)
	drag.offset_left = 780
	drag.mouse_filter = Control.MOUSE_FILTER_PASS
	drag.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventScreenDrag or (ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT)):
			_drag_yaw += ev.relative.x * 0.006
			_idle_t = 0.0)
	root.add_child(drag)

	# ---- Sağ üst: sürücü seviyesi + XP, para, yıldız
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top.offset_left = -900
	top.offset_right = -28
	top.offset_top = 26
	top.alignment = BoxContainer.ALIGNMENT_END
	top.add_theme_constant_override("separation", 18)
	root.add_child(top)
	_top_chips = top
	var lv_chip := _chip(top, Color(0.75, 0.78, 0.85))
	var lv_box := VBoxContainer.new()
	lv_box.add_theme_constant_override("separation", 6)
	lv_chip.add_child(lv_box)
	_lv_label = _label("", 32, Color.WHITE, 900, true)
	lv_box.add_child(_lv_label)
	_xp_bar = _bar(Vector2(230, 10), Color(1.0, 0.72, 0.12))
	lv_box.add_child(_xp_bar)
	var money_chip := _chip(top, Color(0.35, 0.95, 0.55))
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 12)
	money_chip.add_child(mrow)
	mrow.add_child(_icon("ic_coin", 46))
	_money_label = _label("", 34, Color(0.45, 1.0, 0.62), 900, true)
	mrow.add_child(_money_label)
	var star_chip := _chip(top, Color(1.0, 0.72, 0.15))
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 12)
	star_chip.add_child(srow)
	srow.add_child(_icon("ic_star", 46))
	_star_label = _label("", 34, Color(1.0, 0.92, 0.75), 900, true)
	srow.add_child(_star_label)
	_updater = Updater.new()
	add_child(_updater)
	_updater.closed.connect(func(): if _settings.visible and _update_btn: _update_btn.grab_focus())

	# ---- Günlük görevler (üst orta-sağ)
	var dp := PanelContainer.new()
	var dsb := neon_box(Color(0.85, 0.4, 1.0, 0.85), 8, Color(0.03, 0.03, 0.06, 0.78), -0.08)
	dsb.set_content_margin_all(18)
	dsb.content_margin_left = 30
	dp.add_theme_stylebox_override("panel", dsb)
	dp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dp.offset_left = -1010
	dp.offset_right = -400
	dp.offset_top = 136
	dp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dp)
	_daily_box = VBoxContainer.new()
	_daily_box.add_theme_constant_override("separation", 6)
	dp.add_child(_daily_box)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 12)
	_daily_box.add_child(dh)
	dh.add_child(_icon("ic_daily", 44))
	dh.add_child(_label("GÜNLÜK GÖREVLER", 34, Color.WHITE, 900, true))
	var dg := GridContainer.new()
	dg.columns = 3
	dg.add_theme_constant_override("h_separation", 26)
	dg.add_theme_constant_override("v_separation", 4)
	_daily_box.add_child(dg)
	for i in 3:
		var l := _label("", 24, Color(0.9, 0.92, 0.97), 700)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		var pr := _label("", 24, Color(0.85, 0.88, 0.95), 700)
		pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var rw := _label("", 25, Color(1.0, 0.78, 0.2), 900, true)
		rw.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		dg.add_child(l)
		dg.add_child(pr)
		dg.add_child(rw)
		_daily_lines.append([l, pr, rw])
	_menu_col_daily = dp

	# ---- Sol sütun: logo + mod kartları
	var col := VBoxContainer.new()
	_menu_col = col
	col.position = Vector2(30, 18)
	col.size = Vector2(740, 1000)
	col.add_theme_constant_override("separation", 14)
	root.add_child(col)
	var logo := TextureRect.new()
	logo.texture = _tex("logo")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.custom_minimum_size = Vector2(620, 152)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(logo)
	_title_glow = _label("PİST YARIŞI   •   SÜRÜCÜ PROFİLİ", 28, Color(0.92, 0.94, 1.0), 800, true)
	_title_glow.custom_minimum_size = Vector2(620, 0)
	_title_glow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title_glow)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 14)
	col.add_child(sp)
	_career_btn = _card(col, "KARİYER", "", RED, Vector2(735, 128), 62, "ic_career", "deco_career")
	_career_desc = _career_btn.get_meta("desc")
	_first_btn = _career_btn
	_career_btn.pressed.connect(_open_career)
	var race_btn := _card(col, "HIZLI YARIŞ", "", Color(1.0, 0.68, 0.12), Vector2(735, 108), 50, "ic_race", "deco_race")
	_race_desc = race_btn.get_meta("desc")
	race_btn.pressed.connect(func(): _start(GameState.MODE_RACE))
	# 8.8: arkadaşlarla çevrim içi yarış; 8.9'da açılış resminden buraya taşındı
	var net_btn := _card(col, "ÇEVRİM İÇİ", "2–4 kişi  •  internet ya da aynı Wi-Fi", Color(0.29, 0.83, 1.0), Vector2(735, 88), 38, "ic_race")
	net_btn.name = "CevrimIci"
	net_btn.pressed.connect(_cevrim_ici)
	var row0 := HBoxContainer.new()
	row0.add_theme_constant_override("separation", 14)
	col.add_child(row0)
	var free_btn := _card(row0, "SERBEST", "Trafik • yakın geçiş", Color(0.78, 0.82, 0.9), Vector2(345, 98), 38, "ic_free")
	free_btn.pressed.connect(func(): _start(GameState.MODE_FREE))
	var chase_btn := _card(row0, "KOVALAMACA", "Polisten kaç", Color(1.0, 0.25, 0.3), Vector2(376, 98), 38, "ic_chase")
	chase_btn.pressed.connect(func(): _start(GameState.MODE_CHASE))
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 14)
	col.add_child(row1)
	var time_btn := _card(row1, "ZAMAN", "En iyi süre", Color(0.2, 0.75, 1.0), Vector2(231, 96), 32, "ic_time")
	time_btn.pressed.connect(func(): _start(GameState.MODE_TIME))
	var drift_btn := _card(row1, "DRİFT", "Kontrolü aş", Color(1.0, 0.35, 0.85), Vector2(231, 96), 32, "ic_drift")
	drift_btn.pressed.connect(func(): _start(GameState.MODE_DRIFT))
	var elim_btn := _card(row1, "ELEME", "Sonuncu elenir", Color(1.0, 0.62, 0.12), Vector2(245, 96), 32, "ic_elim")
	elim_btn.pressed.connect(func(): _start(GameState.MODE_ELIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	_garage_btn = _card(row, "GARAJ", "Araç • parça", Color(1.0, 0.72, 0.15), Vector2(231, 96), 32, "ic_garage")
	_garage_btn.pressed.connect(_open_garage)
	_ach_btn = _card(row, "BAŞARIM", "Ödül • istatistik", Color(0.35, 1.0, 0.45), Vector2(231, 96), 32, "ic_ach")
	_ach_btn.pressed.connect(_open_ach)
	_settings_btn = _card(row, "AYARLAR", "Kontrol • grafik", Color(0.55, 0.62, 0.75), Vector2(245, 96), 32, "ic_settings")
	_settings_btn.pressed.connect(_open_settings)

	# ---- Alt: kol ipuçları (sol) ve sürüm/kol durumu (sağ)
	var hints := HBoxContainer.new()
	hints.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hints.offset_left = 44
	hints.offset_top = -62
	hints.offset_bottom = -18
	hints.add_theme_constant_override("separation", 30)
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hints)
	for h in [["A", "Seç"], ["B", "Geri"], ["LB RB", "Aracı döndür"], ["R1 L1", "Gaz / Fren-Geri"], ["R2 L2", "Nitro / El freni"]]:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		hints.add_child(hb)
		var key := PanelContainer.new()
		var ks := StyleBoxFlat.new()
		ks.bg_color = Color(0.85, 0.87, 0.92)
		ks.set_corner_radius_all(14)
		ks.content_margin_left = 9
		ks.content_margin_right = 9
		key.add_theme_stylebox_override("panel", ks)
		key.add_child(_label(h[0], 20, Color(0.05, 0.05, 0.07), 900))
		hb.add_child(key)
		hb.add_child(_label(": " + h[1], 24, Color(0.85, 0.88, 0.95), 700))
	_hints = hints

	# ---- Sağ alt: seçili araç kartı
	_car_card = PanelContainer.new()
	var cs := neon_box(Color(1, 1, 1, 0.22), 0, Color(0.02, 0.022, 0.03, 0.84), -0.06, 2)
	cs.set_content_margin_all(22)
	cs.content_margin_left = 36
	_car_card.add_theme_stylebox_override("panel", cs)
	_car_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_car_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_car_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_car_card.offset_left = -540
	_car_card.offset_top = -340
	_car_card.offset_right = -22
	_car_card.offset_bottom = -94
	_car_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_car_card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 4)
	_car_card.add_child(cv)
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 16)
	cv.add_child(nrow)
	nrow.add_child(_icon("ic_car", 84, 40))
	_car_name = _label("", 40, Color.WHITE, 900, true)
	nrow.add_child(_car_name)
	_car_class = _label("", 28, Color(0.05, 0.05, 0.07), 900, true)
	var badge := PanelContainer.new()
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(1.0, 0.78, 0.1)
	bs.set_corner_radius_all(5)
	bs.content_margin_left = 12
	bs.content_margin_right = 12
	badge.add_theme_stylebox_override("panel", bs)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_child(_car_class)
	nrow.add_child(badge)
	for k in ["HIZ", "İVME", "YOL TUTUŞ", "NİTRO"]:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 14)
		cv.add_child(r)
		var l := _label(k, 22, Color(0.92, 0.94, 1.0), 900, true)
		l.custom_minimum_size = Vector2(130, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(l)
		var pb := _bar(Vector2(320, 14), Color(1.0, 0.3, 0.18))
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(pb)
		_car_bars[k] = pb
	_car_desc = _label("", 19, Color(0.85, 0.88, 0.95), 600, true)
	_car_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_car_desc.custom_minimum_size = Vector2(470, 0)
	cv.add_child(_car_desc)

	# ---- Alt orta: YARIŞA BAŞLA (mevcut hızlı yarış başlatma)
	_start_btn = Button.new()
	_start_btn.focus_mode = Control.FOCUS_ALL
	_start_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_start_btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_start_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_start_btn.offset_left = -330
	_start_btn.offset_right = 330
	_start_btn.offset_top = -176
	_start_btn.offset_bottom = -66
	var sbn := neon_box(Color(1.0, 0.22, 0.12), 16, Color(0.16, 0.02, 0.02, 0.92), -0.18, 3)
	var sbf := neon_box(Color(1.0, 0.75, 0.55), 26, Color(0.42, 0.04, 0.03, 0.96), -0.18, 4)
	var sbp := neon_box(Color(1.0, 0.85, 0.7), 30, Color(0.6, 0.08, 0.05, 1.0), -0.18, 4)
	_start_btn.add_theme_stylebox_override("normal", sbn)
	_start_btn.add_theme_stylebox_override("hover", sbf)
	_start_btn.add_theme_stylebox_override("focus", sbf)
	_start_btn.add_theme_stylebox_override("pressed", sbp)
	_start_btn.pressed.connect(func(): _start(GameState.MODE_RACE))
	root.add_child(_start_btn)
	var shb := HBoxContainer.new()
	shb.set_anchors_preset(Control.PRESET_FULL_RECT)
	shb.alignment = BoxContainer.ALIGNMENT_CENTER
	shb.add_theme_constant_override("separation", 26)
	shb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start_btn.add_child(shb)
	shb.add_child(_icon("ic_start", 76))
	var stl := _label("YARIŞA BAŞLA", 58, Color.WHITE, 900, true)
	stl.add_theme_constant_override("outline_size", 6)
	stl.add_theme_color_override("font_outline_color", Color(0.3, 0.0, 0.0, 0.8))
	shb.add_child(stl)
	shb.add_child(_label("»", 72, Color(1.0, 0.25, 0.18), 900, true))

	_build_home(root)
	_build_settings(root)
	_build_garage(root)
	_build_career(root)
	_build_ach(root)
	_build_diag(root)
	_wire_focus(col, race_btn, free_btn, chase_btn, time_btn, drift_btn, elim_btn)
	Input.joy_connection_changed.connect(func(_d, _c): _diag_refresh())
	_refresh()
	if GameState.pad_active:
		_play_btn.call_deferred("grab_focus")
	GameState.input_mode_changed.connect(_on_input_mode)
	# 8.4.1 (sahip 2026-12-19: "bi tane F SPEED yazsın, 3 tane yazıyor"): "BAŞLAMAK İÇİN DOKUN" giriş katmanı
	# (ikinci logo, büyük F-SPEED yazısı, alt satır, karartma) kaldırıldı; oyun doğrudan sahibin resmiyle açılır.
	TitleScreen.shown = true

# ---- 7.2 açılış ekranı (sahip referansı): üstte F-SPEED logosu, ortada seçili araç ve iki yanında sedan + arazi aracı,
# altta eğik düğmeler GARAJ · KARİYER · OYNA · DRİFT · AYARLAR · ÇIKIŞ; sol altta sürücü seviyesi ve yıldız, sağ altta slogan.
# OYNA eski ana sayfayı (tüm modlar, günlük görevler, araç kartı) açar; GERİ / B açılışa döner.
const HOME_YAW := -0.12
var _home: Control
var _home_active := true
var _play_btn: Button
var _play_back: Button
var _home_lv: Label
var _home_xp: ProgressBar
var _home_star: Label
var _side_cars: Node3D

## 8.9 (sahip 2026-12-28: "Yeni giriş ekranı bu olsun"): açılış ekranı sahibin gönderdiği geniş resmin kendisidir (2400x1079;
## araç armaları silindi, seviye yazısı canlı). Altı eğik düğme gerçek düğmedir (GirisDugme): seçilince büyüyüp parlar.
const HOME_PIC_W := 2400.0
const HOME_PIC_H := 1079.0
const HOME_K := 2400.0 / 1870.0
## Resimdeki düğmelerin köşeleri (asıl resmin pikseli, 1870x841): sol üst, sağ üst, sağ alt, sol alt
const HOME_HITS := [["GARAJ", [Vector2(248, 674), Vector2(484, 674), Vector2(421, 766), Vector2(183, 766)]],
	["KARİYER", [Vector2(495, 674), Vector2(747, 674), Vector2(685, 766), Vector2(431, 766)]],
	["OYNA", [Vector2(768, 664), Vector2(1095, 664), Vector2(1023, 771), Vector2(693, 771)]],
	["DRAFT", [Vector2(1102, 674), Vector2(1306, 674), Vector2(1246, 766), Vector2(1040, 766)]],
	["AYARLAR", [Vector2(1318, 674), Vector2(1537, 674), Vector2(1476, 766), Vector2(1255, 766)]],
	["ÇIKIŞ", [Vector2(1548, 674), Vector2(1727, 674), Vector2(1666, 766), Vector2(1487, 766)]]]
var _home_pic: Control
var _home_hits: Array = []
var _home_arka: TextureRect

func _build_home(root: Control) -> void:
	_home = Control.new()
	_home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_home.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home.clip_contents = true
	root.add_child(_home)
	var black := ColorRect.new()
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0.01, 0.01, 0.015)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home.add_child(black)
	var doku: Texture2D = load("res://assets/ui/home/home_bg.jpg")
	# Daha dar ekranda (16:9, 4:3) resmin üstünde ve altında kalan yer aynı resmin koyu devamıyla dolar
	_home_arka = TextureRect.new()
	_home_arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_home_arka.texture = doku
	_home_arka.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_home_arka.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_home_arka.modulate = Color(0.22, 0.22, 0.26)
	_home_arka.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home.add_child(_home_arka)
	# Resim, resmin piksel boyutunda bir kapta durur; kap ekrana göre ölçeklenip ortalanır (düğmeler de birlikte)
	_home_pic = Control.new()
	_home_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home_pic.size = Vector2(HOME_PIC_W, HOME_PIC_H)
	_home.add_child(_home_pic)
	var pic := TextureRect.new()
	pic.texture = doku
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.size = Vector2(HOME_PIC_W, HOME_PIC_H)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home_pic.add_child(pic)
	var calls := [func(): _home_open(_open_garage), func(): _home_open(_open_career), _go_play,
		func(): _home_open(func(): _start(GameState.MODE_DRIFT)), func(): _home_open(_open_settings), func(): get_tree().quit()]
	_home_hits.clear()
	for i in HOME_HITS.size():
		var b := GirisDugme.new()
		b.name = "Hit_" + str(HOME_HITS[i][0])
		var kose := []
		for p: Vector2 in HOME_HITS[i][1]:
			kose.append(p * HOME_K)
		b.kur(kose, doku, Color(1.0, 0.12, 0.08) if i == 2 else Color(0.18, 0.62, 1.0), i == 2)
		b.pressed.connect(calls[i])
		_home_pic.add_child(b)
		_home_hits.append(b)
	_play_btn = _home_hits[2]
	for i in _home_hits.size():
		var b: Button = _home_hits[i]
		b.focus_neighbor_left = _home_hits[posmod(i - 1, _home_hits.size())].get_path()
		b.focus_neighbor_right = _home_hits[(i + 1) % _home_hits.size()].get_path()
		b.focus_neighbor_top = b.get_path()
		b.focus_neighbor_bottom = b.get_path()
	# Sol alt: resimdeki sürücü kutusunun yanına canlı seviye, ilerleme çubuğu ve yıldız sayısı
	_home_lv = _home_yazi(Vector2(172, 786), 230.0)
	_home_xp = _bar(Vector2(180, 7), Color(1.0, 0.72, 0.12))
	_home_xp.position = Vector2(324, 814) * HOME_K
	_home_xp.size = Vector2(180, 7)
	_home_pic.add_child(_home_xp)
	_home_star = _home_yazi(Vector2(525, 786), 120.0)
	_home.resized.connect(_fit_home_pic)
	_fit_home_pic()
	# Oyna görünümünde açılışa dönüş düğmesi
	_play_back = _g_btn("‹  GERİ", 30, Vector2(220, 66), Color(0.75, 0.8, 0.9))
	_play_back.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_play_back.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_play_back.offset_left = 30
	_play_back.offset_right = 250
	_play_back.offset_top = -86
	_play_back.offset_bottom = -20
	_play_back.pressed.connect(_go_home)
	root.add_child(_play_back)
	_hints.offset_left = 290
	_menu_col.visible = false

func _home_yazi(p: Vector2, en: float) -> Label:
	var l := _label("", 31, Color.WHITE, 900, true)
	l.position = p * HOME_K
	l.size = Vector2(en, 48)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_home_pic.add_child(l)
	return l

## Telefonda (20:9 ve daha geniş) resim ekranı tam doldurur; daha dar ekranda genişliğe sığar, düğmelerin hiçbiri kesilmez.
func _fit_home_pic() -> void:
	if _home_pic == null:
		return
	var vs := _home.size
	if vs.x < 2.0 or vs.y < 2.0:
		vs = get_viewport().get_visible_rect().size
	var s := vs.x / HOME_PIC_W
	if HOME_PIC_H * s < vs.y and HOME_PIC_H * s > vs.y * 0.94:
		s = vs.y / HOME_PIC_H  # çok küçük fark: yanlardan birkaç piksel taşsın, boşluk kalmasın
	_home_pic.scale = Vector2(s, s)
	_home_pic.position = (vs - Vector2(HOME_PIC_W, HOME_PIC_H) * s) * Vector2(0.5, 0.5 if HOME_PIC_H * s < vs.y else 0.75)
	_home_arka.visible = _home_pic.position.y > 1.0

func _home_open(open: Callable) -> void:
	_home.visible = false
	open.call()

func _go_play() -> void:
	_home_active = false
	_home.visible = false
	_menu_col.visible = true
	_refresh()
	_place_camera()
	_first_btn.grab_focus()

func _go_home() -> void:
	_home_active = true
	_menu_col.visible = false
	_home.visible = true
	_refresh()
	_place_camera()
	_play_btn.grab_focus()

## Her karede: alt ekranlar kapanınca (menü sütunu geri açılınca) açılış etkinse açılışa dön; 3B yan araçlar ve bariyer
func _home_tick() -> void:
	if _home == null:
		return
	var gar := _garage != null and _garage.visible
	var sub := gar or (_settings != null and _settings.visible) or (_career != null and _career.visible) or (_ach != null and _ach.visible) or (_env != null and _env.visible)
	if sub:
		_home.visible = false
	elif _home_active and _menu_col.visible:
		_menu_col.visible = false
		_home.visible = true
		_place_camera()
		if GameState.pad_active:
			_play_btn.grab_focus()
	var home_on := _home.visible
	if _side_cars:
		_side_cars.visible = false  # 8.4: açılış artık sahibin resmi; 3B dizi gerekmez
	_play_back.visible = _menu_col.visible and not _home_active
	if home_on:
		_top_chips.visible = false
		if _diag:
			_diag.visible = false

func _make_car(parent: Node3D, id: String, paint := Color(0, 0, 0, 0), _main := true) -> void:
	var car := CarCatalog.by_id(id)
	var style := GameState.style_for(id).duplicate()
	if paint.a > 0.0:
		style["paint"] = paint
	var wr := CarCatalog.wheel_r(car["body"])
	var body_node := Node3D.new()
	body_node.position.y = wr - CarCatalog.hub_height(car["body"])
	parent.add_child(body_node)
	var st2: Dictionary = style.duplicate()
	CarVisual.build(body_node, style["paint"], false, car["body"], st2)
	var L: float = car["body"]["L"]
	var W: float = car["body"]["W"]
	for spec in CarCatalog.wheel_specs(car["body"]):
		var w := Node3D.new()
		w.position = Vector3(spec[0] * W, wr, spec[1])
		CarVisual.build_wheel(w, wr, spec[0] > 0, style["rim"], int(car["body"].get("rim", 0)), car["body"])
		parent.add_child(w)

## 7.7 (sahip 2026-12-17 görseli: ıslak gece yolunda yan yana arabalar): açılışta oyuncunun aracının iki yanında ikişer
## gerçek (sürülebilir) araç modeli V biçiminde dizilir; önleri kameraya dönük, farlar yanık, ıslak zeminde yansımaları var.
## 7.8: dizide sahibin görsellerinden eklenen araçlar (kendi renkleriyle)
const HOME_LINEUP := [["ironclad", Vector3(-6.2, 0, -6.4), 0.62, Color(0.62, 0.52, 0.36)],
	["heritage72", Vector3(-3.5, 0, -2.4), 0.16, Color(0.42, 0.03, 0.07)],
	["regents", Vector3(3.5, 0, -2.4), -0.16, Color(0.04, 0.14, 0.55)],
	["goliath", Vector3(6.3, 0, -6.4), -0.62, Color(0.09, 0.09, 0.1)]]

func _build_side_cars() -> void:
	_side_cars = Node3D.new()
	add_child(_side_cars)
	for spec in HOME_LINEUP:
		var n := Node3D.new()
		n.position = Vector3(CAR_POS.x, 0, CAR_POS.z) + spec[1]
		n.rotation.y = spec[2]
		_side_cars.add_child(n)
		_make_car(n, spec[0], spec[3])
		_headlight_pool(n, CarCatalog.by_id(spec[0])["body"])
		if not GameState.low_gpu:
			var mirror := Node3D.new()
			mirror.scale = Vector3(1, -1, 1)
			n.add_child(mirror)
			_make_car(mirror, spec[0], spec[3], false)

## Farların ıslak zemindeki parlak izi: aracın önünde yere yatık, toplamalı (additive) yumuşak ışık lekesi (ucuz, ışıksız)
static var _pool_mat: StandardMaterial3D
func _headlight_pool(parent: Node3D, body: Dictionary) -> void:
	if _pool_mat == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.75, 0.85, 1.0, 1.0))
		g.set_color(1, Color(0.75, 0.85, 1.0, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(0.5, 0.0)
		gt.width = 128
		gt.height = 128
		_pool_mat = StandardMaterial3D.new()
		_pool_mat.albedo_texture = gt
		_pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pool_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pool_mat.albedo_color = Color(0.42, 0.52, 0.72)
		_pool_mat.no_depth_test = false
		_pool_mat.render_priority = 2  # 8.9: garajın döner zemininin üstünde de görünsün
	var L: float = body.get("L", 1.0)
	for sx: float in [-0.62, 0.62]:
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(1.0, 4.6)
		q.mesh = pm
		q.material_override = _pool_mat
		q.position = Vector3(sx * float(body.get("W", 1.0)), 0.030, 2.3 * L + 1.7)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(q)

## Kol odağı: sütundaki kartlar arasında ve en alttan YARIŞA BAŞLA'ya
func _wire_focus(col: Control, race_btn: Button, free_btn: Button, chase_btn: Button, time_btn: Button, drift_btn: Button, elim_btn: Button) -> void:
	var sb := _start_btn
	for b: Button in [_garage_btn, _ach_btn, _settings_btn]:
		b.focus_neighbor_bottom = b.get_path_to(sb)
	sb.focus_neighbor_top = sb.get_path_to(_ach_btn)
	sb.focus_neighbor_left = sb.get_path_to(_settings_btn)
	_settings_btn.focus_neighbor_right = _settings_btn.get_path_to(sb)

func _icon(name: String, h: float, w := 0.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(w if w > 0.0 else h, h)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _bar(sz: Vector2, fill: Color) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.custom_minimum_size = sz
	pb.show_percentage = false
	pb.max_value = 1.0
	pb.step = 0.001
	var b1 := StyleBoxFlat.new()
	b1.bg_color = Color(1, 1, 1, 0.12)
	b1.set_corner_radius_all(3)
	b1.skew = Vector2(-0.3, 0)
	var b2 := StyleBoxFlat.new()
	b2.bg_color = fill
	b2.set_corner_radius_all(3)
	b2.skew = Vector2(-0.3, 0)
	b2.shadow_color = Color(fill.r, fill.g, fill.b, 0.5)
	b2.shadow_size = 4
	pb.add_theme_stylebox_override("background", b1)
	pb.add_theme_stylebox_override("fill", b2)
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pb

func _shade(root: Control, pos: Vector2, sz: Vector2, from: Vector2, to: Vector2, a: float) -> void:
	var tr := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.01, 0.008, 0.015, a))
	g.set_color(1, Color(0.01, 0.008, 0.015, 0.0))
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
	var sb := neon_box(Color(accent.r, accent.g, accent.b, 0.7), 6, Color(0.02, 0.022, 0.03, 0.86), -0.15, 2)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

## 7.2: alt ekranların (YARIŞ ORTAMI, KARİYER HARİTASI) üst barı: seviye, para, yıldız; ekran her açıldığında ana menü etiketlerinden kopyalanır
func screen_chips(screen: Control, pos: Vector2) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	hb.position = pos
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(hb)
	var labs: Array = []
	for d in [["", Color(0.75, 0.78, 0.85), Color.WHITE], ["ic_coin", Color(0.35, 0.95, 0.55), Color(0.45, 1.0, 0.62)], ["ic_star", Color(1.0, 0.72, 0.15), Color(1.0, 0.92, 0.75)]]:
		var c := _chip(hb, d[1])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		c.add_child(row)
		if d[0] != "":
			row.add_child(_icon(d[0], 38))
		var l := _label("", 28, d[2], 900, true)
		row.add_child(l)
		labs.append(l)
	var upd := func():
		labs[0].text = "SÜRÜCÜ  SV %d" % GameState.driver_level()
		labs[1].text = GameState.format_money(GameState.money) + " ₺"
		labs[2].text = "%d / %d" % [GameState.total_stars(), GameState.CAREER.size() * 3]
	upd.call()
	screen.visibility_changed.connect(func(): if screen.visible: upd.call())
	return hb

## Mod kartı (tasarım referansı): eğik neon çerçeve, solda simge, büyük italik başlık + açıklama; sağda süs görseli
func _card(parent: Control, title: String, desc: String, accent: Color, sz: Vector2, title_px: int, icon := "", deco := "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = sz
	b.focus_mode = Control.FOCUS_ALL
	var big := sz.y > 100.0
	var nb := neon_box(Color(accent.r, accent.g, accent.b, 0.85), 10 if big else 6, Color(accent.r * 0.08, accent.g * 0.06, accent.b * 0.06 + 0.02, 0.86), -0.1, 3 if big else 2)
	var fb := neon_box(accent.lightened(0.45), 22, Color(accent.r * 0.3, accent.g * 0.22, accent.b * 0.2 + 0.03, 0.95), -0.1, 4)
	var pb := neon_box(Color.WHITE, 26, Color(accent.r * 0.45, accent.g * 0.32, accent.b * 0.3, 1.0), -0.1, 4)
	b.add_theme_stylebox_override("normal", nb)
	b.add_theme_stylebox_override("hover", fb)
	b.add_theme_stylebox_override("focus", fb)
	b.add_theme_stylebox_override("pressed", pb)
	b.clip_contents = false
	if deco != "":
		var d := TextureRect.new()
		d.texture = _tex(deco)
		d.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		d.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		d.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		d.offset_left = -sz.x * 0.42
		d.offset_right = -10
		d.offset_top = 6
		d.offset_bottom = -6
		d.modulate = Color(1, 1, 1, 0.55)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(d)
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 26 if big else 18
	hb.add_theme_constant_override("separation", 22 if big else 12)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	if icon != "":
		hb.add_child(_icon(icon, 92.0 if big else 62.0))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", -4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(v)
	var t := _label(title, title_px, Color.WHITE, 900, true)
	t.add_theme_constant_override("outline_size", 5)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	t.clip_text = true
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var dl := RichTextLabel.new()
	dl.bbcode_enabled = true
	dl.fit_content = true
	dl.scroll_active = false
	dl.autowrap_mode = TextServer.AUTOWRAP_OFF
	dl.clip_contents = true
	dl.add_theme_font_override("normal_font", menu_font(800))
	dl.add_theme_font_size_override("normal_font_size", 30 if big else 25)
	dl.add_theme_color_override("default_color", Color(0.9, 0.92, 0.97))
	dl.text = desc
	dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(dl)
	b.set_meta("desc", dl)
	parent.add_child(b)
	return b

## AYARLAR paneli: yarış ve kontrol ayarları (kol ve dokunmatik)
func _build_settings(root: Control) -> void:
	_settings_bg = ColorRect.new()   # 8.4.3: çizim araba kalktı, yalnız hafif karartma (3D araç görünür)
	_settings_bg.color = Color(0.02, 0.03, 0.06, 0.30)
	_settings_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_bg.visible = false
	_settings_bg.z_index = -1
	root.add_child(_settings_bg)
	_settings = VBoxContainer.new()
	# 7.2 (sahip referansı): koyu kırmızı neon; logo, dişli + AYARLAR başlığı, iki sütun simgeli ayar düğmesi,
	# altta GÜNCELLEME DENETLE + sürüm ve GERİ yan yana; araç sağda görünür kalır
	_settings.position = Vector2(40, 18)
	_settings.size = Vector2(1090, 1040)
	_settings.add_theme_constant_override("separation", 8)
	_settings.visible = false
	root.add_child(_settings)
	var slogo := _icon("logo", 72, 250)
	slogo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_settings.add_child(slogo)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 14)
	_settings.add_child(th)
	th.add_child(_icon("ic_settings", 54))
	th.add_child(_label("AYARLAR", 48, Color.WHITE, 900, true))
	# Kontrol seçimi üç ayrı düğme (öbür ajanın 8.8.5 denemesinden)
	var control_row := HBoxContainer.new()
	control_row.name = "SteeringModeChoices"
	control_row.add_theme_constant_override("separation", 12)
	_settings.add_child(control_row)
	var mode_group := ButtonGroup.new()
	var mode_names := ["DİREKSİYON", "JİROSKOP", "OYUN KOLU"]
	var mode_hints := ["DOKUNMATİK", "TELEFON EĞİMİ", "GAMEPAD"]
	var mode_ids := ["ControlWheel", "ControlGyro", "ControlGamepad"]
	var mode_icons := ["ic_car", "ic_drift", "ic_race"]
	for i in range(3):
		var mode := i
		var b := _set_button(mode_icons[i])
		b.name = mode_ids[i]
		b.text = mode_names[i] + "\n" + mode_hints[i]
		b.custom_minimum_size = Vector2(354, 72)
		b.toggle_mode = true
		b.button_group = mode_group
		# Seçili olan turuncu kalır; kolla gezinirken kırmızı odakla karışmaz
		var secili := neon_box(Color(1.0, 0.6, 0.15), 12, Color(0.34, 0.17, 0.02, 0.95), -0.06, 3)
		secili.content_margin_left = 18
		b.add_theme_stylebox_override("pressed", secili)
		b.add_theme_stylebox_override("hover_pressed", secili)
		b.add_theme_color_override("font_pressed_color", Color(1.0, 0.86, 0.62))
		b.pressed.connect(func(): GameState.set_control(mode); _refresh())
		control_row.add_child(b)
		_steering_buttons.append(b)
	var grid := GridContainer.new()
	grid.columns = 3  # 8.10: 18 ayar + üstte üç kontrol düğmesi
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	_settings.add_child(grid)
	var mk := func(icon: String, cb: Callable) -> Button:
		var b := _set_button(icon)
		b.pressed.connect(cb)
		grid.add_child(b)
		return b
	_track_btn = mk.call("ic_race", func(): GameState.cycle_track(); _refresh())
	_tod_btn = mk.call("ic_time", func(): GameState.cycle_saat(); _refresh())
	_laps_btn = mk.call("ic_start", _cycle_laps)
	_rivals_btn = mk.call("ic_elim", _cycle_rivals)
	_weather_btn = mk.call("ic_free", func(): GameState.cycle_weather(); _refresh())
	_quality_btn = mk.call("ic_settings", _cycle_quality)
	_control_btn = mk.call("ic_drift", func(): GameState.cycle_gearbox(); _refresh())
	_sens_btn = mk.call("ic_chase", func(): GameState.cycle_sens(); _refresh())
	_dead_btn = mk.call("ic_daily", func(): GameState.cycle_dead(); _refresh())
	_ai_btn = mk.call("ic_career", func(): GameState.cycle_ai(); _refresh())
	_assist_btn = mk.call("ic_garage", func(): GameState.cycle_assist(); _refresh())
	_kayma_btn = mk.call("ic_garage", func(): GameState.cycle_kayma(); _refresh())
	_ayna_btn = mk.call("ic_car", func(): GameState.toggle_ayna(); _refresh())
	_cizgi_btn = mk.call("ic_race", func(): GameState.toggle_cizgi(); _refresh())
	_music_btn = mk.call("ic_star", func(): GameState.cycle_music(); _refresh())
	_reset_btn = mk.call("ic_ach", func(): GameState.cycle_camera_default(); _refresh())
	_direksiyon_btn = mk.call("ic_drift", func(): GameState.cycle_direksiyon(); _refresh())
	# Gamepad Plus is exclusively in Ayarlar; original home controls remain intact.
	var gamepad_plus := mk.call("ic_race", _start_local_gamepad) as Button
	gamepad_plus.name = "GamepadPlus"
	gamepad_plus.text = "Gamepad Plus"
	gamepad_plus.tooltip_text = "İki ayrı oyun koluyla aynı ekranda yarış"
	# Güncelleme denetimi AYARLAR içinde (sahip 2026-12-04)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 12)
	_settings.add_child(brow)
	_update_btn = _g_btn("GÜNCELLEME DENETLE  ·  SÜRÜM %s" % GameState.VERSION_NAME, 22, Vector2(470, 70), Color(0.35, 0.6, 1.0))
	_update_btn.pressed.connect(func(): _updater.check_manual())
	brow.add_child(_update_btn)
	var back := _g_btn("‹  GERİ", 28, Vector2(226, 70), Color(0.75, 0.8, 0.9))
	back.pressed.connect(_close_settings)
	brow.add_child(back)
	# 8.2: CC-BY lisanslı hazır 3D model(ler) için yazar ve lisans bilgisi (lisans şartı)
	var credits := _label("3D modeller (değiştirildi; ayrıntı assets/cars/CREDITS.md). CC-BY-4.0: MERIDIAN VX8 Vertex_Bro · VANGUARD Z6 Randomness · STORMLINE GT3 Dave Love SketchFab · HERITAGE 72 Nick Broad · MONTARA GT Martin Trafas · SPORTCLASSIC ve FR-1 SINNIK · GRAND TOUR ve HÜNKÂR Jagguz_wrld · ASTERON 9R Karol Miklas · RIVA 58 Kristian LaGrange · YILDIRIM E Eric Chadwick / Darmstadt Graphics Group (Khronos) · TRAILFORGE Nieve5677 · KALE E Futurealiti · PAŞA ve GOLIATH maznalamri80 · BOZKIR fazt.3ds · KAYA V8 Lexyc16 · IRONCLAD SHAPEXA. CC-BY-SA-4.0: ATMACA Ken Davie, BadKarma. CC0: REGENT S Mike Pan. Sketchfab Standard: AERION NX KOElkast1007", 16, Color(0.7, 0.74, 0.82), 700, false)
	credits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credits.custom_minimum_size = Vector2(1086, 0)
	_settings.add_child(credits)

func _set_button(icon: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(354, 68)
	b.focus_mode = Control.FOCUS_ALL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.icon = _tex(icon)
	b.expand_icon = false
	b.add_theme_constant_override("icon_max_width", 46)
	b.add_theme_constant_override("h_separation", 16)
	b.add_theme_constant_override("line_spacing", -6)
	b.add_theme_font_override("font", menu_font(900))
	b.add_theme_font_size_override("font_size", 25)
	b.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	var n := neon_box(Color(1, 1, 1, 0.16), 0, Color(0.02, 0.02, 0.03, 0.88), -0.06, 1)
	n.content_margin_left = 18
	var f := neon_box(RED, 16, Color(0.36, 0.03, 0.03, 0.95), -0.06, 2)
	f.content_margin_left = 18
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", f)
	b.add_theme_stylebox_override("focus", f)
	b.add_theme_stylebox_override("pressed", f)
	return b

func _open_settings() -> void:
	_menu_col.visible = false
	_settings.visible = true
	_settings_bg.visible = true
	_refresh()
	_track_btn.grab_focus()

func _close_settings() -> void:
	_settings.visible = false
	_settings_bg.visible = false
	_menu_col.visible = true
	_refresh()
	_settings_btn.grab_focus()

func _on_input_mode(pad: bool) -> void:
	if _garage != null and _garage.visible:
		_garage_refresh()
		if pad:
			_g_focus_card()
	if pad and get_viewport().gui_get_focus_owner() == null:
		(_play_btn if _home != null and _home.visible else _first_btn).grab_focus()

func _menu_button(text: String, size_px: int, min_size: Vector2, accent: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	RaceHUD.style_button(b, size_px, accent)
	b.add_theme_font_override("font", menu_font(900))
	b.add_theme_font_size_override("font_size", int(size_px * 1.18))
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
	for i in range(_steering_buttons.size()):
		_steering_buttons[i].set_pressed_no_signal(i == GameState.control)
	_control_btn.text = "VİTES\n" + GameState.gearbox_name()
	_sens_btn.text = "HASSASİYET\n" + GameState.sens_name()
	_dead_btn.text = "ÖLÜ BÖLGE\n" + GameState.dead_name()
	_ai_btn.text = "RAKİPLER\n" + GameState.ai_name()
	_assist_btn.text = "SÜRÜŞ YARDIMI\n" + GameState.assist_name()
	_kayma_btn.text = "ARKADAN KAYIŞ\n" + GameState.kayma_name()
	_cizgi_btn.text = "İDEAL ÇİZGİ\n" + ("AÇIK" if GameState.ideal_cizgi else "KAPALI")
	_direksiyon_btn.text = "EKRAN DİREKSİYONU\n" + String(GameState.DIREKSIYONLAR[GameState.direksiyon][0])
	_ayna_btn.text = "DİKİZ AYNASI\n" + ("AÇIK" if GameState.ayna else "KAPALI") + (" (ORTA+)" if GameState.quality < 1 else "")
	_music_btn.text = "MÜZİK\n" + GameState.music_name()
	_reset_btn.text = "KAMERA\n" + ChaseCamera.MODE_NAMES[clampi(GameState.camera_mode, 0, ChaseCamera.MODE_NAMES.size() - 1)]
	_daily_refresh()
	_lv_label.text = "SÜRÜCÜ  SV %d" % GameState.driver_level()
	_xp_bar.value = GameState.level_progress()
	_money_label.text = GameState.format_money(GameState.money) + " ₺"
	_star_label.text = "%d / %d" % [GameState.total_stars(), GameState.CAREER.size() * 3]
	if _home_lv:
		_home_lv.text = "SÜRÜCÜ  SV %d" % GameState.driver_level()
		_home_xp.value = GameState.level_progress()
		_home_star.text = str(GameState.total_stars())
	var done := 0
	for ev in GameState.CAREER:
		if int(GameState.career_stars.get(ev["id"], 0)) > 0:
			done += 1
	_career_desc.text = "[color=#ff4a3a]%d / %d[/color] etkinlik  •  5 kademe  •  ödüller  •  zirveye ulaş" % [done, GameState.CAREER.size()]
	var best: float = GameState.best_for(GameState.track_id)[0]
	_race_desc.text = "[color=#ffb020]%s:[/color] %d tur  •  %d rakip  •  rekor: [color=#ffb020]%s[/color]" % [GameState.track_name(), GameState.laps, GameState.rivals, GameState.format_time(best) if best > 0.0 else "—"]
	var car := GameState.car()
	_car_name.text = car["name"]
	_car_class.text = car["class"]
	_car_desc.text = car["desc"]
	var r := CarCatalog.ratings(GameState.car_stats())
	for k in _car_bars:
		_car_bars[k].value = r[k]

func _daily_refresh() -> void:
	GameState.check_daily()
	for i in 3:
		var row: Array = _daily_lines[i]
		if i >= GameState.daily.size():
			for l in row:
				l.text = ""
			continue
		var t: Dictionary = GameState.daily[i]
		var pr := GameState.daily_progress(t)
		var r := int(GameState.daily_def(t["id"])["reward"])
		row[0].text = ("✔ " if t["done"] else "•  ") + GameState.daily_text(t)
		row[0].add_theme_color_override("font_color", Color(0.6, 1.0, 0.7) if t["done"] else Color(0.9, 0.92, 0.97))
		var goal := float(t.get("goal", 1))
		if t["id"] in ["radar", "elim"]:
			row[1].text = "%d%%" % int(pr * 100.0)
		else:
			row[1].text = "%s / %s" % [GameState.format_money(int(pr * goal)), GameState.format_money(int(goal))]
		row[2].text = "+%s ₺" % GameState.format_money(r)

func _cycle_laps() -> void:
	var opts := [1, 3, 5]
	GameState.laps = opts[(opts.find(GameState.laps) + 1) % opts.size()]
	_refresh()

func _cycle_rivals() -> void:
	GameState.rivals = (GameState.rivals % 5) + 1
	_refresh()

# ---- Garaj ------------------------------------------------------------------------------------------------

## 4.3: menü yazı tipi Barlow Condensed italik (OFL, assets/fonts), tasarım referansındaki dar yarış yazısı
static var _mfonts := {}
static func menu_font(weight := 800) -> Font:
	var n := "ExtraBoldItalic" if weight >= 900 else ("BoldItalic" if weight >= 800 else "SemiBoldItalic")
	if not _mfonts.has(n):
		var f: Font = load("res://assets/fonts/BarlowCondensed-%s.ttf" % n)
		_mfonts[n] = f if f != null else GameState.ui_font(weight, true)
	return _mfonts[n]

func _label(text: String, size_px: int, color := Color.WHITE, weight := 800, _italic := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", menu_font(weight))
	l.add_theme_font_size_override("font_size", int(size_px * 1.18))
	l.add_theme_color_override("font_color", color)
	return l

## 4.3 garaj (sahip 2026-12-13 tasarım referansı "Garaj bire bir böyle olsun"): üstte logo + sekmeler (GARAJ, MODİFİYE,
## YÜKSELTME, KAPLAMA, AYARLAR) ve para/yıldız; solda sınıf rozeti, araç adı ve değerli performans çubukları + sekme içeriği;
## ortada 3D araç ve ◀ ▶; altta araç şeridi (küçük resim, kilit/fiyat); sol altta GERİ, sağ altta YARIŞA BAŞLA.
var _g_tab := 0
var _g_tabs: Array = []
var _g_class: Label
var _g_vals := {}
var _g_star: Label
var _g_cards: Array = []
var _g_strip: HBoxContainer
var _g_scroll: ScrollContainer
var _g_next: Button
var _g_race: Button
var _g_back: Button
var _g_lv: Label
var _g_xp: ProgressBar
var _g_stars_row: Label
var _g_eng: Label
var _g_upg_total: Label
var _g_upg_seg := {}
var _g_upg_price := {}
var _g_tile_val := {}
const G_ACC := Color(1.0, 0.2, 0.14)

const G_RCOL_W := 430


func _build_garage(root: Control) -> void:
	_garage = VBoxContainer.new()
	_garage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_garage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_garage.visible = false
	root.add_child(_garage)
	var g := Control.new()
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	_garage_bg = ColorRect.new()   # 8.4.3: çizim araba kalktı, yalnız hafif karartma (3D araç görünür)
	_garage_bg.color = Color(0.02, 0.03, 0.06, 0.0)  # 8.8: aydınlık stüdyo; karartma boyayı matlaştırıyordu
	_garage_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_garage_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_child(_garage_bg)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_garage.add_child(g)
	# 5.2 (sahip görseli: hiper otomobil showroom'u): üst şerit — logo, sürücü seviyesi, para, yıldız
	var topbg := Panel.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.012, 0.012, 0.02, 0.92)
	tsb.border_color = Color(G_ACC.r, G_ACC.g, G_ACC.b, 0.7)
	tsb.border_width_bottom = 2
	tsb.shadow_color = Color(G_ACC.r, G_ACC.g, G_ACC.b, 0.25)
	tsb.shadow_size = 10
	topbg.add_theme_stylebox_override("panel", tsb)
	topbg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	topbg.offset_bottom = 100
	topbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_child(topbg)
	var logo := _icon("logo", 78, 240)
	logo.position = Vector2(30, 11)
	logo.size = Vector2(240, 78)
	g.add_child(logo)
	var drv := HBoxContainer.new()
	drv.position = Vector2(330, 18)
	drv.add_theme_constant_override("separation", 14)
	drv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_child(drv)
	var dc := _chip(drv, Color(1.0, 0.75, 0.2))
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 2)
	dc.add_child(dv)
	_g_lv = _label("", 26, Color.WHITE, 900, true)
	dv.add_child(_g_lv)
	_g_xp = _bar(Vector2(250, 8), Color(1.0, 0.75, 0.2))
	dv.add_child(_g_xp)
	var chips := HBoxContainer.new()
	chips.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	chips.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	chips.offset_left = -620
	chips.offset_right = -30
	chips.offset_top = 20
	chips.alignment = BoxContainer.ALIGNMENT_END
	chips.add_theme_constant_override("separation", 14)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_child(chips)
	var mc := _chip(chips, Color(1.0, 0.75, 0.2))
	var mh := HBoxContainer.new()
	mh.add_theme_constant_override("separation", 10)
	mc.add_child(mh)
	mh.add_child(_icon("ic_coin", 40))
	_g_money = _label("", 32, Color(1.0, 0.88, 0.45), 900, true)
	mh.add_child(_g_money)
	var sc := _chip(chips, Color(0.5, 0.8, 1.0))
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 10)
	sc.add_child(sh)
	sh.add_child(_icon("ic_star", 40))
	_g_star = _label("", 32, Color.WHITE, 900, true)
	sh.add_child(_g_star)

	# Sol menü: gerçek ekranlara gider
	var nav := VBoxContainer.new()
	nav.position = Vector2(24, 118)
	nav.add_theme_constant_override("separation", 8)
	g.add_child(nav)
	var entries := [["HIZLI YARIŞ", "ic_race", -1], ["KARİYER", "ic_career", -2], ["GARAJ", "ic_garage", 0], ["ARAÇ LİSTESİ", "ic_car", -3], ["MODİFİYE", "ic_drift", 1],
		["YÜKSELTME", "ic_start", 2], ["BOYA & KAPLAMA", "ic_free", 3], ["AYARLAR", "ic_settings", 4]]
	for e in entries:
		var nb := Button.new()
		nb.custom_minimum_size = Vector2(318, 56)
		nb.focus_mode = Control.FOCUS_ALL
		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 22
		hb.add_theme_constant_override("separation", 16)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nb.add_child(hb)
		hb.add_child(_icon(e[1], 40))
		var tl := _label(e[0], 27, Color.WHITE, 900, true)
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(tl)
		var k: int = e[2]
		if k == -1:
			nb.pressed.connect(_g_start)
		elif k == -2:
			nb.pressed.connect(func(): _close_garage(); _open_career())
		elif k == -3:
			nb.pressed.connect(_open_car_list)
		else:
			nb.pressed.connect(func(): _g_set_tab(k))
		nav.add_child(nb)
		_g_tabs.append([nb, k])

	# Sağ panel: ad, yıldız, sınıf, değerler, motor
	var rp := PanelContainer.new()
	var rsb := neon_box(Color(1, 1, 1, 0.16), 0, Color(0.012, 0.013, 0.022, 0.86), 0.0, 1)
	rsb.content_margin_left = 26
	rsb.content_margin_right = 26
	rsb.content_margin_top = 8
	rsb.content_margin_bottom = 10
	rp.add_theme_stylebox_override("panel", rsb)
	# 7.1 (sahip: "o kartı kaldır, sağa al, arabaları göremiyoruz"): sağ sütun ekranın sağ kenarına yaslı ve dar;
	# araç ortadaki boş alanda tam görünür
	var rcol := VBoxContainer.new()
	rcol.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	rcol.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	rcol.offset_left = -(G_RCOL_W + 18)
	rcol.offset_right = -18
	rcol.offset_top = 112
	rcol.add_theme_constant_override("separation", 8)
	g.add_child(rcol)
	rp.custom_minimum_size = Vector2(G_RCOL_W, 0)
	rcol.add_child(rp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 2)
	rp.add_child(lv)
	var nm_row := HBoxContainer.new()
	nm_row.add_theme_constant_override("separation", 12)
	lv.add_child(nm_row)
	var slash := _label("//", 40, G_ACC, 900, true)
	nm_row.add_child(slash)
	_g_name = _label("", 34, Color.WHITE, 900, true)
	_g_name.clip_text = true
	_g_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm_row.add_child(_g_name)
	var cls_row := HBoxContainer.new()
	cls_row.add_theme_constant_override("separation", 14)
	lv.add_child(cls_row)
	_g_stars_row = _label("", 24, Color(1.0, 0.8, 0.25), 900, false)
	_g_stars_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cls_row.add_child(_g_stars_row)
	var badge := PanelContainer.new()
	var bsb := neon_box(G_ACC, 6, Color(0.5, 0.05, 0.03, 0.95), -0.2, 2)
	bsb.content_margin_left = 16
	bsb.content_margin_right = 16
	badge.add_theme_stylebox_override("panel", bsb)
	cls_row.add_child(badge)
	_g_class = _label("", 28, Color.WHITE, 900, true)
	badge.add_child(_g_class)
	_g_desc = _label("", 17, Color(0.74, 0.78, 0.86), 600, true)
	_g_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_g_desc.max_lines_visible = 2
	_g_desc.custom_minimum_size = Vector2(G_RCOL_W - 40, 0)
	lv.add_child(_g_desc)
	var stats := [["HIZ", "Hız (Maks)", Color(1.0, 0.3, 0.2)], ["İVME", "İvmelenme 0-100", Color(1.0, 0.45, 0.18)],
		["YOL TUTUŞ", "Yol Tutuşu", Color(1.0, 0.6, 0.18)], ["FREN", "Fren 100-0", Color(1.0, 0.72, 0.2)], ["KONTROL", "Kontrol", Color(1.0, 0.82, 0.3)]]
	for s in stats:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 1)
		lv.add_child(row)
		var hr := HBoxContainer.new()
		row.add_child(hr)
		var nl := _label(s[1], 20, Color(0.85, 0.88, 0.95), 800, true)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hr.add_child(nl)
		var vl := _label("", 20, Color.WHITE, 900, true)
		hr.add_child(vl)
		_g_vals[s[0]] = vl
		var pb := _bar(Vector2(G_RCOL_W - 52, 7), s[2])
		row.add_child(pb)
		_g_bars[s[0]] = pb
	var eng := PanelContainer.new()
	var esb := neon_box(Color(1.0, 0.55, 0.15, 0.6), 4, Color(0.06, 0.03, 0.01, 0.8), 0.0, 1)
	esb.content_margin_left = 18
	esb.content_margin_top = 4
	esb.content_margin_bottom = 4
	eng.add_theme_stylebox_override("panel", esb)
	lv.add_child(eng)
	var eh := HBoxContainer.new()
	eh.add_theme_constant_override("separation", 14)
	eng.add_child(eh)
	eh.add_child(_icon("ic_race", 38))
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 0)
	eh.add_child(ev)
	_g_eng = _label("", 23, Color.WHITE, 900, true)
	ev.add_child(_g_eng)
	_g_perf = _label("", 19, Color(1.0, 0.72, 0.3), 900, true)
	ev.add_child(_g_perf)

	# Yükseltme seviyesi paneli (gerçek parçalar: fiziğe işler)
	var up := PanelContainer.new()
	var usb := neon_box(Color(1, 1, 1, 0.16), 0, Color(0.012, 0.013, 0.022, 0.86), 0.0, 1)
	usb.content_margin_left = 22
	usb.content_margin_right = 18
	usb.content_margin_top = 6
	usb.content_margin_bottom = 8
	up.add_theme_stylebox_override("panel", usb)
	up.custom_minimum_size = Vector2(G_RCOL_W, 0)
	rcol.add_child(up)
	var uv := VBoxContainer.new()
	uv.add_theme_constant_override("separation", 2)
	up.add_child(uv)
	var uh := HBoxContainer.new()
	uv.add_child(uh)
	var ut := _label("Yükseltme Seviyesi", 26, Color.WHITE, 900, true)
	ut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	uh.add_child(ut)
	_g_upg_total = _label("", 20, Color(1.0, 0.8, 0.3), 900, true)
	uh.add_child(_g_upg_total)
	var ucol := {"motor": Color(1.0, 0.75, 0.2), "nitro": Color(0.3, 0.85, 1.0), "lastik": Color(0.5, 1.0, 0.55),
		"fren": Color(1.0, 0.3, 0.3), "suspansiyon": Color(0.7, 0.45, 1.0)}
	for part in ["motor", "nitro", "lastik", "fren", "suspansiyon"]:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		uv.add_child(r)
		var pn := _label(CarCatalog.UPGRADES[part]["name"], 20, Color(0.88, 0.9, 0.96), 800, true)
		pn.custom_minimum_size = Vector2(128, 0)
		r.add_child(pn)
		var segs := HBoxContainer.new()
		segs.add_theme_constant_override("separation", 4)
		segs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(segs)
		var arr: Array = []
		for i in CarCatalog.MAX_LEVEL:
			var sgp := Panel.new()
			sgp.custom_minimum_size = Vector2(28, 12)
			segs.add_child(sgp)
			arr.append(sgp)
		_g_upg_seg[part] = [arr, ucol[part]]
		var pr := _label("", 18, Color(0.8, 0.84, 0.92), 800, true)
		pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(pr)
		_g_upg_price[part] = pr
		var b2 := _g_btn("+", 24, Vector2(46, 30), ucol[part])
		b2.pressed.connect(func(): _upgrade(part))
		r.add_child(b2)
		_g_upg[part] = b2

	# Orta: araç değiştirme okları ve satın al / seç
	_g_prev = _g_btn("‹", 60, Vector2(90, 84), Color(1, 1, 1, 0.6))
	_g_prev.position = Vector2(560, 592)
	_g_prev.pressed.connect(func(): _view(-1))
	g.add_child(_g_prev)
	_g_action = _g_btn("", 30, Vector2(420, 84), G_ACC)
	_g_action.position = Vector2(664, 592)
	_g_action.pressed.connect(_garage_action)
	g.add_child(_g_action)
	_g_next = _g_btn("›", 60, Vector2(90, 84), Color(1, 1, 1, 0.6))
	_g_next.position = Vector2(1098, 592)
	_g_next.pressed.connect(func(): _view(1))
	g.add_child(_g_next)

	# Özelleştirme karoları (her biri gerçek parçayı değiştirir)
	var tiles := HBoxContainer.new()
	tiles.position = Vector2(30, 700)
	tiles.add_theme_constant_override("separation", 12)
	g.add_child(tiles)
	var tdef := [["paint", "BOYA", "ic_free"], ["rim", "JANT", "ic_car"], ["wing", "SPOILER", "ic_garage"], ["neon", "NEON", "ic_drift"],
		["livery", "KAPLAMA", "ic_ach"], ["lcolor", "KAPLAMA RENGİ", "ic_daily"]]
	for t in tdef:
		var tb := Button.new()
		tb.custom_minimum_size = Vector2(212, 104)
		tb.focus_mode = Control.FOCUS_ALL
		var acc := Color(0.45, 0.7, 1.0)
		tb.add_theme_stylebox_override("normal", neon_box(Color(acc.r, acc.g, acc.b, 0.45), 4, Color(0.015, 0.02, 0.035, 0.86), 0.0, 2))
		var tf := neon_box(Color(0.75, 0.9, 1.0), 18, Color(0.05, 0.1, 0.2, 0.95), 0.0, 3)
		tb.add_theme_stylebox_override("hover", tf)
		tb.add_theme_stylebox_override("focus", tf)
		tb.add_theme_stylebox_override("pressed", tf)
		tb.add_theme_stylebox_override("disabled", neon_box(Color(1, 1, 1, 0.1), 0, Color(0.02, 0.02, 0.03, 0.7), 0.0, 1))
		var tv := VBoxContainer.new()
		tv.set_anchors_preset(Control.PRESET_FULL_RECT)
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", 2)
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tb.add_child(tv)
		var ic := _icon(t[2], 34)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tv.add_child(ic)
		var tt := _label(t[1], 23, Color.WHITE, 900, true)
		tt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(tt)
		var tval := _label("", 17, Color(0.6, 0.82, 1.0), 800, true)
		tval.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tval.clip_text = true
		tval.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(tval)
		var key: String = t[0]
		tb.pressed.connect(func(): _style(key))
		tiles.add_child(tb)
		_g_style[key] = tb
		_g_tile_val[key] = tval

	# Alt araç şeridi
	_g_scroll = ScrollContainer.new()
	_g_scroll.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_g_scroll.offset_left = 30
	_g_scroll.offset_right = -30
	_g_scroll.offset_top = -262
	_g_scroll.offset_bottom = -104
	_g_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_g_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_g_scroll.follow_focus = true
	g.add_child(_g_scroll)
	_g_strip = HBoxContainer.new()
	_g_strip.add_theme_constant_override("separation", 12)
	_g_scroll.add_child(_g_strip)
	for i in CarCatalog.CARS.size():
		var car: Dictionary = CarCatalog.CARS[i]
		var cb := Button.new()
		cb.custom_minimum_size = Vector2(238, 150)
		cb.focus_mode = Control.FOCUS_ALL
		cb.clip_contents = true
		var sbg := TextureRect.new()
		sbg.texture = CarList._street_tex()
		sbg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sbg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		sbg.set_anchors_preset(Control.PRESET_FULL_RECT)
		sbg.offset_left = 3
		sbg.offset_right = -3
		sbg.offset_top = 3
		sbg.offset_bottom = -48
		sbg.modulate = Color(1, 1, 1, 0.85)
		sbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cb.add_child(sbg)
		var th := TextureRect.new()
		th.texture = _tex("cars/" + str(car["id"]))
		th.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		th.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		th.set_anchors_preset(Control.PRESET_FULL_RECT)
		th.offset_top = 4
		th.offset_bottom = -50
		th.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cb.add_child(th)
		var nm := _label(str(car["name"]), 20, Color.WHITE, 900, true)
		nm.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		nm.offset_left = 12
		nm.offset_right = -10
		nm.offset_top = -52
		nm.offset_bottom = -24
		nm.clip_text = true
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cb.add_child(nm)
		var info := _label("", 16, Color(0.8, 0.84, 0.92), 800, true)
		info.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		info.offset_left = 12
		info.offset_right = -10
		info.offset_top = -28
		info.offset_bottom = -4
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cb.add_child(info)
		var cls := _label(str(car["class"]), 22, Color.WHITE, 900, true)
		cls.position = Vector2(12, 6)
		cls.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cb.add_child(cls)
		var k := i
		cb.pressed.connect(func(): _g_pick(k))
		# 8.0 (sahip 2026-12-18): alttaki şeritte kol/ok tuşlarıyla gezerken üstteki büyük araba seçili karta göre değişir
		cb.focus_entered.connect(func(): _g_preview(k))
		_g_strip.add_child(cb)
		_g_cards.append([cb, info])

	# Alt düğmeler
	_g_back = _g_btn("‹  GERİ", 32, Vector2(240, 76), Color(0.8, 0.84, 0.92))
	_g_back.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_g_back.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_g_back.offset_left = 30
	_g_back.offset_right = 270
	_g_back.offset_top = -92
	_g_back.offset_bottom = -16
	_g_back.pressed.connect(_close_garage)
	g.add_child(_g_back)
	_g_race = _g_btn("▶  YARIŞA BAŞLA", 38, Vector2(470, 84), G_ACC)
	var rn := neon_box(G_ACC, 16, Color(0.55, 0.04, 0.03, 0.95), -0.18, 3)
	var rf := neon_box(Color(1.0, 0.75, 0.55), 26, Color(0.75, 0.08, 0.05, 1.0), -0.18, 4)
	_g_race.add_theme_stylebox_override("normal", rn)
	_g_race.add_theme_stylebox_override("hover", rf)
	_g_race.add_theme_stylebox_override("focus", rf)
	_g_race.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_g_race.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_g_race.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_g_race.offset_left = -500
	_g_race.offset_right = -30
	_g_race.offset_top = -98
	_g_race.offset_bottom = -14
	_g_race.pressed.connect(_g_start)
	g.add_child(_g_race)
	var hint := _label("LB RB: Araç   •   Sağ çubuk: 360°   •   A: Seç   •   B: Geri", 21, Color(0.7, 0.74, 0.82), 800, true)
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.offset_left = -460
	hint.offset_right = 460
	hint.offset_top = -74
	hint.offset_bottom = -36
	g.add_child(hint)
	# 8.8: 360° inceleme
	var inc := _g_btn("360°  İNCELE", 24, Vector2(230, 64), Color(0.55, 0.82, 1.0))
	inc.name = "Incele360"
	inc.set_anchors_preset(Control.PRESET_CENTER_TOP)
	inc.offset_left = -115
	inc.offset_right = 115
	inc.offset_top = 18
	inc.offset_bottom = 82
	g.add_child(inc)
	_inceleme = GarajInceleme.new()
	root.add_child(_inceleme)
	_inceleme.kur(self, g)
	inc.pressed.connect(func(): _serit.birak(); _inceleme.goster(true))
	_serit.ui = self

## Garaj düğmesi: eğik neon çerçeve, ortalanmış italik yazı
func _g_btn(text: String, px: int, sz: Vector2, accent: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = sz
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", menu_font(900))
	b.add_theme_font_size_override("font_size", int(px * 1.18))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.65))
	b.add_theme_stylebox_override("normal", neon_box(Color(accent.r, accent.g, accent.b, 0.6), 4, Color(0.03, 0.03, 0.045, 0.86), -0.12, 2))
	var f := neon_box(accent.lightened(0.4), 18, Color(accent.r * 0.35, accent.g * 0.25, accent.b * 0.22 + 0.03, 0.95), -0.12, 3)
	b.add_theme_stylebox_override("hover", f)
	b.add_theme_stylebox_override("focus", f)
	b.add_theme_stylebox_override("pressed", neon_box(Color.WHITE, 22, Color(accent.r * 0.5, accent.g * 0.35, accent.b * 0.3, 1.0), -0.12, 3))
	b.add_theme_stylebox_override("disabled", neon_box(Color(1, 1, 1, 0.15), 0, Color(0.03, 0.03, 0.04, 0.7), -0.12, 2))
	return b

var _clist: CarList

func _open_car_list() -> void:
	if _clist == null:
		_clist = CarList.new()
		_garage.get_parent().add_child(_clist)
		_clist.picked.connect(func(i: int):
			_clist.visible = false
			if i != _view_idx:
				var d := 1 if i > _view_idx else -1
				_view_idx = i
				_garage_refresh()
				_rebuild_car()
				_swap_anim(d)
			_g_focus_card())
		_clist.closed.connect(func():
			_clist.visible = false
			_g_focus_card())
	_clist.open_list()

func _g_set_tab(i: int) -> void:
	if i == 4:
		_close_garage()
		_open_settings()
		return
	_g_tab = i
	_garage_refresh()
	var first: Control = [_g_action, _g_style["rim"], _g_upg["motor"], _g_style["paint"]][i]
	if GameState.pad_active and not first.disabled:
		first.grab_focus()

func _g_pick(i: int) -> void:
	if i == _view_idx:
		# dokunmatikte ilk dokunuş kartı odaklar (önizleme); aynı dokunuş hemen satın alma/seçme yapmasın
		if Time.get_ticks_msec() - _g_preview_ms < 250:
			return
		_garage_action()
		return
	var d := 1 if i > _view_idx else -1
	_view_idx = i
	_garage_refresh()
	_rebuild_car()
	_place_camera()
	_swap_anim(d)

var _g_preview_ms := -10000

func _g_preview(i: int) -> void:
	if _garage == null or not _garage.visible or i == _view_idx or not GameState.pad_active:
		return
	_g_preview_ms = Time.get_ticks_msec()
	var d := 1 if i > _view_idx else -1
	_view_idx = i
	_garage_refresh()
	_rebuild_car()
	_swap_anim(d)

func _g_start() -> void:
	var id: String = CarCatalog.CARS[_view_idx]["id"]
	if GameState.owns(id):
		GameState.select_car(id)
	_start(GameState.MODE_RACE)

func _open_garage() -> void:
	# Garaj her açıldığında filo sahipliğini ve seçili aracı doğrula.
	# Eski kayıt dosyaları veya eksik sahiplik verisi araçların görünmesini engellemesin.
	GameState.unlock_all_cars()
	if CarCatalog.CARS.is_empty():
		push_error("Garaj açılamadı: CarCatalog.CARS boş.")
		return
	_view_idx = clampi(CarCatalog.index_of(GameState.car_id), 0, CarCatalog.CARS.size() - 1)
	_g_tab = 0
	_kiyas = GameState.car_id
	_menu_col.visible = false
	_garage.visible = true
	_garage_refresh()
	_rebuild_car()
	_place_camera()
	_g_focus_card()

## Seçili kartı odakla (yalnız kart odak alabiliyorsa: kol takılıyken)
func _g_focus_card() -> void:
	if _g_cards.size() > _view_idx and _g_cards[_view_idx].size() > 0:
		var c := _g_cards[_view_idx][0] as Control
		if c.focus_mode != Control.FOCUS_NONE:
			c.grab_focus()
		elif _g_scroll != null:
			_g_scroll.call_deferred("ensure_control_visible", c)

func _close_garage() -> void:
	_serit.birak()
	if _inceleme.acik:
		_inceleme.goster(false)
	_inceleme.isik = 0
	_inceleme.isik_uygula()
	_garage.visible = false
	_car_root.visible = true
	if _swap != null:
		_swap.kill()
	_car_root.position = CAR_POS
	_car_root.scale = Vector3.ONE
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
	_diag.add_theme_font_override("font", menu_font(800))
	_diag.add_theme_font_size_override("font_size", 26)
	_diag.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	_diag.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_diag.add_theme_constant_override("outline_size", 6)
	_diag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_diag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_diag.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_diag.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_diag.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_diag.offset_left = -1000
	_diag.offset_right = -30
	_diag.offset_top = -64
	_diag.offset_bottom = -16
	root.add_child(_diag)
	_diag_refresh()

func _diag_refresh() -> void:
	if _diag == null:
		return
	var pads := Input.get_connected_joypads()
	var names := []
	for d in pads:
		names.append("%d:%s" % [d, Input.get_joy_name(d)])
	_diag.text = GameState.GAME_NAME + " %s   |   KOL: %s   |   SON GİRİŞ: %s" % [GameState.VERSION_NAME, "bağlı değil" if pads.is_empty() else ", ".join(names), _diag_last]

func _input(event: InputEvent) -> void:
	if _garage != null and _garage.visible and not _inceleme.acik:
		if _serit.olay(event):
			get_viewport().set_input_as_handled()
			return
		# 8.8: garajda araç parmakla da döner
		if not (_clist and _clist.visible) and (event is InputEventScreenDrag or (event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) and event.device != InputEvent.DEVICE_ID_EMULATION)):
			var ek := get_viewport().get_visible_rect().size
			if Rect2(ek * Vector2(0.20, 0.13), ek * Vector2(0.54, 0.50)).has_point(event.position):
				_drag_yaw += event.relative.x * 0.008
				_idle_t = 0.0
				get_viewport().set_input_as_handled()
				return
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
	if _inceleme != null and _inceleme.acik and event.is_action_pressed("ui_cancel"):
		_inceleme.goster(false)
		get_viewport().set_input_as_handled()
		return
	if _menu_col.visible and event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER or event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			_drag_yaw += 0.5 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -0.5
			_idle_t = 0.0
			get_viewport().set_input_as_handled()
			return
	if _menu_col.visible and not _home_active and event.is_action_pressed("ui_cancel"):
		_go_home()
		get_viewport().set_input_as_handled()
		return
	if _env != null and _env.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_env()
			get_viewport().set_input_as_handled()
		return
	if _garage != null and _garage.visible and event is InputEventJoypadButton and event.pressed and (event.button_index == JOY_BUTTON_LEFT_SHOULDER or event.button_index == JOY_BUTTON_RIGHT_SHOULDER):
		_view(1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1)
		get_viewport().set_input_as_handled()
	elif _garage != null and _garage.visible and event.is_action_pressed("ui_cancel"):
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
	_swap_anim(d)
	# LB/RB ile değişince şeritteki odak da yeni araca kayar
	var fo := get_viewport().gui_get_focus_owner()
	if fo != null and _g_strip != null and fo.get_parent() == _g_strip and _g_cards.size() > _view_idx:
		_g_focus_card()
	elif not GameState.pad_active and _g_scroll != null and _g_cards.size() > _view_idx:
		_g_scroll.call_deferred("ensure_control_visible", _g_cards[_view_idx][0])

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

## 8.8: garaja girerken kullanılan araca göre farklar (yeşil iyi, turuncu kötü)
func _kiyasla(id: String, st: Dictionary, r: Dictionary) -> void:
	for v: Label in _g_vals.values():
		v.add_theme_color_override("font_color", Color.WHITE)
	if _kiyas == "" or id == _kiyas:
		return
	var o := GameState.car_stats(_kiyas)
	var ro := CarCatalog.ratings(o)
	var fark := {"HIZ": (float(st["top"]) - float(o["top"])) * 3.6, "İVME": CarCatalog.zero_to_100(st) - CarCatalog.zero_to_100(o),
		"FREN": CarCatalog.brake_100(st) - CarCatalog.brake_100(o), "YOL TUTUŞ": (float(r["YOL TUTUŞ"]) - float(ro["YOL TUTUŞ"])) * 10.0,
		"KONTROL": (float(r["KONTROL"]) - float(ro["KONTROL"])) * 10.0}
	for k: String in fark:
		var tam := k in ["HIZ", "FREN"]
		var d := snappedf(float(fark[k]), 1.0 if tam else 0.1)
		if absf(d) < 0.05:
			continue
		var iyi := d < 0.0 if k in ["İVME", "FREN"] else d > 0.0
		_g_vals[k].text += ("   %+d" % int(d)) if tam else ("   %+.1f" % d)
		_g_vals[k].add_theme_color_override("font_color", Color("64efb2") if iyi else Color("ffa377"))

func _garage_refresh() -> void:
	var car: Dictionary = CarCatalog.CARS[_view_idx]
	var id: String = car["id"]
	_car_root.visible = true
	if _cam != null:
		_place_camera()
	var owned := GameState.owns(id)
	var cfg := GameState.car_cfg(id)
	_g_money.text = GameState.format_money(GameState.money) + " ₺"
	_g_star.text = "%d/%d" % [GameState.total_stars(), GameState.CAREER.size() * 3]
	_g_lv.text = "SÜRÜCÜ  ·  SEVİYE %d" % GameState.driver_level()
	_g_xp.value = GameState.level_progress()
	_g_class.text = str(car["class"])
	_g_name.text = str(car["name"])
	_g_desc.text = car["desc"]
	var nstar: int = {"D": 1, "C": 2, "B": 3, "A": 4, "S": 5, "X": 5}.get(str(car["class"]), 3)
	_g_stars_row.text = "★".repeat(nstar) + "☆".repeat(5 - nstar)
	var st := GameState.car_stats(id)
	var r := CarCatalog.ratings(st)
	for k in _g_bars:
		_g_bars[k].value = r[k]
	_g_vals["HIZ"].text = "%d km/sa" % int(round(float(st["top"]) * 3.6))
	_g_vals["İVME"].text = "%.1f sn" % CarCatalog.zero_to_100(st)
	_g_vals["YOL TUTUŞ"].text = "%.1f" % (r["YOL TUTUŞ"] * 10.0)
	_g_vals["FREN"].text = "%d m" % int(round(CarCatalog.brake_100(st)))
	_g_vals["KONTROL"].text = "%.1f" % (r["KONTROL"] * 10.0)
	_kiyasla(id, st, r)
	var eng: Dictionary = car["body"].get("eng", {})
	var cyl := int(eng.get("cyl", 8))
	var hp := int(round(float(st.get("kw", 250.0)) * 1.341))
	_g_eng.text = ("ELEKTRİK MOTOR" if cyl == 0 else "%d SİLİNDİR  ·  %s" % [cyl, "V" + str(cyl) if cyl >= 8 else "BOXER " + str(cyl)]) if cyl != 16 else "W16  ·  QUAD TURBO"
	_g_perf.text = "%d HP   ·   %d kW   ·   %d kg" % [hp, int(st.get("kw", 250.0)), int(st.get("mass", 1500.0))]
	for e in _g_tabs:
		var on: bool = int(e[1]) == _g_tab
		var nb: Button = e[0]
		nb.add_theme_stylebox_override("normal", neon_box(G_ACC if on else Color(1, 1, 1, 0.12), 12 if on else 0,
			Color(0.42, 0.04, 0.03, 0.94) if on else Color(0.015, 0.016, 0.026, 0.8), -0.12, 2))
		var f := neon_box(Color(1.0, 0.7, 0.5), 18, Color(0.5, 0.05, 0.03, 0.95), -0.12, 3)
		nb.add_theme_stylebox_override("hover", f)
		nb.add_theme_stylebox_override("focus", f)
		nb.add_theme_stylebox_override("pressed", f)
	if GameState.car_id == id:
		_g_action.text = "✔ KULLANILIYOR"
	elif owned:
		_g_action.text = "BU ARACI SEÇ"
	else:
		_g_action.text = "SATIN AL  %s ₺" % GameState.format_money(int(car["price"]))
	_g_tile_val["paint"].text = GameState.PAINTS[int(cfg["paint"]) % GameState.PAINTS.size()]["name"].to_upper()
	_g_tile_val["rim"].text = CarCatalog.RIMS[int(cfg["rim"]) % CarCatalog.RIMS.size()]["name"]
	_g_tile_val["wing"].text = CarCatalog.WINGS[int(cfg["wing"]) % CarCatalog.WINGS.size()]
	_g_tile_val["neon"].text = CarCatalog.NEONS[int(cfg["neon"]) % CarCatalog.NEONS.size()]["name"]
	_g_tile_val["livery"].text = CarCatalog.LIVERIES[int(cfg.get("livery", 0)) % CarCatalog.LIVERIES.size()]
	_g_tile_val["lcolor"].text = CarCatalog.LIVERY_COLORS[int(cfg.get("lcolor", 0)) % CarCatalog.LIVERY_COLORS.size()]["name"]
	for key in _g_style:
		_g_style[key].disabled = not owned
	var total := 0
	for part in _g_upg:
		var lvl := int(cfg.get(part, 0))
		total += lvl
		var segs: Array = _g_upg_seg[part][0]
		var col: Color = _g_upg_seg[part][1]
		for i in segs.size():
			var sb := StyleBoxFlat.new()
			sb.bg_color = col if i < lvl else Color(1, 1, 1, 0.1)
			sb.skew = Vector2(-0.3, 0)
			sb.set_corner_radius_all(2)
			if i < lvl:
				sb.shadow_color = Color(col.r, col.g, col.b, 0.5)
				sb.shadow_size = 4
			segs[i].add_theme_stylebox_override("panel", sb)
		_g_upg_price[part].text = "EN ÜST" if lvl >= CarCatalog.MAX_LEVEL else GameState.format_money(GameState.upgrade_price(part, id)) + " ₺"
		_g_upg[part].disabled = not owned or lvl >= CarCatalog.MAX_LEVEL
	_g_upg_total.text = "Seviye %d/%d" % [total, _g_upg.size() * CarCatalog.MAX_LEVEL]
	_g_race.disabled = not owned
	for i in _g_cards.size():
		var cid: String = CarCatalog.CARS[i]["id"]
		var sel := i == _view_idx
		var cur := GameState.car_id == cid
		var acc := Color(1.0, 0.75, 0.2) if sel else (Color(1.0, 0.75, 0.2, 0.5) if cur else Color(1, 1, 1, 0.22))
		var bg := Color(0.22, 0.12, 0.02, 0.9) if sel else Color(0.03, 0.03, 0.045, 0.82)
		var cb: Button = _g_cards[i][0]
		cb.add_theme_stylebox_override("normal", neon_box(acc, 14 if sel else 0, bg, 0.0, 3 if sel else 2))
		var f2 := neon_box(Color(1.0, 0.85, 0.5), 18, Color(0.3, 0.15, 0.03, 0.95), 0.0, 3)
		# 8.4.1 (sahip 2026-12-19: "garajda araba seçerken aşağıdaki kaynıyor"): dokunmatikte kartlar odak almaz ve
		# parmağın altındaki kart ayrıca parlamaz; şerit kaymaz, yalnız seçili kart altın çerçevelidir. Kol takılıyken odak
		# parlaması ve önizleme eskisi gibi.
		cb.focus_mode = Control.FOCUS_ALL if GameState.pad_active else Control.FOCUS_NONE
		cb.add_theme_stylebox_override("hover", f2 if GameState.pad_active else cb.get_theme_stylebox("normal"))
		cb.add_theme_stylebox_override("focus", f2)
		var info: Label = _g_cards[i][1]
		if cur:
			info.text = "✔ KULLANILIYOR"
			info.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
		elif GameState.owns(cid):
			info.text = "SAHİPSİN"
			info.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
		else:
			info.text = "%s ₺" % GameState.format_money(int(CarCatalog.CARS[i]["price"]))
			info.add_theme_color_override("font_color", Color(0.8, 0.84, 0.92))
			cb.get_child(0).modulate = Color(0.55, 0.55, 0.6, 0.85)
		if GameState.owns(cid):
			cb.get_child(0).modulate = Color.WHITE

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
	"KAMERA ya da Select ile kamerayı değiştir. R1 gaz, R2 nitro, L1 fren, L2 el freni; durunca ikisi de geri vites.",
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
	# geniş ekranda ortala (sahip: "her şey sola kayık")
	var ldx := maxf((get_viewport().get_visible_rect().size.x - 1920.0) * 0.5, 0.0)
	for c in [stripe, lt, li, tip, lo, brand]:
		c.position.x += ldx
	# 8.8: ekranın üç görüntü tamponu da yükleme ekranıyla dolsun; yoksa sahne kurulurken eski menü karesi görünebiliyor
	for i in 5:
		await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/Race.tscn")

func _start(mode: String) -> void:
	# 5.2: önce YARIŞ ORTAMI (pist, saat, hava), BAŞLA ile yarış
	if _env == null:
		_env = EnvPicker.new()
		_env.visible = false
		_career.get_parent().add_child(_env)
		_env.setup(self)
		_env.launch.connect(func(): _env.visible = false; _launch(_env_mode))
		_env.closed.connect(_close_env)
	_env_mode = mode
	_env_back = get_viewport().gui_get_focus_owner()
	# Arkadaki menü/garaj düğmeleri kol odağını çalmasın: kardeşleri gizle, kapanınca geri aç
	_env_hidden.clear()
	for c in _env.get_parent().get_children():
		if c != _env and c is CanvasItem and c.visible:
			_env_hidden.append(c)
			c.visible = false
	_env.visible = true
	_env.open(mode, _MODE_TITLES.get(mode, "YARIŞ"))

func _close_env() -> void:
	_env.visible = false
	for c in _env_hidden:
		if is_instance_valid(c):
			c.visible = true
	_env_hidden.clear()
	if _env_back != null and is_instance_valid(_env_back) and _env_back.is_visible_in_tree():
		_env_back.grab_focus()

func _launch(mode: String) -> void:
	# Kol bağlı değilken de yarış sahnesi açılabilsin; kullanıcı kolu oyun sırasında bağlayabilir.
	# Sürüş girdileri yine yalnızca Bluetooth gamepad üzerinden gelir.
	if Input.get_connected_joypads().is_empty():
		_diag_last = "KOL BAĞLI DEĞİL - YARIŞ AÇILIYOR"
	else:
		_diag_last = "GAMEPAD HAZIR"
	_diag_refresh()
	GameState.mode = mode
	GameState.career_event = -1
	_go_race(_MODE_TITLES.get(mode, "YARIŞ"))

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
	_career = CareerMap.new()
	_career.visible = false
	root.add_child(_career)
	_career.setup(self)
	_career.start_event.connect(_start_event)
	_career.closed.connect(_close_career)

func _open_career() -> void:
	_menu_col.visible = false
	_career.visible = true
	_career.open()

func _close_career() -> void:
	_career.visible = false
	_menu_col.visible = true
	_refresh()
	_career_btn.grab_focus()

func _start_event(i: int) -> void:
	if i < 0 or i >= GameState.CAREER.size() or not GameState.tier_unlocked(int(GameState.CAREER[i]["tier"])):
		return
	GameState.career_event = i
	GameState.mode = {"drift": GameState.MODE_DRIFT, "elim": GameState.MODE_ELIM}.get(GameState.CAREER[i]["type"], GameState.MODE_RACE)
	_go_race(GameState.event()["name"])

## 8.8: çevrim içi oda ekranı
func _cevrim_ici() -> void:
	if is_instance_valid(_odalar):
		return
	_odalar = (load("res://scripts/online_lobby.gd") as GDScript).new()
	_odalar.set("ui", self)
	add_child(_odalar)

func _start_local_gamepad() -> void:
	GameState.career_event = -1
	GameState.mode = GameState.MODE_RACE
	get_tree().change_scene_to_file("res://scenes/LocalRace.tscn")
