class_name TouchControls
extends Control
## Çoklu dokunuş kontrolleri (yatay ekran):
## solda sürüklenen direksiyon simidi (analog), sağda GAZ ve FREN pedalları, NİTRO ve DRİFT düğmeleri.
## Yerleşim her karede güncel ekran boyutundan hesaplanır (boyut sonradan değişse de doğru kalır).

var _touch := {} # dokunuş index -> düğme id
var _wheel_touch := -1
var _wheel_start := Vector2.ZERO
var steer := 0.0
var throttle := 0.0
var brake := 0.0
var nitro := false
var handbrake := false
var _wheel_angle := 0.0
var _rects := {}
var _wheel_center := Vector2.ZERO
var _wheel_radius := 100.0
var _hidden_for_pad := false
## Jiroskop modunda yarışın hesapladığı direksiyon (simit bunu gösterir, dokunmayla dönmez)
var tilt := 0.0
## Gerçek direksiyon gibi çevirme (sahip 2026-11-29: "az çevirince çok dönüyor"): parmak simidin çevresinde döndükçe
## simit de aynı açıyla döner; tam kilit ±STEER_LOCK. Merkeze dokunulursa yatay sürükleme (geniş aralık).
const STEER_LOCK := deg_to_rad(150.0)
var _wheel_rot := 0.0
var _wheel_last_angle := 0.0
var _wheel_rotary := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

static func should_show() -> bool:
	return OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile") \
		or DisplayServer.is_touchscreen_available() or OS.get_environment("FSPEED_TOUCH") == "1"

func _area() -> Vector2:
	var s := size
	if s.x < 100.0 or s.y < 100.0:
		s = get_viewport_rect().size
	return s

func _layout() -> void:
	var s := _area()
	var w := s.x
	var h := s.y
	var u := h / 1080.0
	var m := 52.0 * u
	_wheel_radius = 175.0 * u
	_wheel_center = Vector2(m + _wheel_radius * 1.3, h - m - _wheel_radius)
	var pw := 170.0 * u
	var ph := 300.0 * u
	_rects = {
		"gas": Rect2(w - m - pw, h - m - ph, pw, ph),
		"brake": Rect2(w - m * 1.6 - pw * 2.0, h - m - ph * 0.72, pw, ph * 0.72),
		"nitro": Rect2(w - m - pw * 0.95, h - m * 1.5 - ph - 150.0 * u, pw * 0.95, 130.0 * u),
		"drift": Rect2(w - m * 1.6 - pw * 2.0, h - m * 1.5 - ph * 0.72 - 130.0 * u, pw, 115.0 * u),
	}

func _hit(pos: Vector2) -> String:
	for id in _rects:
		var r: Rect2 = _rects[id]
		if r.grow(20).has_point(pos):
			return id
	return ""

