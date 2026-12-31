class_name TouchControls
extends Control
## Çoklu dokunuş kontrolleri (yatay ekran):
## solda sürüklenen direksiyon simidi (analog), sağda GAZ ve FREN pedalları, NİTRO ve DRİFT düğmeleri.
## 8.9: yer ve boylar en çok oynanan yarış oyunlarının düzenine göre: solda büyük direksiyon, sağda gerçek arabadaki sırayla FREN ve GAZ,
## başparmağın yukarı kaydığı yerde NİTRO ve DRİFT. Resimler kendi 3B modelimizden (araclar/arac/kumanda.py).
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
## Formula direksiyonunun ekranı bu aracın gerçek vites, hız ve nitro değerini gösterir
var arac: RaceCar
## Gerçek direksiyon gibi çevirme (sahip 2026-11-29: "az çevirince çok dönüyor"): parmak simidin çevresinde döndükçe
## simit de aynı açıyla döner; tam kilit ±STEER_LOCK. Merkeze dokunulursa yatay sürükleme (geniş aralık).
const STEER_LOCK := deg_to_rad(100.0)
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
	var u := _olcek()
	_wheel_radius = 232.0 * u
	_wheel_center = Vector2(118.0 * u + _wheel_radius, h - 46.0 * u - _wheel_radius)
	# Sağ kenardan içeride (telefon köşe yuvarlaklığı / hareket çubuğu; sahip: "gaz sağa çok yakın"). Başparmak tabanı
	# köşede dururken gaz 13 mm, fren 26 mm uzakta kalır (Honor 400 Pro ölçüsü); alttan yazı payı.
	var sag := w - 138.0 * u
	var alt := h - 66.0 * u
	var gaz := Vector2(192.0, 350.0) * u
	var fren := Vector2(238.0, 256.0) * u
	var ara := 22.0 * u
	var gx := sag - gaz.x * 0.5
	var fx := sag - gaz.x - ara - fren.x * 0.5
	var nd := 172.0 * u
	var dd := 160.0 * u
	_rects = {
		"gas": Rect2(gx - gaz.x * 0.5, alt - gaz.y, gaz.x, gaz.y),
		"brake": Rect2(fx - fren.x * 0.5, alt - fren.y, fren.x, fren.y),
		"nitro": Rect2(gx - nd * 0.5, alt - gaz.y - ara - nd, nd, nd),
		"drift": Rect2(fx - dd * 0.5, alt - fren.y - ara - dd, dd, dd),
	}

## Ekran boyuna göre ölçek; dar ekranlarda (4:3 tablet) direksiyon ve pedallar hız göstergesine girmesin
func _olcek() -> float:
	var s := _area()
	return s.y / 1080.0 * clampf(s.x / s.y / 1.68, 0.7, 1.0)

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
	var rng := STEER_DRAG * _olcek()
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
	# 8.9: tek başparmakla oynanır; DRİFT'e basmak için gazı bırakınca güç kesilmesin (nitro zaten tek başına tam gaz)
	if handbrake and brake < 0.1:
		throttle = 1.0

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
	var u := _olcek()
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
	draw_arc(c, r * 1.05, a0 - PI * 0.62, a0 + PI * 0.62, 72, Color(0, 0, 0, 0.30), 6.0 * u, true)
	if absf(amt) > 0.01:
		draw_arc(c, r * 1.05, minf(a0, a0 + amt * PI * 0.62), maxf(a0, a0 + amt * PI * 0.62), 48, Color(1.0, 0.45, 0.15, 0.95), 5.0 * u, true)
	draw_set_transform(c, _wheel_angle)
	var kare := Rect2(-Vector2.ONE * r, Vector2.ONE * r * 2.0)
	var ad: String = GameState.DIREKSIYONLAR[GameState.direksiyon][1]
	draw_texture_rect(_resim(ad), Rect2(kare.position + Vector2(0, 7.0 * u).rotated(-_wheel_angle), kare.size), false, Color(0, 0, 0, 0.36))
	draw_texture_rect(_resim(ad), kare, false, Color(1.06, 1.06, 1.06, 1.0) if active else Color(1, 1, 1, 0.96))
	if ad.ends_with("formula") and is_instance_valid(arac):
		_draw_ekran(r / 1.02, font)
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

