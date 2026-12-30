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
var _last_control := -1
## Jiroskop modunda yarışın hesapladığı direksiyon (simit bunu gösterir, dokunmayla dönmez)
var tilt := 0.0
## Gerçek direksiyon gibi çevirme (sahip 2026-11-29: "az çevirince çok dönüyor"): parmak simidin çevresinde döndükçe
## simit de aynı açıyla döner; tam kilit ±STEER_LOCK. Merkeze dokunulursa yatay sürükleme (geniş aralık).
const STEER_LOCK := deg_to_rad(110.0)
const STEER_DRAG := 150.0
var _wheel_rot := 0.0
var _wheel_rotary := false
var _wheel_last_angle := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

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
	# Sağ kenardan içeride (telefon köşe yuvarlaklığı / hareket çubuğu; sahip: "gaz sağa çok yakın")
	var mr := 150.0 * u
	var pw := 158.0 * u
	var ph := 290.0 * u
	var gap := 34.0 * u
	_rects = {
		"gas": Rect2(w - mr - pw, h - m - ph, pw, ph),
		"brake": Rect2(w - mr - pw * 2.0 - gap, h - m - ph * 0.7, pw, ph * 0.7),
		"nitro": Rect2(w - mr - pw * 0.5 - 68.0 * u, h - m - ph - gap - 136.0 * u, 136.0 * u, 136.0 * u),
		"drift": Rect2(w - mr - pw * 1.5 - gap - 60.0 * u, h - m - ph * 0.7 - gap - 120.0 * u, 120.0 * u, 120.0 * u),
	}

func _hit(pos: Vector2) -> String:
	for id in _rects:
		var r: Rect2 = _rects[id]
		if r.grow(20).has_point(pos):
			return id
	return ""

func _to_local(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release_all()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	_layout()
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var local := _to_local(st.position)
		if st.pressed:
			if GameState.effective_control() == GameState.CONTROL_WHEEL and _wheel_touch < 0 and _hit(local) == "" and _in_steer_zone(local):
				_wheel_touch = st.index
				_wheel_start = local
				# 5.7.0 (sahip: "orta alt kısmından çevirince terse dönüyor"): simidin üstüne dokunulursa gerçek simit gibi
				# parmağın açısıyla döner (alttan sağa itmek = sola); simit dışında/göbekte yatay kaydırma
				var dc := local.distance_to(_wheel_center)
				_wheel_rotary = dc > _wheel_radius * 0.3 and dc < _wheel_radius * 1.5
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

## 5.6.0 (sahip: "direksiyon çok dandik"): ekranın sol yarısında herhangi bir yere dokunup parmağı sağa/sola kaydırmak
## direksiyonu çevirir (dokunulan nokta merkez; STEER_DRAG piksel = tam kilit). Parmak aralığı aşarsa merkez onunla
## kayar, böylece ters yöne çevirmek hemen tepki verir. Simit yalnız gösterge.
func _in_steer_zone(p: Vector2) -> bool:
	var s := _area()
	return p.x < s.x * 0.45 and p.y > s.y * 0.3

func _update_wheel(p: Vector2) -> void:
	if _wheel_rotary:
		var off := p - _wheel_center
		if off.length() > _wheel_radius * 0.2:
			var a := off.angle()
			_wheel_rot = clampf(_wheel_rot + wrapf(a - _wheel_last_angle, -PI, PI), -STEER_LOCK, STEER_LOCK)
			_wheel_last_angle = a
		var r := _wheel_rot / STEER_LOCK
		steer = signf(r) * clampf((absf(r) - 0.03) / 0.97, 0.0, 1.0)
		return
	var rng := STEER_DRAG * (_area().y / 1080.0)
	var dx := p.x - _wheel_start.x
	if dx > rng:
		_wheel_start.x = p.x - rng
	elif dx < -rng:
		_wheel_start.x = p.x + rng
	var v := clampf((p.x - _wheel_start.x) / rng, -1.0, 1.0)
	# küçük ölü bölge, sonra doğrusal (ince düzeltmeler mümkün)
	v = signf(v) * clampf((absf(v) - 0.04) / 0.96, 0.0, 1.0)
	steer = v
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
	var effective: int = GameState.effective_control()
	if _last_control >= 0 and effective != _last_control:
		release_all()
	_last_control = effective
	_layout()
	var hedef := _wheel_rot
	if GameState.effective_control() == GameState.CONTROL_TILT:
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
	if GameState.effective_control() == GameState.CONTROL_TILT:
		# Jiroskop: simit yalnız gösterge (telefonu yatırınca döner)
		var fs0 := int(22 * u)
		var tt := "TELEFONU YATIR"
		var ts0 := font.get_string_size(tt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs0)
		draw_string(font, c + Vector2(-ts0.x * 0.5, -r * 1.18), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs0, Color(1, 1, 1, 0.5))
	# 8.8: gerçek direksiyon resmi (F-SPEED Chroma'dan); dış yayda dönüş miktarı
	var amt := clampf(_wheel_angle / STEER_LOCK, -1.0, 1.0)
	var a0 := -PI * 0.5
	draw_arc(c, r * 1.06, a0 - PI * 0.62, a0 + PI * 0.62, 72, Color(0, 0, 0, 0.32), 6.0 * u, true)
	if absf(amt) > 0.01:
		draw_arc(c, r * 1.06, minf(a0, a0 + amt * PI * 0.62), maxf(a0, a0 + amt * PI * 0.62), 48, Color(1.0, 0.45, 0.15, 0.95), 5.0 * u, true)
	draw_set_transform(c, _wheel_angle)
	var kare := Rect2(-Vector2.ONE * r, Vector2.ONE * r * 2.0)
	draw_texture_rect(_simit(), Rect2(kare.position + Vector2(0, 5.0 * u), kare.size), false, Color(0, 0, 0, 0.34))
	draw_texture_rect(_simit(), kare, false, Color(1, 1, 1, 1.0 if active else 0.92))
	draw_set_transform(Vector2.ZERO)
	if active:
		# Sürükleme kılavuzu: dokunulan merkezden parmağa çubuk
		var y0 := _wheel_start.y
		var rng := STEER_DRAG * u
		if not _wheel_rotary:
			draw_line(Vector2(_wheel_start.x - rng, y0), Vector2(_wheel_start.x + rng, y0), Color(1, 1, 1, 0.22), 5.0 * u, true)
			draw_line(Vector2(_wheel_start.x, y0), Vector2(_wheel_start.x + steer * rng, y0), Color(1.0, 0.45, 0.15, 0.9), 6.0 * u, true)
			draw_circle(Vector2(_wheel_start.x + steer * rng, y0), 13.0 * u, Color(1.0, 0.45, 0.15, 0.9))
	else:
		var fs1 := int(20 * u)
		var hint := "SİMİDİ ÇEVİR  ya da  SOLDA KAYDIR"
		var hs := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs1)
		if GameState.effective_control() == GameState.CONTROL_WHEEL:
			draw_string(font, c + Vector2(-hs.x * 0.5, -r * 1.2), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs1, Color(1, 1, 1, 0.4))

