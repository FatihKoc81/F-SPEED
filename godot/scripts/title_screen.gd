class_name TitleScreen
extends CanvasLayer
## Sinematik giriş: ana menünün 3B şehir/showroom sahnesi görünür kalır; dokunuşla ana menüye geçilir.

signal dismissed

static var shown := false

var _root: Control
var _logo: TextureRect
var _title: Label
var _press: Label
var _lines: Array[ColorRect] = []
var _time := 0.0
var _closing := false

func _ready() -> void:
	layer = 15
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# 3B araçlar ve şehir arkada görünmeye devam etsin.
	var vignette := ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0.008, 0.006, 0.018, 0.34)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(vignette)

	var top_fade := ColorRect.new()
	top_fade.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_fade.offset_bottom = 230
	top_fade.color = Color(0.008, 0.006, 0.012, 0.42)
	top_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_fade)

	var bottom_fade := ColorRect.new()
	bottom_fade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_fade.offset_top = -260
	bottom_fade.color = Color(0.008, 0.006, 0.014, 0.55)
	bottom_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bottom_fade)

	# Az sayıda, ince ve yavaş kayan hız çizgisi.
	var cols := [Color(1.0, 0.16, 0.1, 0.32), Color(0.28, 0.72, 1.0, 0.22), Color(0.8, 0.3, 1.0, 0.18)]
	for i in 9:
		var line := ColorRect.new()
		line.color = cols[i % cols.size()]
		line.size = Vector2(randf_range(100.0, 360.0), 2.0)
		line.position = Vector2(randf_range(-420.0, 1920.0), randf_range(150.0, 900.0))
		line.set_meta("speed", randf_range(180.0, 420.0))
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(line)
		_lines.append(line)

	_logo = TextureRect.new()
	_logo.texture = RoadAssets.texture("res://assets/ui/logo.png") if ResourceLoader.exists("res://assets/ui/logo.png") else RoadAssets.texture("res://assets/fspeed_icon.png")
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.anchor_left = 0.5
	_logo.anchor_right = 0.5
	_logo.anchor_top = 0.08
	_logo.anchor_bottom = 0.08
	_logo.offset_left = -230
	_logo.offset_right = 230
	_logo.offset_top = 0
	_logo.offset_bottom = 130
	_logo.pivot_offset = Vector2(230, 65)
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_logo)

	_title = _make_label("F-SPEED", 112, Color.WHITE)
	_title.anchor_left = 0.0
	_title.anchor_right = 1.0
	_title.anchor_top = 0.37
	_title.anchor_bottom = 0.37
	_title.offset_top = -68
	_title.offset_bottom = 70
	_title.add_theme_constant_override("outline_size", 7)
	_title.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.02, 0.88))
	_root.add_child(_title)

	var subtitle := _make_label("GECE PİST YARIŞI   •   KARİYER   •   DRAFT   •   MANUEL VİTES", 27, Color(0.52, 0.88, 1.0))
	subtitle.anchor_left = 0.0
	subtitle.anchor_right = 1.0
	subtitle.anchor_top = 0.53
	subtitle.anchor_bottom = 0.53
	subtitle.offset_top = -10
	subtitle.offset_bottom = 42
	_root.add_child(subtitle)

	var rule := ColorRect.new()
	rule.anchor_left = 0.5
	rule.anchor_right = 0.5
	rule.anchor_top = 0.68
	rule.anchor_bottom = 0.68
	rule.offset_left = -190
	rule.offset_right = 190
	rule.offset_top = 0
	rule.offset_bottom = 3
	rule.color = Color(1.0, 0.18, 0.12, 0.85)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(rule)

	_press = _make_label("BAŞLAMAK İÇİN DOKUN", 36, Color(1.0, 0.88, 0.55))
	_press.anchor_left = 0.0
	_press.anchor_right = 1.0
	_press.anchor_top = 0.73
	_press.anchor_bottom = 0.73
	_press.offset_top = 0
	_press.offset_bottom = 54
	_root.add_child(_press)

	var version := _make_label("SÜRÜM %s    •    SÜRÜCÜ SEVİYESİ %d    •    ★ %d" % [GameState.VERSION_NAME, GameState.driver_level(), GameState.total_stars()], 20, Color(0.82, 0.83, 0.9))
	version.anchor_left = 0.0
	version.anchor_right = 1.0
	version.anchor_top = 0.91
	version.anchor_bottom = 0.91
	version.offset_top = 0
	version.offset_bottom = 32
	_root.add_child(version)

	_logo.scale = Vector2(0.82, 0.82)
	_logo.modulate.a = 0.0
	_title.scale = Vector2(0.94, 0.94)
	_title.modulate.a = 0.0
	var intro := create_tween().set_parallel(true)
	intro.tween_property(_logo, "modulate:a", 1.0, 0.55)
	intro.tween_property(_logo, "scale", Vector2.ONE, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	intro.tween_property(_title, "modulate:a", 1.0, 0.65).set_delay(0.12)
	intro.tween_property(_title, "scale", Vector2.ONE, 0.7).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _make_label(value: String, px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", GameState.ui_font(900, true))
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _process(delta: float) -> void:
	_time += delta
	for line in _lines:
		line.position.x += float(line.get_meta("speed")) * delta
		if line.position.x > 1960.0:
			line.position.x = -line.size.x - randf_range(30.0, 260.0)
			line.position.y = randf_range(150.0, 900.0)
	_press.modulate.a = 0.62 + 0.38 * absf(sin(_time * 2.2))
	_logo.rotation = sin(_time * 0.7) * 0.012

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
	var fade := create_tween()
	fade.tween_property(_root, "modulate:a", 0.0, 0.32)
	fade.tween_callback(queue_free)
