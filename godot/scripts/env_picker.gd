class_name EnvPicker
extends Control
## 5.2 (sahip görseli "YARIŞ ORTAMLARI"): yarıştan önce pist, saat ve hava seçimi. Seçimler GameState'e yazılır ve
## kaydedilir (track_id, tod, weather); pist kartlarında gerçek pist çizgisi Track.LAYOUTS'tan çizilir.

signal launch
signal closed

const ACCENT := Color(1.0, 0.2, 0.14)
const TRACK_INFO := {"merkez": "Şehir merkezi · gece ışıkları", "kiyi": "Sahil yolu · köprü ve deniz", "liman": "Konteyner limanı · vinçler",
	"havalimani": "Havalimanı · pist ışıkları", "otoban": "Hız ovali · uzun düzlükler"}
const TODS := [["GECE", "Neon ve sokak lambaları", Color(0.05, 0.08, 0.2)], ["GÜN BATIMI", "Alçak güneş, turuncu ufuk", Color(0.42, 0.16, 0.06)]]
const WEATHERS := [["AÇIK", "Kuru asfalt, tam yol tutuş", Color(0.06, 0.12, 0.2)], ["YAĞMUR", "Islak yol, yansımalar, su sisi", Color(0.08, 0.12, 0.17)],
	["SİS", "Kısa görüş, far hüzmeleri", Color(0.15, 0.16, 0.18)]]

class TrackIcon extends Control:
	var pts: Array = []
	var col := Color.WHITE
	func _draw() -> void:
		if pts.size() < 3:
			return
		var mn: Vector2 = pts[0]
		var mx: Vector2 = pts[0]
		for p in pts:
			mn = mn.min(p)
			mx = mx.max(p)
		var ext := mx - mn
		var s := minf((size.x - 20.0) / maxf(ext.x, 1.0), (size.y - 20.0) / maxf(ext.y, 1.0))
		var off := (size - ext * s) * 0.5
		var line := PackedVector2Array()
		var n := pts.size()
		for i in n * 8 + 1:
			var f := float(i) / 8.0
			var k := int(f) % n
			var t := f - floorf(f)
			var p0: Vector2 = pts[(k - 1 + n) % n]
			var p1: Vector2 = pts[k]
			var p2: Vector2 = pts[(k + 1) % n]
			var p3: Vector2 = pts[(k + 2) % n]
			var q := 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t)
			line.append(off + (q - mn) * s)
		draw_polyline(line, Color(col.r, col.g, col.b, 0.25), 9.0, true)
		draw_polyline(line, col, 3.0, true)
		draw_circle(line[0], 6.0, Color.WHITE)

var menu: Node
var _mode := ""
var _title: Label
var _sum: Label
var _tracks: Array = []
var _tods: Array = []
var _weathers: Array = []
var _go: Button

## 5.7.0 (sahip: "açılışta her şey sola kayık"): 1920 genişliğinde kurulan içerik geniş telefon ekranında ortalanır
var _dx := 0.0
func _center_children() -> void:
	var w := get_viewport_rect().size.x
	var dx := maxf((w - 1920.0) * 0.5, 0.0)
	for c in get_children():
		if c is Control and not c.has_meta("fixed_backdrop"):
			(c as Control).position.x += dx - _dx
	_dx = dx
	queue_redraw()

