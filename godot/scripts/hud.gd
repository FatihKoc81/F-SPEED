class_name RaceHUD
extends CanvasLayer
## Yarış arayüzü: sıra, tur, süreler, hız göstergesi, mini harita, sıralama listesi, mesajlar,
## duraklatma ve sonuç panelleri. Tümü koddan kurulur, 1920x1080 tabanında ölçeklenir.

signal pause_pressed
signal resume_pressed
signal restart_pressed
signal menu_pressed
signal camera_pressed
signal replay_pressed
signal photo_pressed

var player: RaceCar
var cars: Array = []
var total_laps := 3
var race_mode := "race"

var touch: TouchControls
var speedo: Speedometer
var minimap: Minimap
var ayna: DikizAynasi
var _pos_label: Label
var _pos_total: Label
var _lap_label: Label
var _time_label: Label
var _lap_time_label: Label
var _best_label: Label
var _board: VBoxContainer
var _msg: Label
var _sub_msg: Label
var rehber_yazi: Label  # 8.8: bölüm süresi / hava koridoru
var _pause_panel: Control
var _result_panel: Control
var _result_title: Label
var _result_body: Label
var _lights: Array[Panel] = []
var _light_box: HBoxContainer
var _msg_tween: Tween
# SHIFT (2.0.0): puan bildirimleri, Hassas/Agresif toplamları, sürücü seviyesi, draft göstergesi
var _feed: VBoxContainer
var _prec_label: Label
var _agg_label: Label
var _prec_bar: ColorRect
var _agg_bar: ColorRect
var _level_label: Label
var _draft_label: Label
var _gear_hint: Label
const PREC_COL := Color(0.55, 0.78, 0.92)
const AGG_COL := Color(0.95, 0.46, 0.38)

