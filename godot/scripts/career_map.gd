class_name CareerMap
extends Control
## 5.2 (sahip görseli "KARİYER HARİTASI"): 20 etkinlik kıvrımlı bir yol üzerinde düğümler; kademeler satır satır,
## kazanılan yıldızlar düğümde, kilitli kademeler sönük. Sağda seçili etkinliğin kartı ve BAŞLA. Kol: yön tuşları,
## A başlat, B geri (ana menü yakalar).

signal start_event(idx: int)
signal closed

const TIER_COL := [Color(0.3, 0.75, 1.0), Color(0.45, 1.0, 0.6), Color(1.0, 0.75, 0.25), Color(1.0, 0.4, 0.3), Color(0.85, 0.45, 1.0)]
const TYPES := {"race": "YARIŞ", "duel": "DÜELLO", "time": "ZAMANA KARŞI", "drift": "DRİFT", "elim": "ELEME"}

var menu: Node
var _pts: Array[Vector2] = []
var _nodes: Array = []
var _names: Array = []
var _sel := 0
var _head: Label
var _i_tier: Label
var _i_name: Label
var _i_stars: Label
var _i_body: Label
var _go: Button
var _back: Button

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
	backdrop.texture = RoadAssets.texture("res://assets/ui/backdrops/career.svg")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.modulate = Color(0.55, 0.68, 0.88, 0.34)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_meta("fixed_backdrop", true)
	add_child(backdrop)
	move_child(backdrop, 0)
	var n := GameState.CAREER.size()
	for i in n:
		var ev: Dictionary = GameState.CAREER[i]
		var t := int(ev["tier"])
		var k := 0
		for j in i:
			if int(GameState.CAREER[j]["tier"]) == t:
				k += 1
		var row_dir := 1 if t % 2 == 0 else -1
		var x := 300.0 + (k if row_dir > 0 else 3 - k) * 290.0
		var y := 250.0 + t * 158.0 + sin(float(i) * 1.7) * 22.0
		_pts.append(Vector2(x, y))
	_head = menu._label("KARİYER HARİTASI", 52, Color.WHITE, 900, true)
	_head.position = Vector2(400, 40)
	add_child(_head)
	# 7.2: üstte F-SPEED logosu ve başlık simgesi (sahip referansı)
	var lg: TextureRect = menu._icon("logo", 80, 260)
	lg.position = Vector2(40, 26)
	lg.size = Vector2(260, 80)
	add_child(lg)
	var hi: TextureRect = menu._icon("ic_career", 56)
	hi.position = Vector2(326, 44)
	hi.size = Vector2(56, 56)
	add_child(hi)
	menu.screen_chips(self, Vector2(1180, 34))
	for t in GameState.TIERS.size():
		var tl: Label = menu._label(str(GameState.TIERS[t]["name"]).replace("KADEME ", "K").replace(" · ", "\n"), 20, TIER_COL[t], 900, true)
		tl.position = Vector2(56, 214 + t * 158)
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tl)
	for i in n:
		var b := Button.new()
		b.custom_minimum_size = Vector2(84, 84)
		b.size = Vector2(84, 84)
		b.position = _pts[i] - Vector2(42, 42)
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_override("font", CareerMap._font())
		b.add_theme_font_size_override("font_size", 26)
		var ii := i
		b.pressed.connect(func(): _press(ii))
		b.focus_entered.connect(func(): _select(ii))
		b.mouse_entered.connect(func(): b.grab_focus())
		add_child(b)
		_nodes.append(b)
		var nl: Label = menu._label(str(GameState.CAREER[i]["name"]), 17, Color(0.85, 0.88, 0.95), 800, true)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.position = _pts[i] + Vector2(-120, 44)
		nl.size = Vector2(240, 24)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(nl)
		_names.append(nl)
	for i in n:
		var b: Button = _nodes[i]
		b.focus_neighbor_right = _nodes[mini(i + 1, n - 1)].get_path()
		b.focus_neighbor_left = _nodes[maxi(i - 1, 0)].get_path()
		b.focus_neighbor_bottom = _nodes[mini(i + 4, n - 1)].get_path()
		b.focus_neighbor_top = _nodes[maxi(i - 4, 0)].get_path()
	# Sağ kart
	var card := PanelContainer.new()
	var sb: StyleBoxFlat = menu.neon_box(Color(1, 1, 1, 0.18), 0, Color(0.012, 0.014, 0.024, 0.9), 0.0, 1)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", sb)
	card.position = Vector2(1380, 150)
	card.custom_minimum_size = Vector2(500, 760)
	card.size = Vector2(500, 760)
	add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	_i_tier = menu._label("", 24, Color.WHITE, 900, true)
	v.add_child(_i_tier)
	_i_name = menu._label("", 46, Color.WHITE, 900, true)
	_i_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_i_name)
	_i_stars = menu._label("", 40, Color(1.0, 0.8, 0.25), 900, false)
	v.add_child(_i_stars)
	_i_body = menu._label("", 25, Color(0.82, 0.86, 0.94), 700, true)
	_i_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_i_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_i_body)
	_go = menu._g_btn("▶  BAŞLA", 38, Vector2(440, 90), Color(1.0, 0.2, 0.14))
	_go.pressed.connect(func(): _press(_sel))
	v.add_child(_go)
	_back = menu._g_btn("‹  GERİ", 30, Vector2(440, 70), Color(0.8, 0.84, 0.92))
	_back.pressed.connect(func(): closed.emit())
	v.add_child(_back)