func setup(m: Node) -> void:
	menu = m
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_center_children.call_deferred()
	var backdrop := TextureRect.new()
	backdrop.texture = load("res://assets/ui/backdrops/race.jpg")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.modulate = Color.WHITE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_meta("fixed_backdrop", true)
	add_child(backdrop)
	move_child(backdrop, 0)
	# Başlık çizgisi: arka plan resmi artık opak, _draw'daki çizgi altında kalıyor
	var rule := ColorRect.new()
	rule.color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.5)
	rule.position = Vector2(60, 140)
	rule.size = Vector2(1800, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rule)
	_title = menu._label("YARIŞ ORTAMI", 52, Color.WHITE, 900, true)
	_title.position = Vector2(400, 40)
	add_child(_title)
	# 7.2: üstte F-SPEED logosu ve başlık simgesi (sahip referansı)
	var lg: TextureRect = menu._icon("logo", 80, 260)
	lg.position = Vector2(40, 26)
	lg.size = Vector2(260, 80)
	add_child(lg)
	var hi: TextureRect = menu._icon("ic_race", 56)
	hi.position = Vector2(326, 44)
	hi.size = Vector2(56, 56)
	add_child(hi)
	menu.screen_chips(self, Vector2(1180, 34))
	_section("PİST", Vector2(60, 150))
	for i in Track.LAYOUTS.size():
		var lay: Dictionary = Track.LAYOUTS[i]
		var b := _tile(Vector2(60 + i * 362, 196), Vector2(340, 300), Color(0.02, 0.03, 0.05))
		var ic := TrackIcon.new()
		ic.pts = lay["points"]
		ic.col = Color(0.35, 0.8, 1.0)
		ic.position = Vector2(20, 16)
		ic.size = Vector2(300, 180)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		_tile_text(b, str(lay["name"]), TRACK_INFO.get(lay["id"], ""), 206)
		var ii := i
		b.pressed.connect(func(): GameState.track_id = ii; _changed())
		_tracks.append(b)
	_section("SAAT", Vector2(60, 530))
	for i in TODS.size():
		var b := _tile(Vector2(60 + i * 362, 576), Vector2(340, 170), TODS[i][2])
		_tile_text(b, TODS[i][0], TODS[i][1], 70)
		var ii := i
		b.pressed.connect(func(): GameState.tod = ii; _changed())
		_tods.append(b)
	_section("HAVA", Vector2(784, 530))
	for i in WEATHERS.size():
		var b := _tile(Vector2(784 + i * 362, 576), Vector2(340, 170), WEATHERS[i][2])
		_tile_text(b, WEATHERS[i][0], WEATHERS[i][1], 70)
		var ii := i
		b.pressed.connect(func(): GameState.weather = ii; _changed())
		_weathers.append(b)
	_sum = menu._label("", 28, Color(0.82, 0.86, 0.94), 800, true)
	_sum.position = Vector2(60, 800)
	_outline(_sum)
	add_child(_sum)
	var back: Button = menu._g_btn("‹  GERİ", 32, Vector2(300, 86), Color(0.8, 0.84, 0.92))
	back.position = Vector2(60, 930)
	back.pressed.connect(func(): closed.emit())
	add_child(back)
	_go = menu._g_btn("▶  YARIŞA BAŞLA", 40, Vector2(520, 96), ACCENT)
	_go.position = Vector2(1340, 922)
	_go.pressed.connect(func(): GameState.save_data(); launch.emit())
	add_child(_go)

func _section(t: String, p: Vector2) -> void:
	var l: Label = menu._label(t, 26, ACCENT, 900, true)
	l.position = p
	_outline(l)
	add_child(l)

## Yazı resmin üstünde dururken okunur kalsın
func _outline(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.02, 0.9))
	l.add_theme_constant_override("outline_size", 10)

func _tile(p: Vector2, sz: Vector2, bg: Color) -> Button:
	var b := Button.new()
	b.position = p
	b.size = sz
	b.custom_minimum_size = sz
	b.focus_mode = Control.FOCUS_ALL
	b.set_meta("bg", bg)
	b.mouse_entered.connect(func(): b.grab_focus())
	add_child(b)
	return b

func _tile_text(b: Button, name: String, info: String, y: float) -> void:
	var n: Label = menu._label(name, 34, Color.WHITE, 900, true)
	n.position = Vector2(22, y)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(n)
	var d: Label = menu._label(info, 19, Color(0.75, 0.8, 0.9), 700, true)
	d.position = Vector2(22, y + 46)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(d)

func open(mode: String, title: String) -> void:
	_mode = mode
	_title.text = "YARIŞ ORTAMI  ·  " + title
	# Zamana karşı ve kovalamaca da her piste açık; seçimler kaydedilir
	_changed()
	_go.grab_focus()

func _changed() -> void:
	_paint(_tracks, GameState.track_id)
	_paint(_tods, GameState.tod)
	_paint(_weathers, GameState.weather)
	_sum.text = "%s  ·  %s  ·  %s" % [GameState.track_name(), TODS[GameState.tod][0], WEATHERS[GameState.weather][0]]

func _paint(arr: Array, sel: int) -> void:
	for i in arr.size():
		var b: Button = arr[i]
		var bg: Color = b.get_meta("bg")
		var on := i == sel
		var nb: StyleBoxFlat = menu.neon_box(ACCENT if on else Color(1, 1, 1, 0.16), 14 if on else 0, Color(bg.r, bg.g, bg.b, 0.94), 0.0, 3 if on else 1)
		var fb: StyleBoxFlat = menu.neon_box(Color.WHITE, 18, Color(bg.r * 1.4 + 0.04, bg.g * 1.4 + 0.04, bg.b * 1.4 + 0.05, 0.96), 0.0, 3)
		b.add_theme_stylebox_override("normal", nb)
		b.add_theme_stylebox_override("hover", fb)
		b.add_theme_stylebox_override("focus", fb)
		b.add_theme_stylebox_override("pressed", fb)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.016, 0.03, 1.0))