const ORANGE := Color(1.0, 0.38, 0.14)
const CYAN := Color(0.78, 0.84, 0.9)

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var corner_layout := GameState.is_coast_track() or GameState.is_alpine()
	# Sol üst: sıra ve tur
	var tl_card := _card(ORANGE)
	tl_card.position = Vector2(36, 28)
	root.add_child(tl_card)
	var tl := VBoxContainer.new()
	tl.add_theme_constant_override("separation", 0)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_card.add_child(tl)
	var ranking := _label("POZİSYON", 18, Color(0.7, 0.75, 0.85), 800)
	tl.add_child(ranking)
	if corner_layout and GameState.mode == GameState.MODE_DRIFT:
		tl_card.visible = false
	var pos_row := HBoxContainer.new()
	pos_row.add_theme_constant_override("separation", 6)
	tl.add_child(pos_row)
	_pos_label = _label("1", 80, Color.WHITE, 900, true)
	pos_row.add_child(_pos_label)
	_pos_total = _label("/4", 36, Color(0.75, 0.8, 0.9), 800, true)
	_pos_total.size_flags_vertical = Control.SIZE_SHRINK_END
	pos_row.add_child(_pos_total)
	_lap_label = _label("TUR 1/3", 28, ORANGE, 900, true)
	tl.add_child(_lap_label)
	_board = VBoxContainer.new()
	_board.add_theme_constant_override("separation", 2)
	tl.add_child(_board)

	# Üst orta: süreler
	var tc_card := _card(CYAN)
	tc_card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	# 8.7: dikiz aynası üst ortada; süre kutusu soluna kayar
	tc_card.position = Vector2(-615 if DikizAynasi.acik() else -180, 24)
	tc_card.custom_minimum_size = Vector2(360, 0)
	root.add_child(tc_card)
	var tc := VBoxContainer.new()
	tc.add_theme_constant_override("separation", 0)
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tc_card.add_child(tc)
	_time_label = _label("0:00.00", 50, Color.WHITE, 900, true)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc.add_child(_time_label)
	_lap_time_label = _label("TUR  0:00.00", 23, Color(0.8, 0.86, 0.95), 700)
	_lap_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc.add_child(_lap_time_label)
	_best_label = _label("EN İYİ  --:--.--", 22, CYAN, 700)
	_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc.add_child(_best_label)
	rehber_yazi = _label("", 21, CYAN, 800)
	rehber_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rehber_yazi.visible = false
	tc.add_child(rehber_yazi)

	if corner_layout:
		tc_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		tc_card.offset_left = -360
		tc_card.offset_right = -40
		tc_card.offset_top = 26
		tc_card.custom_minimum_size = Vector2(320,0)
		_lap_label.reparent(tc)
		tc.move_child(_lap_label,0)
		_lap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_best_label.visible = false
		_pos_label.add_theme_font_size_override("font_size",67)
	if DikizAynasi.acik():
		ayna = DikizAynasi.new()
		root.add_child(ayna)
		ayna.set_anchors_preset(Control.PRESET_CENTER_TOP)
		ayna.offset_left = -DikizAynasi.BOYUT.x * 0.5
		ayna.offset_right = DikizAynasi.BOYUT.x * 0.5
		ayna.offset_top = 22
		ayna.offset_bottom = 22 + DikizAynasi.BOYUT.y

	# Sağ üst: kamera, duraklat, mini harita
	var top_right := HBoxContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.position = Vector2(-330, 30)
	top_right.size = Vector2(290, 90)
	top_right.alignment = BoxContainer.ALIGNMENT_END
	top_right.add_theme_constant_override("separation", 16)
	root.add_child(top_right)
	if corner_layout:
		top_right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		top_right.offset_left = -635
		top_right.offset_right = -380
		top_right.offset_top = 26
	var cam_btn := _button("KAMERA", 22, Vector2(140, 72))
	cam_btn.pressed.connect(func(): camera_pressed.emit())
	top_right.add_child(cam_btn)
	var pause_btn := _button("II", 30, Vector2(84, 72))
	pause_btn.pressed.connect(func(): pause_pressed.emit())
	top_right.add_child(pause_btn)
	var mm_bg := Panel.new()
	mm_bg.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mm_bg.position = Vector2(-318, 122)
	mm_bg.size = Vector2(270, 270)
	mm_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm_bg.add_theme_stylebox_override("panel", _card_style(Color(1, 1, 1, 0.0), 135))
	root.add_child(mm_bg)
	minimap = Minimap.new()
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.position = Vector2(-308, 132)
	minimap.size = Vector2(250, 250)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(minimap)

	# Alt orta: hız göstergesi
	speedo = Speedometer.new()
	speedo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	speedo.position = Vector2(-170, -282)
	speedo.size = Vector2(340, 272)
	speedo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(speedo)

	# Puan akışı (sağ orta) ve sürücü profili (sol alt)
	_feed = VBoxContainer.new()
	# Sağda mini haritanın altında, NİTRO/DRİFT düğmelerinin solunda/üstünde (ekran kontrolleriyle çakışmaz)
	_feed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_feed.position = Vector2(-860, 410)
	_feed.size = Vector2(480, 200)
	_feed.alignment = BoxContainer.ALIGNMENT_END
	_feed.add_theme_constant_override("separation", 4)
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_feed)
	var prof_card := _card(Color(0.7, 0.72, 0.76))
	prof_card.modulate.a = 0.85
	# Sol üstte sıralama kartının altında (sol alttaki direksiyon simidiyle çakışmaz)
	prof_card.position = Vector2(36, 420)
	root.add_child(prof_card)
	var prof := VBoxContainer.new()
	prof.add_theme_constant_override("separation", 2)
	prof.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prof_card.add_child(prof)
	_level_label = _label("SÜRÜCÜ SV 1", 16, Color(0.78, 0.8, 0.84), 800, true)
	prof.add_child(_level_label)
	_prec_label = _label("HASSAS  0", 19, PREC_COL, 800, true)
	prof.add_child(_prec_label)
	_agg_label = _label("AGRESİF  0", 19, AGG_COL, 800, true)
	prof.add_child(_agg_label)
	var bar_bg := ColorRect.new()
	bar_bg.color = Color(1, 1, 1, 0.12)
	bar_bg.custom_minimum_size = Vector2(320, 8)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prof.add_child(bar_bg)
	_prec_bar = ColorRect.new()
	_prec_bar.color = PREC_COL
	_prec_bar.size = Vector2(0, 12)
	_prec_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(_prec_bar)
	_agg_bar = ColorRect.new()
	_agg_bar.color = AGG_COL
	_agg_bar.size = Vector2(0, 12)
	_agg_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(_agg_bar)
	_draft_label = _label("DRAFT", 28, Color(0.8, 0.92, 0.86), 900, true)
	_draft_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_draft_label.position = Vector2(176, -196)
	_draft_label.size = Vector2(300, 56)
	_draft_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_draft_label.visible = false
	root.add_child(_draft_label)
	_gear_hint = _label("", 30, Color(1.0, 0.25, 0.2), 900, true)
	_gear_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_gear_hint.position = Vector2(170, -120)
	_gear_hint.size = Vector2(260, 50)
	root.add_child(_gear_hint)

	# Mesajlar ve start ışıkları
	_msg = _label("", 120, ORANGE, 900, true)
	_msg.set_anchors_preset(Control.PRESET_CENTER)
	_msg.position = Vector2(-700, -170)
	_msg.size = Vector2(1400, 160)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.pivot_offset = Vector2(700, 80)
	root.add_child(_msg)
	_sub_msg = _label("", 40, Color.WHITE, 800, true)
	_sub_msg.set_anchors_preset(Control.PRESET_CENTER)
	_sub_msg.position = Vector2(-700, -20)
	_sub_msg.size = Vector2(1400, 60)
	_sub_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_sub_msg)
	_light_box = HBoxContainer.new()
	_light_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_light_box.position = Vector2(-190, 230)
	_light_box.size = Vector2(380, 100)
	_light_box.add_theme_constant_override("separation", 26)
	_light_box.visible = false
	root.add_child(_light_box)
	for i in 3:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(100, 100)
		_set_light(p, Color(0.15, 0.03, 0.03))
		_light_box.add_child(p)
		_lights.append(p)

	touch = TouchControls.new()
	touch.visible = TouchControls.should_show()
	root.add_child(touch)
	if corner_layout:
		# Keep the outer corners for the steering wheel and throttle on touch devices.
		mm_bg.visible = false
		prof_card.visible = false
		minimap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		minimap.offset_left = 455 if touch.visible else 32
		minimap.offset_top = -328
		minimap.size = Vector2(300,300)
		speedo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		speedo.offset_left = -862 if touch.visible else -369
		speedo.offset_top = -365
		speedo.size = Vector2(340,272)
		_draft_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_draft_label.offset_left = -148
		_draft_label.offset_top = -78
		_draft_label.size = Vector2(296,48)
		_gear_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_gear_hint.offset_left = -135
		_gear_hint.offset_top = -117
		_gear_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_gear_hint.size = Vector2(270,45)

	_pause_panel = _make_panel("DURAKLATILDI", [["DEVAM", func(): resume_pressed.emit()], ["FOTOĞRAF MODU", func(): photo_pressed.emit()], ["YENİDEN BAŞLA", func(): restart_pressed.emit()], ["ANA MENÜ", func(): menu_pressed.emit()]])
	if RaceNet.phase == "loading":  # 8.8: çevrim içi yarış durmaz
		_pause_panel.free()
		_pause_panel = _make_panel("YARIŞ SÜRÜYOR", [["DEVAM", func(): resume_pressed.emit()], ["ODADAN ÇIK", func(): menu_pressed.emit()]])
	root.add_child(_pause_panel)
	_result_panel = _make_panel("YARIŞ BİTTİ", [["TEKRAR YARIŞ", func(): restart_pressed.emit()], ["TEKRARI İZLE", func(): replay_pressed.emit()], ["ANA MENÜ", func(): menu_pressed.emit()]])
	if RaceNet.phase == "loading":
		_result_panel.free()
		_result_panel = _make_panel("FİNİŞ", [["ANA MENÜ", func(): menu_pressed.emit()]])
	root.add_child(_result_panel)