static func _font() -> Font:
	var f: Font = RoadAssets.font("res://assets/fonts/BarlowCondensed-ExtraBoldItalic.ttf")
	return f if f != null else GameState.ui_font(900, true)

func open() -> void:
	var first := 0
	for i in GameState.CAREER.size():
		var ev: Dictionary = GameState.CAREER[i]
		if GameState.tier_unlocked(int(ev["tier"])):
			first = i
			if int(GameState.career_stars.get(ev["id"], 0)) == 0:
				break
	refresh()
	_nodes[first].grab_focus()
	_select(first)

func refresh() -> void:
	_head.text = "KARİYER HARİTASI"
	for i in _nodes.size():
		var ev: Dictionary = GameState.CAREER[i]
		var t := int(ev["tier"])
		var open := GameState.tier_unlocked(t)
		var st := int(GameState.career_stars.get(ev["id"], 0))
		var b: Button = _nodes[i]
		var c: Color = TIER_COL[t]
		b.text = ("%d★" % st if st > 0 else str(i + 1)) if open else "✕"
		var bg := Color(c.r * 0.35, c.g * 0.35, c.b * 0.35, 0.95) if st > 0 else Color(0.02, 0.025, 0.04, 0.95)
		var nb := _circle(c if open else Color(0.4, 0.4, 0.45, 0.6), bg, 3, 8 if open else 0)
		var fb := _circle(Color.WHITE, Color(c.r * 0.6, c.g * 0.6, c.b * 0.6, 1.0), 5, 26)
		b.add_theme_stylebox_override("normal", nb)
		b.add_theme_stylebox_override("hover", fb)
		b.add_theme_stylebox_override("focus", fb)
		b.add_theme_stylebox_override("pressed", fb)
		b.add_theme_color_override("font_color", Color.WHITE if open else Color(0.6, 0.6, 0.65))
		(_names[i] as Label).modulate = Color(1, 1, 1, 1.0 if open else 0.45)
	queue_redraw()