## Formula direksiyonunun ortasındaki ekran: vites, hız, nitro (o: resimdeki 1 birim kaç piksel)
func _draw_ekran(o: float, font: Font) -> void:
	var yaz := func(t: String, x: float, y: float, boy: float, renk: Color) -> void:
		var fs := maxi(6, int(boy * o))
		var g := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(x * o - g * 0.5, -y * o + fs * 0.34), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, renk)
	var mavi := Color(0.47, 0.75, 1.0)
	yaz.call(arac.gear_name(), 0.0, 0.195, 0.21, Color.WHITE)
	yaz.call("HIZ", -0.195, 0.285, 0.055, mavi)
	yaz.call(str(int(round(arac.kmh()))), -0.20, 0.205, 0.092, Color.WHITE)
	yaz.call("NİTRO", 0.195, 0.285, 0.055, mavi)
	yaz.call("%%%d" % int(round(clampf(arac.nitro_tank, 0.0, 1.0) * 100.0)), 0.205, 0.205, 0.070, Color(0.4, 0.95, 0.55))

static var _resimler := {}
## Küçülürken tırtıklanmasın: resim ara boylarıyla (mipmap) bir kez hazırlanır
static func _resim(ad: String) -> Texture2D:
	if not _resimler.has(ad):
		var im: Image = (load("res://assets/ui/kumanda/%s.png" % ad) as Texture2D).get_image()
		if im.is_compressed():
			im.decompress()
		im.generate_mipmaps()
		_resimler[ad] = ImageTexture.create_from_image(im)
	return _resimler[ad]

## Delikli metal pedal: basınca içeri gömülür, çevresi kendi renginde ışır
func _draw_pedal(id: String, label: String, acc: Color, u: float, font: Font) -> void:
	var r: Rect2 = _rects[id]
	var held := _is_held(id)
	if held:
		var isik := StyleBoxFlat.new()
		isik.bg_color = Color(acc.r, acc.g, acc.b, 0.22)
		isik.set_corner_radius_all(int(30 * u))
		isik.shadow_color = Color(acc.r, acc.g, acc.b, 0.42)
		isik.shadow_size = int(26 * u)
		draw_style_box(isik, r.grow(2.0 * u))
	var doku := _resim("gaz" if id == "gas" else "fren")
	var b := r
	if held:
		b = Rect2(r.position + Vector2(r.size.x * 0.03, r.size.y * 0.045), Vector2(r.size.x * 0.94, r.size.y * 0.945))
	draw_texture_rect(doku, Rect2(b.position + Vector2(0, (3.0 if held else 9.0) * u), b.size), false, Color(0, 0, 0, 0.36))
	draw_texture_rect(doku, b, false, Color(0.92, 0.92, 0.92, 1.0).lerp(Color(acc.r, acc.g, acc.b, 1.0), 0.16) if held else Color(1, 1, 1, 0.92))
	_yazi(label, Vector2(r.get_center().x, r.end.y + 34.0 * u), int(27 * u), Color(1, 1, 1, 0.95) if held else Color(1, 1, 1, 0.78), u, font)

## Yuvarlak metal düğme (NİTRO / DRİFT); nitronun çevresinde kalan nitro
var nitro_dolu := 1.0
func _draw_button(id: String, label: String, acc: Color, u: float, font: Font) -> void:
	var r: Rect2 = _rects[id]
	var held := _is_held(id)
	var c := r.get_center()
	var rad := r.size.x * 0.5
	if held:
		for k in 4:
			draw_circle(c, rad * (1.06 + 0.05 * k), Color(acc.r, acc.g, acc.b, 0.13))
	var b := r.grow(-rad * 0.05) if held else r
	var doku := _resim(id)
	var bos := id == "nitro" and nitro_dolu < 0.03
	draw_texture_rect(doku, Rect2(b.position + Vector2(0, (2.0 if held else 6.0) * u), b.size), false, Color(0, 0, 0, 0.36))
	draw_texture_rect(doku, b, false, Color(0.55, 0.55, 0.58, 0.8) if bos else (Color(1.15, 1.15, 1.15, 1.0) if held else Color(1, 1, 1, 0.94)))
	if id == "nitro":
		draw_arc(c, rad * 1.055, -PI * 0.5, PI * 1.5, 72, Color(0, 0, 0, 0.35), 7.0 * u, true)
		if nitro_dolu > 0.01:
			draw_arc(c, rad * 1.055, -PI * 0.5, -PI * 0.5 + TAU * clampf(nitro_dolu, 0.0, 1.0), 72, Color(acc.r, acc.g, acc.b, 0.95), 5.0 * u, true)

func _yazi(t: String, p: Vector2, fs: int, renk: Color, u: float, font: Font) -> void:
	var ts := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string_outline(font, p + Vector2(-ts.x * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(5 * u), Color(0, 0, 0, 0.45))
	draw_string(font, p + Vector2(-ts.x * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, renk)