## Yarı saydam koyu kart (sol kenarda renkli ince şerit): modern yarış HUD'u
static func _card_style(accent: Color, radius := 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.015, 0.02, 0.04, 0.58)
	sb.set_corner_radius_all(radius)
	sb.border_color = accent
	sb.border_width_left = 4 if accent.a > 0.0 else 0
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 8
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 8
	sb.content_margin_bottom = 12
	return sb

func _card(accent: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _card_style(accent))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pc

func _label(text: String, size_px: int, color: Color, weight := 800, italic := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", GameState.ui_font(weight, italic))
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 6 if GameState.quality >= 2 else 0)  # 8.7: her harf üç kez çiziliyordu; hafif kalitede iki
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func style_button(b: Button, size_px: int, accent := ORANGE) -> void:
	b.add_theme_font_override("font", GameState.ui_font(900, true))
	b.add_theme_font_size_override("font_size", size_px)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.05, 0.09, 0.78) if state != "pressed" else Color(accent.r, accent.g, accent.b, 0.85)
		sb.border_color = accent if state != "normal" else Color(accent.r, accent.g, accent.b, 0.7)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(18)
		sb.content_margin_left = 24
		sb.content_margin_right = 24
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		if state == "focus":
			# Oyun kolu ile seçilen düğme: belirgin parlak çerçeve
			sb.bg_color = Color(accent.r * 0.3, accent.g * 0.3, accent.b * 0.3, 0.9)
			sb.border_color = accent.lightened(0.25)
			sb.set_border_width_all(6)
			sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.55)
			sb.shadow_size = 18
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)