func _to_local(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p

func _input(event: InputEvent) -> void:
	if not visible:
		return
	_layout()
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var local := _to_local(st.position)
		if st.pressed:
			if GameState.control == GameState.CONTROL_WHEEL and local.distance_to(_wheel_center) < _wheel_radius * 1.35 and _wheel_touch < 0:
				_wheel_touch = st.index
				_wheel_start = local
				_wheel_rotary = local.distance_to(_wheel_center) > _wheel_radius * 0.4
				_wheel_last_angle = (local - _wheel_center).angle()
				_update_wheel(local)
				get_viewport().set_input_as_handled()
			else:
				var id := _hit(local)
				if id != "":
					_touch[st.index] = id
					get_viewport().set_input_as_handled()
		else:
			if st.index == _wheel_touch:
				_wheel_touch = -1
				steer = 0.0
				_wheel_rot = 0.0
			_touch.erase(st.index)
		_refresh()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		var local2 := _to_local(sd.position)
		if sd.index == _wheel_touch:
			_update_wheel(local2)
		elif _touch.has(sd.index):
			var id2 := _hit(local2)
			if id2 != "":
				_touch[sd.index] = id2
			_refresh()

func _update_wheel(p: Vector2) -> void:
	if _wheel_rotary:
		var off := p - _wheel_center
		if off.length() > _wheel_radius * 0.15:
			var a := off.angle()
			_wheel_rot = clampf(_wheel_rot + wrapf(a - _wheel_last_angle, -PI, PI), -STEER_LOCK, STEER_LOCK)
			_wheel_last_angle = a
		var v := _wheel_rot / STEER_LOCK
		steer = 0.0 if absf(v) < 0.03 else v
	else:
		# Merkezden yatay sürükleme: simit yarıçapının 1,1 katı tam dönüş
		var dx := (p.x - _wheel_center.x) / (_wheel_radius * 1.1)
		var v2 := clampf(dx, -1.0, 1.0)
		if absf(v2) < 0.06:
			v2 = 0.0
		steer = v2
		_wheel_rot = steer * STEER_LOCK

func release_all() -> void:
	_touch.clear()
	_wheel_touch = -1
	steer = 0.0
	_wheel_rot = 0.0
	_refresh()

func _refresh() -> void:
	var held := {}
	for k in _touch:
		held[_touch[k]] = true
	throttle = 1.0 if held.has("gas") else 0.0
	brake = 1.0 if held.has("brake") else 0.0
	nitro = held.has("nitro")
	handbrake = held.has("drift")

func _is_held(id: String) -> bool:
	return _touch.values().has(id)

func _process(delta: float) -> void:
	if not visible:
		return
	# Oyun kolu kullanılırken ekran temiz kalsın; ekrana dokununca kontroller geri gelir
	var pad: bool = GameState.touch_hidden()
	if pad != _hidden_for_pad:
		_hidden_for_pad = pad
		if pad:
			release_all()
	_layout()
	var hedef := _wheel_rot
	if GameState.control == GameState.CONTROL_TILT:
		hedef = tilt * STEER_LOCK
	elif _wheel_touch < 0:
		hedef = 0.0
	_wheel_angle = hedef if _wheel_touch >= 0 else lerpf(_wheel_angle, hedef, clampf(delta * 10.0, 0.0, 1.0))
	queue_redraw()

func _draw() -> void:
	if _hidden_for_pad:
		return
	_layout()
	var s := _area()
	var u := s.y / 1080.0
	var font := GameState.ui_font(900, true)
	_draw_wheel(u, font)
	_draw_pedal("gas", "GAZ", Color(0.25, 0.95, 0.5), u, font)
	_draw_pedal("brake", "FREN", Color(1.0, 0.3, 0.28), u, font)
	_draw_button("nitro", "NİTRO", Color(0.3, 0.75, 1.0), u, font)
	_draw_button("drift", "DRİFT", Color(1.0, 0.62, 0.15), u, font)

func _draw_wheel(u: float, font: Font) -> void:
	var c := _wheel_center
	var r := _wheel_radius
	var active := _wheel_touch >= 0
	if GameState.control == GameState.CONTROL_TILT:
		# Jiroskop: simit yalnız gösterge (telefonu yatırınca döner)
		var fs0 := int(26 * u)
		var tt := "TELEFONU YATIR"
		var ts0 := font.get_string_size(tt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs0)
		draw_string(font, c + Vector2(-ts0.x * 0.5, -r * 1.22), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs0, Color(1, 1, 1, 0.55))
	draw_circle(c, r * 1.12, Color(0.02, 0.03, 0.06, 0.35))
	var rot := _wheel_angle
	var ring_col := Color(0.82, 0.86, 0.92, 0.92 if active else 0.75)
	# Simit (kalın halka + iç gölge)
	draw_arc(c, r * 0.86, 0, TAU, 72, Color(0.05, 0.06, 0.08, 0.9), r * 0.24, true)
	draw_arc(c, r * 0.86, 0, TAU, 72, ring_col, r * 0.15, true)
	draw_arc(c, r * 0.93, 0, TAU, 72, Color(1, 1, 1, 0.35), 2.0 * u, true)
	# Tutma yerleri (deri dokusu hissi)
	for k in 2:
		var a0 := rot + PI + (0.0 if k == 0 else PI) - 0.55
		draw_arc(c, r * 0.86, a0, a0 + 1.1, 24, Color(0.12, 0.13, 0.16, 0.95), r * 0.17, true)
	# Üst merkez işareti
	var top := rot - PI * 0.5
	draw_arc(c, r * 0.86, top - 0.09, top + 0.09, 8, Color(1.0, 0.38, 0.14), r * 0.17, true)
	# Kollar
	for a: float in [rot, rot + PI, rot + PI * 0.5]:
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * r * 0.2, c + d * r * 0.78, Color(0.6, 0.65, 0.72, 0.9), r * 0.13, true)
	draw_circle(c, r * 0.27, Color(0.08, 0.09, 0.12, 0.95))
	draw_arc(c, r * 0.27, 0, TAU, 48, Color(0.75, 0.8, 0.88, 0.9), 3.0 * u, true)
	var t := "F"
	var fs := int(r * 0.32)
	var ts := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font, c + Vector2(-ts.x * 0.5, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.38, 0.14))
	# Yön ipucu okları
	for dir: float in [-1.0, 1.0]:
		var p := c + Vector2(dir * r * 1.22, 0)
		var sz := r * 0.11
		var lit: bool = ((tilt if GameState.control == GameState.CONTROL_TILT else steer) * dir) > 0.2
		draw_colored_polygon(PackedVector2Array([p + Vector2(dir * sz, 0), p + Vector2(-dir * sz * 0.6, -sz), p + Vector2(-dir * sz * 0.6, sz)]), Color(1, 0.45, 0.2, 0.95) if lit else Color(1, 1, 1, 0.4))

