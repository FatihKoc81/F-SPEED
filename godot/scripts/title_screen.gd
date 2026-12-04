class_name TitleScreen
extends CanvasLayer
## Giriş ekranı (sahip 2026-12-04: "giriş ekranını geliştir"): oyun açılışında bir kez görünür. Logo, neon başlık,
## kayan ışık çizgileri ve yanıp sönen "BAŞLAMAK İÇİN DOKUN"; dokunuş, tuş ya da kol tuşu ile menüye geçer.

signal dismissed

static var shown := false

var _root: Control
var _logo: TextureRect
var _title: Label
var _glow: Label
var _press: Label
var _lines: Array = []
var _t := 0.0
var _closing := false

func _ready() -> void:
	layer = 15
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var bg := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.015, 0.08, 1.0))
	g.set_color(1, Color(0.0, 0.0, 0.01, 1.0))
	g.add_point(0.55, Color(0.04, 0.02, 0.09, 1.0))
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.45)
	gt.fill_to = Vector2(1.1, 1.1)
	bg.texture = gt
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	# Kayan neon çizgiler (hız hissi)
	var cols := [Color(1.0, 0.3, 0.15, 0.55), Color(0.3, 0.85, 1.0, 0.5), Color(0.75, 0.3, 1.0, 0.45)]
	for i in 14:
		var r := ColorRect.new()
		r.color = cols[i % cols.size()]
		r.size = Vector2(randf_range(160, 520), randf_range(2, 5))
		r.position = Vector2(randf_range(-600, 1920), randf_range(80, 1000))
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.set_meta("v", randf_range(900, 2200))
		_root.add_child(r)
		_lines.append(r)
	_logo = TextureRect.new()
	_logo.texture = load("res://assets/fspeed_icon.png")
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.size = Vector2(300, 300)
	_logo.position = Vector2(810, 110)
	_logo.pivot_offset = Vector2(150, 150)
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_logo)
	_glow = _label(GameState.GAME_NAME, 190, Color(1.0, 0.3, 0.12, 0.45))
	_glow.position = Vector2(0, 440)
	_glow.add_theme_constant_override("outline_size", 40)
	_glow.add_theme_color_override("font_outline_color", Color(1.0, 0.25, 0.1, 0.25))
	_glow.visible = false  # sahip 2026-12-04: parlama yok, düz F-SPEED
	_root.add_child(_glow)
	_title = _label(GameState.GAME_NAME, 190, Color.WHITE)
	_title.position = Vector2(0, 440)
	_title.add_theme_constant_override("outline_size", 4)
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_title.pivot_offset = Vector2(960, 110)
	_root.add_child(_title)
	var sub := _label("GECE PİST YARIŞI  ·  KARİYER  ·  DRAFT  ·  MANUEL VİTES", 38, Color(0.43, 0.91, 1.0))
	sub.position = Vector2(0, 680)
	_root.add_child(sub)
	_press = _label("BAŞLAMAK İÇİN DOKUN  ·  A TUŞU", 46, Color(1.0, 0.85, 0.3))
	_press.position = Vector2(0, 840)
	_root.add_child(_press)
	var ver := _label("SÜRÜM %s   ·   SÜRÜCÜ SV %d   ·   ★ %d" % [GameState.VERSION_NAME, GameState.driver_level(), GameState.total_stars()], 26, Color(0.6, 0.65, 0.75))
	ver.position = Vector2(0, 990)
	_root.add_child(ver)
	_title.scale = Vector2(1.6, 1.6)
	_title.modulate.a = 0.0
	_logo.scale = Vector2(0.4, 0.4)
	var tw := create_tween().set_parallel()
	tw.tween_property(_title, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_title, "modulate:a", 1.0, 0.4)
	tw.tween_property(_logo, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _label(text: String, size_px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.size = Vector2(1920, size_px * 1.3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", GameState.ui_font(900, true))
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _process(delta: float) -> void:
	_t += delta
	for r in _lines:
		r.position.x += float(r.get_meta("v")) * delta
		if r.position.x > 1960:
			r.position = Vector2(-r.size.x - randf_range(0, 400), randf_range(80, 1000))
	_press.modulate.a = 0.45 + 0.55 * absf(sin(_t * 2.6))
	_logo.rotation = sin(_t * 1.2) * 0.04

func _input(event: InputEvent) -> void:
	if _closing:
		return
	var go := false
	if event is InputEventScreenTouch and event.pressed:
		go = true
	elif event is InputEventMouseButton and event.pressed:
		go = true
	elif event is InputEventJoypadButton and event.pressed:
		go = true
	elif event is InputEventKey and event.pressed and not event.echo:
		go = true
	if go:
		get_viewport().set_input_as_handled()
		dismiss()

func dismiss() -> void:
	if _closing:
		return
	_closing = true
	shown = true
	dismissed.emit()
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)
