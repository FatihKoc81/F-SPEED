class_name TouchControls
extends Control
## Çoklu dokunuş kontrolleri (yatay ekran): solda ◀ ▶ direksiyon, sağda GAZ, FREN, NİTRO, DRİFT.
## Her parmak kendi düğmesine bağlıdır; parmak kayarsa düğme değişir.

var buttons := {}
var _touch := {} # index -> button id
var steer := 0.0
var throttle := 0.0
var brake := 0.0
var nitro := false
var handbrake := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var w := size.x
	var h := size.y
	var u := h / 1080.0
	var m := 46.0 * u
	var bs := 210.0 * u
	buttons = {
		"left": {"rect": Rect2(m, h - m - bs, bs, bs), "label": "◀", "round": true},
		"right": {"rect": Rect2(m * 1.6 + bs, h - m - bs, bs, bs), "label": "▶", "round": true},
		"gas": {"rect": Rect2(w - m - bs * 0.95, h - m - bs * 1.45, bs * 0.95, bs * 1.45), "label": "GAZ", "round": false},
		"brake": {"rect": Rect2(w - m * 1.5 - bs * 1.8, h - m - bs * 0.95, bs * 0.8, bs * 0.95), "label": "FREN", "round": false},
		"nitro": {"rect": Rect2(w - m - bs * 0.85, h - m * 1.6 - bs * 2.25, bs * 0.85, bs * 0.7), "label": "NİTRO", "round": false},
		"drift": {"rect": Rect2(w - m * 1.5 - bs * 1.75, h - m * 1.6 - bs * 1.65, bs * 0.75, bs * 0.6), "label": "DRİFT", "round": false},
	}
	queue_redraw()

func _hit(pos: Vector2) -> String:
	for id in buttons:
		var r: Rect2 = buttons[id]["rect"]
		if r.grow(18).has_point(pos):
			return id
	return ""

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed:
			var id := _hit(local)
			if id != "":
				_touch[event.index] = id
				get_viewport().set_input_as_handled()
		else:
			_touch.erase(event.index)
		_refresh()
	elif event is InputEventScreenDrag:
		if _touch.has(event.index):
			var local2: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			var id2 := _hit(local2)
			if id2 != "":
				_touch[event.index] = id2
			_refresh()

func release_all() -> void:
	_touch.clear()
	_refresh()

func _refresh() -> void:
	var held := {}
	for k in _touch:
		held[_touch[k]] = true
	steer = (1.0 if held.has("right") else 0.0) - (1.0 if held.has("left") else 0.0)
	throttle = 1.0 if held.has("gas") else 0.0
	brake = 1.0 if held.has("brake") else 0.0
	nitro = held.has("nitro")
	handbrake = held.has("drift")
	queue_redraw()

func _is_held(id: String) -> bool:
	return _touch.values().has(id)

func _draw() -> void:
	if size.y < 50.0:
		return
	var font := GameState.ui_font(900, true)
	var u := size.y / 1080.0
	var accents := {"gas": Color(0.2, 0.95, 0.5), "brake": Color(1.0, 0.25, 0.25), "nitro": Color(0.3, 0.75, 1.0), "drift": Color(1.0, 0.6, 0.15), "left": Color(1, 1, 1), "right": Color(1, 1, 1)}
	for id in buttons:
		var b: Dictionary = buttons[id]
		var r: Rect2 = b["rect"]
		var held := _is_held(id)
		var acc: Color = accents[id]
		var fill := Color(0.03, 0.05, 0.09, 0.42 if not held else 0.7)
		var edge := Color(acc.r, acc.g, acc.b, 0.55 if not held else 1.0)
		if b["round"]:
			var c := r.get_center()
			var rad := r.size.x * 0.5
			draw_circle(c, rad, fill)
			draw_arc(c, rad, 0, TAU, 64, edge, 4.0 * u, true)
			if held:
				draw_arc(c, rad + 7 * u, 0, TAU, 64, Color(acc.r, acc.g, acc.b, 0.35), 8.0 * u, true)
			# Ok üçgeni
			var dir := -1.0 if id == "left" else 1.0
			var s := rad * 0.36
			draw_colored_polygon(PackedVector2Array([c + Vector2(dir * s, 0), c + Vector2(-dir * s * 0.6, -s), c + Vector2(-dir * s * 0.6, s)]), Color(1, 1, 1, 0.85 if held else 0.6))
		else:
			var sb := StyleBoxFlat.new()
			sb.bg_color = fill
			sb.border_color = edge
			sb.set_border_width_all(int(4 * u))
			sb.set_corner_radius_all(int(28 * u))
			if held:
				sb.shadow_color = Color(acc.r, acc.g, acc.b, 0.45)
				sb.shadow_size = int(16 * u)
			draw_style_box(sb, r)
			var label: String = b["label"]
			var fs := int(40 * u) if id != "gas" else int(50 * u)
			var ts := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			draw_string(font, r.get_center() + Vector2(-ts.x * 0.5, fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(acc.r, acc.g, acc.b, 0.95))