func _draw_pedal(id: String, label: String, acc: Color, u: float, font: Font) -> void:
	var r: Rect2 = _rects[id]
	var held := _is_held(id)
	var press := 6.0 * u if held else 0.0
	var rr := Rect2(r.position + Vector2(0, press), r.size - Vector2(0, press))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.14, 0.17, 0.9) if not held else Color(acc.r * 0.35, acc.g * 0.35, acc.b * 0.35, 0.95)
	sb.border_color = Color(acc.r, acc.g, acc.b, 0.7 if not held else 1.0)
	sb.set_border_width_all(int(4 * u))
	sb.set_corner_radius_all(int(26 * u))
	sb.corner_radius_bottom_left = int(14 * u)
	sb.corner_radius_bottom_right = int(14 * u)
	sb.shadow_color = Color(0, 0, 0, 0.5) if not held else Color(acc.r, acc.g, acc.b, 0.45)
	sb.shadow_size = int(12 * u)
	sb.shadow_offset = Vector2(0, 8 * u) if not held else Vector2.ZERO
	draw_style_box(sb, rr)
	# Kaymaz pedal yüzeyi çizgileri
	var lines := 6 if id == "gas" else 4
	for k in lines:
		var y := rr.position.y + rr.size.y * (0.16 + 0.11 * k)
		draw_line(Vector2(rr.position.x + rr.size.x * 0.18, y), Vector2(rr.end.x - rr.size.x * 0.18, y), Color(0.02, 0.02, 0.03, 0.85), 7.0 * u, true)
		draw_line(Vector2(rr.position.x + rr.size.x * 0.18, y - 3 * u), Vector2(rr.end.x - rr.size.x * 0.18, y - 3 * u), Color(1, 1, 1, 0.12), 2.0 * u, true)
	var fs := int(38 * u)
	var ts := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font, Vector2(rr.get_center().x - ts.x * 0.5, rr.end.y - 22 * u), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(acc.r, acc.g, acc.b, 1.0))

func _draw_button(id: String, label: String, acc: Color, u: float, font: Font) -> void:
	var r: Rect2 = _rects[id]
	var held := _is_held(id)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.09, 0.55 if not held else 0.85)
	sb.border_color = Color(acc.r, acc.g, acc.b, 0.65 if not held else 1.0)
	sb.set_border_width_all(int(4 * u))
	sb.set_corner_radius_all(int(r.size.y * 0.5))
	if held:
		sb.shadow_color = Color(acc.r, acc.g, acc.b, 0.5)
		sb.shadow_size = int(18 * u)
	draw_style_box(sb, r)
	var fs := int(34 * u)
	var ts := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font, r.get_center() + Vector2(-ts.x * 0.5, fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, acc)