static var _simit_dokusu: ImageTexture
## Küçülürken tırtıklanmasın: resim ara boylarıyla (mipmap) bir kez hazırlanır
static func _simit() -> Texture2D:
	if _simit_dokusu == null:
		var im: Image = (load("res://assets/ui/direksiyon.png") as Texture2D).get_image()
		if im.is_compressed():
			im.decompress()
		im.generate_mipmaps()
		_simit_dokusu = ImageTexture.create_from_image(im)
	return _simit_dokusu

## Modern yarı saydam pedal: cam gövde, basılınca alttan dolan renk, ok simgesi
func _draw_pedal(id: String, label: String, acc: Color, u: float, font: Font) -> void:
	var r: Rect2 = _rects[id]
	var held := _is_held(id)
	var rr := r.grow(-3.0 * u) if held else r
	var rad := int(minf(rr.size.x, 60.0 * u) * 0.5)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 0.26)
	sb.border_color = Color(1, 1, 1, 0.22)
	sb.set_border_width_all(int(2 * u))
	sb.set_corner_radius_all(rad)
	draw_style_box(sb, rr)
	if held:
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(acc.r, acc.g, acc.b, 0.42)
		fill.border_color = Color(acc.r, acc.g, acc.b, 0.95)
		fill.set_border_width_all(int(3 * u))
		fill.set_corner_radius_all(rad)
		fill.shadow_color = Color(acc.r, acc.g, acc.b, 0.35)
		fill.shadow_size = int(16 * u)
		draw_style_box(fill, rr)
	# Ok simgesi (gaz yukarı, fren aşağı)
	var cx := rr.get_center().x
	var up := id == "gas"
	for k in 2:
		var cy := rr.position.y + rr.size.y * (0.3 + 0.14 * k)
		var sz := rr.size.x * 0.2
		var dy := -sz * 0.6 if up else sz * 0.6
		var col := Color(acc.r, acc.g, acc.b, (0.95 if held else 0.75) - 0.3 * k)
		draw_polyline(PackedVector2Array([Vector2(cx - sz, cy - dy * 0.5), Vector2(cx, cy + dy * 0.5), Vector2(cx + sz, cy - dy * 0.5)]), col, 6.0 * u, true)
	var fs := int(26 * u)
	var ts := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font, Vector2(cx - ts.x * 0.5, rr.end.y - 26 * u), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.92 if held else 0.7))

## Yuvarlak cam düğme (NİTRO / DRİFT)
func _draw_button(id: String, label: String, acc: Color, u: float, font: Font) -> void:
	var r: Rect2 = _rects[id]
	var held := _is_held(id)
	var c := r.get_center()
	var rad := r.size.x * 0.5 * (0.95 if held else 1.0)
	draw_circle(c, rad, Color(acc.r * 0.3, acc.g * 0.3, acc.b * 0.3, 0.6) if held else Color(0, 0, 0, 0.26))
	draw_arc(c, rad, 0, TAU, 64, Color(acc.r, acc.g, acc.b, 1.0 if held else 0.7), (4.0 if held else 2.5) * u, true)
	if held:
		draw_arc(c, rad + 6.0 * u, 0, TAU, 64, Color(acc.r, acc.g, acc.b, 0.3), 6.0 * u, true)
	var fs := int(24 * u)
	var ts := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font, c + Vector2(-ts.x * 0.5, fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.95) if held else acc)