func _circle(border: Color, bg: Color, w: int, glow: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(42)
	sb.shadow_color = Color(border.r, border.g, border.b, 0.55)
	sb.shadow_size = glow
	sb.anti_aliasing = true
	return sb

func _select(i: int) -> void:
	_sel = i
	var ev: Dictionary = GameState.CAREER[i]
	var t := int(ev["tier"])
	var open := GameState.tier_unlocked(t)
	var st := int(GameState.career_stars.get(ev["id"], 0))
	_i_tier.text = str(GameState.TIERS[t]["name"])
	_i_tier.add_theme_color_override("font_color", TIER_COL[t])
	_i_name.text = str(ev["name"])
	_i_stars.text = "★".repeat(st) + "☆".repeat(3 - st)
	var goal := ""
	match ev["type"]:
		"time": goal = "Altın: %s" % GameState.format_time(ev["times"][2])
		"drift": goal = "Altın: %s puan" % GameState.format_money(int(ev["scores"][2]))
		"elim": goal = "%d rakip · son kalan ol" % int(ev["rivals"])
		_: goal = "%d rakip · birinci ol" % int(ev["rivals"])
	var lines := [
		"Tür:  " + TYPES[ev["type"]],
		"Pist:  " + (GameState.track_name(0) if ev["type"] == "time" else GameState.track_name(int(ev.get("track", 0)))),
		"Uzunluk:  " + ("her 25 sn bir araç elenir" if ev["type"] == "elim" else "%d tur" % int(ev["laps"])),
		"Hava:  " + GameState.WEATHER_NAMES[int(ev["weather"])] + ("  ·  Gün batımı" if int(ev.get("tod", 0)) == GameState.TOD_DUSK else "  ·  Gece"),
		"Hedef:  " + goal,
		"Ödül:  %s ₺" % GameState.format_money(int(ev["reward"])),
	]
	if not open:
		lines.append("\nKİLİTLİ: %d ★ gerekli" % int(GameState.TIERS[t]["need"]))
	_i_body.text = "\n".join(lines)
	_go.disabled = not open
	queue_redraw()

func _press(i: int) -> void:
	if i != _sel:
		_nodes[i].grab_focus()
		return
	if GameState.tier_unlocked(int(GameState.CAREER[i]["tier"])):
		start_event.emit(i)

func _draw() -> void:
	# Koyu harita zemini: ince ızgara + kademe bantları
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.016, 0.03, 0.99))
	draw_set_transform(Vector2(_dx, 0.0), 0.0, Vector2.ONE)
	for gx in range(0, 1360, 60):
		draw_line(Vector2(gx, 140), Vector2(gx, 1000), Color(0.3, 0.5, 0.8, 0.05), 1.0)
	for gy in range(140, 1000, 60):
		draw_line(Vector2(0, gy), Vector2(1340, gy), Color(0.3, 0.5, 0.8, 0.05), 1.0)
	for t in GameState.TIERS.size():
		var c: Color = TIER_COL[t]
		draw_rect(Rect2(40, 182 + t * 158, 1300, 136), Color(c.r, c.g, c.b, 0.035))
	# Yol: tamamlananlar parlak, kilitliler sönük
	for i in range(_pts.size() - 1):
		var a := _pts[i]
		var b := _pts[i + 1]
		var t := int(GameState.CAREER[i + 1]["tier"])
		var open := GameState.tier_unlocked(t)
		var c: Color = TIER_COL[t]
		var col := Color(c.r, c.g, c.b, 0.85) if open else Color(0.4, 0.42, 0.5, 0.3)
		var mid := (a + b) * 0.5
		var ctrl := mid + Vector2(0, -40) if absf(a.y - b.y) < 60.0 else Vector2(a.x + (80.0 if a.x > 900 else -80.0), mid.y)
		var pts := PackedVector2Array()
		for s in 17:
			var u := float(s) / 16.0
			pts.append(a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u))
		draw_polyline(pts, Color(col.r, col.g, col.b, col.a * 0.25), 14.0, true)
		draw_polyline(pts, col, 4.0, true)
	if _sel < _pts.size():
		draw_arc(_pts[_sel], 58.0, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
