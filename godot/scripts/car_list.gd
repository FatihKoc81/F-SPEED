class_name CarList
extends Control
## 7.2 (sahip referansı: araç listesi): üstte kategori sekmeleri (TÜMÜ, HYPER, SUPER, GT, LÜKS, SUV, OFF-ROAD), altta renkli
## sınıf etiketli araç kartı ızgarası. Karta basınca garajda o araç seçilir (picked), GERİ / B kapatır (closed).

signal picked(index: int)
signal closed

const ACCENT := Color(1.0, 0.2, 0.14)
const M = preload("res://scripts/main_menu.gd")
var _filter := ""
var _grid: GridContainer
var _tabs: Array = []
var _count: Label
var _back: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.01, 0.008, 0.014, 0.94)
	add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 40
	col.offset_right = -40
	col.offset_top = 112
	col.offset_bottom = -24
	col.add_theme_constant_override("separation", 16)
	add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	col.add_child(head)
	head.add_child(_lbl("ARAÇ LİSTESİ", 50, Color.WHITE))
	_count = _lbl("", 28, Color(0.75, 0.78, 0.86))
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_count)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 12)
	col.add_child(tabs)
	for cat in [""] + CarCatalog.CATEGORIES:
		var b := _btn("TÜMÜ" if cat == "" else cat, 26, Vector2(168, 58), CarCatalog.CATEGORY_COLORS.get(cat, ACCENT))
		b.pressed.connect(func(): _filter = cat; _fill())
		tabs.add_child(b)
		_tabs.append([b, cat])
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 16)
	sc.add_child(_grid)
	_back = _btn("‹  GERİ", 30, Vector2(260, 70), Color(0.75, 0.8, 0.9))
	_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_back.pressed.connect(func(): closed.emit())
	col.add_child(_back)
	_fill()

func open_list() -> void:
	visible = true
	_grid.columns = clampi(int((get_viewport_rect().size.x - 80) / 368.0), 3, 7)
	_fill()

func _fill() -> void:
	for c in _grid.get_children():
		c.queue_free()
	for t in _tabs:
		var on: bool = t[1] == _filter
		t[0].modulate = Color.WHITE if on else Color(0.72, 0.72, 0.76)
	var n := 0
	var first: Button = null
	for i in CarCatalog.CARS.size():
		var car: Dictionary = CarCatalog.CARS[i]
		var cat := CarCatalog.category(car["id"])
		if _filter != "" and cat != _filter:
			continue
		var b := _card(i, car, cat)
		_grid.add_child(b)
		if first == null:
			first = b
		n += 1
	_count.text = "%d araç" % n
	if first and is_inside_tree():
		first.call_deferred("grab_focus")

func _card(i: int, car: Dictionary, cat: String) -> Button:
	var acc: Color = CarCatalog.CATEGORY_COLORS[cat]
	var b := Button.new()
	b.custom_minimum_size = Vector2(352, 252)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("normal", M.neon_box(Color(1, 1, 1, 0.14), 0, Color(0.03, 0.03, 0.045, 0.92), 0.0, 1))
	var f := M.neon_box(acc, 16, Color(acc.r * 0.22, acc.g * 0.16, acc.b * 0.16 + 0.03, 0.96), 0.0, 3)
	b.add_theme_stylebox_override("hover", f)
	b.add_theme_stylebox_override("focus", f)
	b.add_theme_stylebox_override("pressed", f)
	b.pressed.connect(func(): picked.emit(i))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 12
	v.offset_right = -12
	v.offset_top = 10
	v.offset_bottom = -10
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)
	top.add_child(_tag(cat, acc))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(sp)
	top.add_child(_tag("SINIF " + str(car["class"]), Color(0.85, 0.87, 0.92)))
	# 7.7 (sahip 2026-12-17 görseli): her kartta araç ıslak gece sokağında; arkada bulanık şehir ışıkları, altta yansıması
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(320, 140)
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(stage)
	var bg := TextureRect.new()
	bg.texture = _street_tex()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(bg)
	var path := "res://assets/ui/cars/%s.png" % car["id"]
	var car_tex: Texture2D = null if art_tex(str(car["id"])) else RoadAssets.texture(path)
	# 7.8: sahibin görselinden gelen araçlarda kartta o görsel tam olarak görünür
	var art := art_tex(str(car["id"]))
	if art != null:
		bg.texture = art
		car_tex = null
	var rf := TextureRect.new()
	rf.texture = car_tex
	rf.flip_v = true
	rf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rf.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rf.set_anchors_preset(Control.PRESET_FULL_RECT)
	rf.offset_top = 112
	rf.offset_bottom = 96
	rf.offset_left = 6
	rf.offset_right = -6
	rf.modulate = Color(0.6, 0.65, 0.8, 0.22)
	rf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(rf)
	var tr := TextureRect.new()
	tr.texture = car_tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.offset_top = 8
	tr.offset_bottom = -8
	tr.offset_left = 6
	tr.offset_right = -6
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(tr)
	var rank := "%02d   " % int(car["poster"]) if car.has("poster") else ""
	var nm := _lbl(rank + str(car["name"]), 26, Color.WHITE)
	nm.clip_text = true
	v.add_child(nm)
	var owned := GameState.owns(car["id"])
	var pr := "SAHİPSİN" if owned else GameState.format_money(int(car["price"])) + " ₺"
	if car["id"] == GameState.car_id:
		pr = "KULLANILIYOR"
	v.add_child(_lbl(pr, 22, Color(0.45, 1.0, 0.62) if owned else Color(1.0, 0.85, 0.4)))
	return b

## 7.8: sahibin gönderdiği araç görselleri (assets/ui/cars_art/<id>.jpg); yoksa null
static func art_tex(id: String) -> Texture2D:
	if id in ["asteron9r", "goliath", "heritage72", "regents"]:
		return RoadAssets.texture("res://assets/ui/cars_art/%s.webp" % id)
	var p := "res://assets/ui/cars_art/%s.jpg" % id
	return RoadAssets.texture(p)

static var _street: Texture2D
static func _street_tex() -> Texture2D:
	if _street == null:
		_street = RoadAssets.texture("res://assets/ui/card_street.png")
	return _street

func _tag(t: String, c: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(c.r, c.g, c.b, 0.9)
	sb.set_corner_radius_all(4)
	sb.skew = Vector2(-0.15, 0)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_lbl(t, 18, Color(0.04, 0.04, 0.05)))
	return p

func _lbl(t: String, px: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", M.menu_font(900))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _btn(t: String, px: int, sz: Vector2, acc: Color) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = sz
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", M.menu_font(900))
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", M.neon_box(Color(acc.r, acc.g, acc.b, 0.6), 4, Color(0.03, 0.03, 0.045, 0.9), -0.12, 2))
	var f := M.neon_box(acc.lightened(0.3), 16, Color(acc.r * 0.35, acc.g * 0.25, acc.b * 0.22 + 0.03, 0.96), -0.12, 3)
	b.add_theme_stylebox_override("hover", f)
	b.add_theme_stylebox_override("focus", f)
	b.add_theme_stylebox_override("pressed", f)
	return b

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()