func _button(text: String, size_px: int, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	style_button(b, size_px)
	return b

func _make_panel(title: String, actions: Array) -> Control:
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.01, 0.03, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.visible = false
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-380, -330)
	box.size = Vector2(760, 660)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	shade.add_child(box)
	var t := _label(title, 84, ORANGE, 900, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var body := _label("", 29, Color.WHITE, 700)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.visible = false
	box.add_child(body)
	for a in actions:
		var b := _button(a[0], 36, Vector2(560, 82))
		b.focus_mode = Control.FOCUS_ALL
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if not shade.has_meta("first"):
			shade.set_meta("first", b)
		b.pressed.connect(a[1])
		box.add_child(b)
	shade.set_meta("title", t)
	shade.set_meta("body", body)
	return shade

func _set_light(p: Panel, c: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(50)
	sb.border_color = Color(0.05, 0.05, 0.07)
	sb.set_border_width_all(6)
	if c.get_luminance() > 0.3:
		sb.shadow_color = Color(c.r, c.g, c.b, 0.6)
		sb.shadow_size = 24
	p.add_theme_stylebox_override("panel", sb)

func bind(p: RaceCar, all: Array, track: Track, laps: int, mode: String) -> void:
	if ayna:
		ayna.bagla(p)
	player = p
	cars = all
	total_laps = laps
	race_mode = mode
	speedo.car = p
	minimap.cars = all
	minimap.player = p
	minimap.set_track(track)
	_pos_total.text = "/%d" % all.size()
	var single := all.size() <= 1
	_pos_label.visible = not single
	_pos_total.visible = not single

## Eleme sonrası araç sayısı
func refresh_total() -> void:
	_pos_total.text = "/%d" % cars.size()

func set_countdown(step: int) -> void:
	# step: 3,2,1 = kırmızı ışık sayısı; 0 = yeşil; -1 gizle
	_light_box.visible = step >= 0
	for i in 3:
		var on := step > 0 and i < 4 - step
		_set_light(_lights[i], Color(1.0, 0.1, 0.08) if on else Color(0.15, 0.03, 0.03))
		if step == 0:
			_set_light(_lights[i], Color(0.15, 1.0, 0.35))
	if step > 0:
		flash(str(step), Color.WHITE, 0.8)
	elif step == 0:
		flash("BAŞLA!", Color(0.25, 1.0, 0.45), 1.0)

func flash(text: String, color := ORANGE, duration := 1.6, sub := "") -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", color)
	_sub_msg.text = sub
	_msg.modulate.a = 1.0
	_sub_msg.modulate.a = 1.0
	_msg.scale = Vector2(1.35, 1.35)
	if _msg_tween:
		_msg_tween.kill()
	_msg_tween = create_tween()
	_msg_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_msg_tween.tween_property(_msg, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_msg_tween.tween_interval(duration)
	_msg_tween.tween_property(_msg, "modulate:a", 0.0, 0.35)
	_msg_tween.parallel().tween_property(_sub_msg, "modulate:a", 0.0, 0.35)

## Puan bildirimi: kısa süre görünür, yukarı kayıp kaybolur (en çok 5 satır)
func add_points(text: String, value: int, precision: bool) -> void:
	var l := _label("%s  +%d" % [text, value], 30, PREC_COL if precision else AGG_COL, 900, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.custom_minimum_size = Vector2(480, 42)
	_feed.add_child(l)
	while _feed.get_child_count() > 4:
		var old := _feed.get_child(0)
		_feed.remove_child(old)
		old.queue_free()
	l.modulate.a = 0.0
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.15)
	tw.tween_interval(1.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

func set_points(prec: int, agg: int) -> void:
	_prec_label.text = "HASSAS  %d" % prec
	_agg_label.text = "AGRESİF  %d" % agg
	var tot := maxf(float(prec + agg), 1.0)
	var w := 320.0 * clampf(float(prec + agg) / 3000.0, 0.05, 1.0) if prec + agg > 0 else 0.0
	_prec_bar.size = Vector2(w * prec / tot, 8)
	_agg_bar.position = Vector2(w * prec / tot, 0)
	_agg_bar.size = Vector2(w * agg / tot, 8)

func show_pause(on: bool) -> void:
	_pause_panel.visible = on
	touch.release_all()
	if on:
		_pause_panel.get_meta("first").grab_focus()
	else:
		var f := get_viewport().gui_get_focus_owner()
		if f:
			f.release_focus()

func is_paused_panel() -> bool:
	return _pause_panel.visible

## Duraklatma girişi burada (HUD duraklatmada da çalışır): Start/Esc aç-kapa, B/geri devam
func _input(event: InputEvent) -> void:
	if _result_panel.visible or not visible:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _pause_panel.visible:
			resume_pressed.emit()
		else:
			pause_pressed.emit()
	elif _pause_panel.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume_pressed.emit()

func show_results(title: String, body: String) -> void:
	_result_panel.get_meta("title").text = title
	var b: Label = _result_panel.get_meta("body")
	b.text = body
	b.visible = true
	_result_panel.visible = true
	touch.release_all()
	_result_panel.get_meta("first").grab_focus()

func hide_results() -> void:
	_result_panel.visible = false

func reopen_results() -> void:
	_result_panel.visible = true
	_result_panel.get_meta("first").grab_focus()

func _process(_d: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if player.track.is_coast() or player.track.is_alpine():
		var buttons := touch.visible and not GameState.touch_hidden()
		minimap.position.x = 455 if buttons else 32
		speedo.position.x = speedo.get_parent().size.x - (862 if buttons else 369)
	var shown_lap := clampi(player.lap, 1, total_laps)
	if race_mode == GameState.MODE_FREE:
		_lap_label.text = "TUR %d" % maxi(player.lap, 1)
	else:
		_lap_label.text = "TUR %d/%d" % [shown_lap, total_laps]
	_time_label.text = GameState.format_time(player.race_time) if player.race_time > 0.0 else "0:00.00"
	var lt := player.race_time - player.lap_start if player.lap > 0 else 0.0
	_lap_time_label.text = "TUR  " + GameState.format_time(lt) if lt > 0.0 else "TUR  0:00.00"
	if player.track.sprint_end >= 0:
		var progress := clampf(float(player.track_idx)/player.track.sprint_end,0.,1.) if player.lap > 0 else 0.
		var meters := roundi((1.0-progress)*player.track.sprint_end*player.track.length/player.track.count())
		_lap_label.text = "SPRİNT  ·  %%%d" % int(progress*100)
		_lap_time_label.text = "FİNİŞE  %d m" % meters
	var best := player.best_lap
	var rec: float = GameState.best_for(GameState.race_track())[0]
	if rec > 0.0 and (best <= 0.0 or rec < best):
		best = rec
	_best_label.text = "EN İYİ  " + GameState.format_time(best)
	_level_label.text = "SÜRÜCÜ SV %d  ·  %s" % [GameState.driver_level(), GameState.driver_style()]
	_draft_label.visible = player.draft > 0.2
	if _draft_label.visible:
		_draft_label.text = "DRAFT " + "▲".repeat(clampi(int(player.draft * 3.0) + 1, 1, 3))
	if player.is_manual():
		var rf := player.rpm_frac()
		_gear_hint.text = "VİTES ▲" if rf > 0.9 and player.gear_sel < 6 else ("MANUEL" if rf > 0.05 else "")
		_gear_hint.add_theme_color_override("font_color", Color(1.0, 0.25, 0.2) if rf > 0.9 else Color(0.75, 0.8, 0.9))
	else:
		_gear_hint.text = ""
	if cars.size() > 1:
		var order := standings()
		_pos_label.text = str(order.find(player) + 1)
		_update_board(order)

func standings() -> Array:
	var order := cars.duplicate()
	order.sort_custom(func(a, b):
		if a.is_finished and b.is_finished:
			return a.finish_time < b.finish_time
		if a.is_finished != b.is_finished:
			return a.is_finished
		return a.progress() > b.progress())
	return order

func _update_board(order: Array) -> void:
	# 5.2 (sahip görseli): her satır kart; oyuncu satırı kırmızı, sağda oyuncuya göre fark (sn)
	var shown := mini(5, order.size())
	var start := clampi(order.find(player)-2,0,order.size()-shown)
	while _board.get_child_count() < shown:
		var row := PanelContainer.new()
		row.custom_minimum_size = Vector2(300, 0)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(hb)
		var n := _label("", 22, Color.WHITE, 900, true)
		n.custom_minimum_size = Vector2(26, 0)
		hb.add_child(n)
		var nm := _label("", 22, Color.WHITE, 700)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.clip_text = true
		hb.add_child(nm)
		var gp := _label("", 20, Color(0.85, 0.9, 1.0), 700)
		gp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hb.add_child(gp)
		_board.add_child(row)
	var pp: float = player.progress()
	var v := maxf(absf(player.linear_velocity.length()), 25.0)
	for i in _board.get_child_count():
		var row: PanelContainer = _board.get_child(i)
		row.visible = i < shown
		if not row.visible:
			continue
		var c: RaceCar = order[start+i]
		var me := c == player
		if not row.has_meta("player_row") or row.get_meta("player_row") != me:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.78, 0.07, 0.06, 0.88) if me else Color(0.02, 0.025, 0.035, 0.62)
			sb.content_margin_left = 12
			sb.content_margin_right = 12
			sb.content_margin_top = 2
			sb.content_margin_bottom = 2
			sb.skew = Vector2(-0.12, 0)
			row.add_theme_stylebox_override("panel", sb)
			row.set_meta("player_row",me)
		var hb: HBoxContainer = row.get_child(0)
		(hb.get_child(0) as Label).text = str(start + i + 1)
		(hb.get_child(1) as Label).text = "Sen" if me else c.driver_name
		var gl: Label = hb.get_child(2)
		if me:
			gl.text = ""
		elif c.is_finished and not player.is_finished:
			gl.text = "BİTİRDİ"
		else:
			var gap := (pp - c.progress()) * player.track.length / player.track.count() / v
			if player.track.is_coast():
				# Use the last common timing point. Grid rows may not yet share one.
				var point := int(minf(pp,c.progress()))
				if c.is_finished and player.is_finished:
					gap = c.finish_time - player.finish_time
				elif point >= 0 and point < mini(c.coast_times.size(),player.coast_times.size()):
					var opp := c.coast_times[point]
					var mine := player.coast_times[point]
					if opp > 0.0 and mine > 0.0:
						gap = opp - mine
			gl.text = ("%s%.2f s" if player.track.is_coast() else "%s%.3f") % ["+" if gap >= 0.0 else "-", absf(gap)]
			gl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.6) if gap >= 0.0 else Color(1.0, 0.75, 0.5))
