extends CanvasLayer

const BLUE := Color("64d9ff")
const RED := Color("ff3b48")
const MUTE := Color("a5b8d2")
var ui
var form := Control.new()
var stage := Control.new()
var card := Control.new()
var hint: Label
var entry: LineEdit
var members := []
var join_btn: Button
var create_btn: Button
var race_btn: Button
var code_btn: Button
var close_btn: Button
var circuit: Button
var laps: Button
var stamp := 0
var leaving := false

func _box(parent, pos: Vector2, sz: Vector2, fill: Color, edge: Color, r := 14) -> Panel:
	var b := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(r)
	b.add_theme_stylebox_override("panel", style)
	b.position = pos
	b.size = sz
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(b)
	return b

func _txt(parent, s: String, at: Vector2, px: int, c := Color.WHITE) -> Label:
	var l: Label = ui._label(s, px, c, 800)
	l.position = at
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _btn(parent, title: String, left: int, top: int, w: int, h: int, c: Color, fn: Callable, px := 32) -> Button:
	var b: Button = ui._g_btn(title, px, Vector2(w, h), c)
	b.position = Vector2(left, top)
	b.size = Vector2(w, h)
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func _ready() -> void:
	layer = 12
	var bg := ColorRect.new()
	bg.color = Color("070b14")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var backdrop := TextureRect.new()
	backdrop.texture = RoadAssets.texture("res://assets/ui/backdrops/environment.svg")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.modulate = Color(0.6, 0.72, 1, 0.37)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(backdrop)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.position = Vector2(-878, -465)
	card.size = Vector2(1756, 930)
	bg.add_child(card)
	_txt(card, "F-SPEED", Vector2(10, 4), 59, RED)
	_txt(card, "/   ÇEVRİM İÇİ YARIŞ", Vector2(250, 10), 48)
	_txt(card, "2–4 SÜRÜCÜ    /    BETA", Vector2(10, 94), 25, BLUE)
	close_btn = _btn(card, "‹   GERİ", 1500, 18, 245, 75, MUTE, _cancel)
	_box(card, Vector2(0, 174), Vector2(758, 573), Color("0c1628ee"), Color("35485e"))
	_txt(card, "SEÇİLİ ARAÇ", Vector2(38, 201), 25, MUTE)
	var model: Dictionary = GameState.car()
	var badge := _txt(card, model.name, Vector2(38, 240), 47)
	badge.clip_text = true
	badge.size.x = 680
	var img := TextureRect.new()
	img.texture = RoadAssets.texture("res://assets/ui/cars/%s.png" % model.id)
	img.position = Vector2(35, 319)
	img.size = Vector2(684, 302)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(img)
	_txt(card, "%s SINIFI    /    %d KM/SA    /    %d kW" % [model["class"], roundi(model.stats.top * 3.6), int(model.stats.kw)], Vector2(38, 650), 30, BLUE)
	form.position = Vector2(804, 174)
	form.size = Vector2(950, 573)
	card.add_child(form)
	_box(form, Vector2.ZERO, form.size, Color("101829ec"), Color("34455b"))
	_txt(form, "ARKADAŞLARINLA YARIŞ", Vector2(45, 32), 40)
	create_btn = _btn(form, "ODA KUR", 45, 124, 417, 107, RED, _create, 38)
	_btn(form, "Wi-Fi ODASI KUR", 482, 124, 417, 107, BLUE, _wifi, 30)
	_txt(form, "MEVCUT ODAYA KATIL", Vector2(45, 301), 26, MUTE)
	entry = LineEdit.new()
	entry.position = Vector2(45, 366)
	entry.size = Vector2(496, 99)
	entry.max_length = 15
	entry.placeholder_text = "ODA KODU"
	entry.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	entry.add_theme_font_size_override("font_size", 36)
	entry.add_theme_font_override("font", ui.menu_font(800))
	entry.text_submitted.connect(func(_s): _join())
	form.add_child(entry)
	join_btn = _btn(form, "KATIL", 566, 366, 333, 99, BLUE, _join, 36)
	_txt(form, "İnternet için 8, aynı Wi-Fi ağı için 13 karakter gir.", Vector2(46, 482), 24, MUTE)
	stage.position = form.position
	stage.size = form.size
	card.add_child(stage)
	_box(stage, Vector2.ZERO, stage.size, Color("101829ec"), Color("34455b"))
	code_btn = _btn(stage, "KOD", 35, 29, 424, 85, BLUE, _copy, 30)
	circuit = _btn(stage, "PİST", 478, 29, 276, 85, MUTE, _change_track, 25)
	laps = _btn(stage, "1 TUR", 772, 29, 148, 85, MUTE, _change_laps, 25)
	for i in 4:
		var y := 134 + i * 77
		_box(stage, Vector2(35, y), Vector2(885, 67), Color("1a263c"), Color("263651"), 8)
		members.append(_txt(stage, "", Vector2(52, y + 10), 29))
	race_btn = _btn(stage, "SÜRÜCÜ BEKLENİYOR", 35, 464, 885, 84, RED, RaceNet.begin, 32)
	hint = _txt(card, "", Vector2(5, 780), 30, BLUE)
	_txt(card, "Sıralamasız yarış • Temassız geçiş • Standart motorlar", Vector2(5, 851), 24, MUTE)
	_txt(card, "İnternet odaları genel test ağını kullanır. Wi-Fi odası yerel ağda kalır.", Vector2(5, 895), 21, MUTE)
	RaceNet.launch.connect(_launch)
	_sync()
	create_btn.grab_focus()

func _cancel() -> void:
	if RaceNet.phase != "off":
		RaceNet.close_room()
		_sync()
		create_btn.grab_focus()
		return
	RaceNet.status = ""
	ui._go_home()
	queue_free()

func _create() -> void:
	RaceNet.open_room(true)
	_sync()
	close_btn.grab_focus()

func _wifi() -> void:
	RaceNet.open_room(true, "", true)
	_sync()
	close_btn.grab_focus()

func _join() -> void:
	entry.release_focus()
	RaceNet.open_room(false, entry.text)
	_sync()
	close_btn.grab_focus()

func _copy() -> void:
	DisplayServer.clipboard_set(RaceNet.code)
	RaceNet.status = "Kod kopyalandı."

func _change_track() -> void:
	if RaceNet.is_host:
		RaceNet.settings[0] = (int(RaceNet.settings[0]) + 1) % Track.LAYOUTS.size()
		_sync()

func _change_laps() -> void:
	if RaceNet.is_host:
		RaceNet.settings[1] = int(RaceNet.settings[1]) % 3 + 1
		_sync()

func _sync() -> void:
	form.visible = RaceNet.phase == "off"
	stage.visible = not form.visible
	hint.text = RaceNet.status
	if form.visible:
		if hint.text.is_empty():
			hint.text = "Araç değiştirmek için garaja dön."
		close_btn.text = "‹   GERİ"
		return
	close_btn.text = "ODADAN ÇIK"
	code_btn.text = RaceNet.code + "  /  KOPYALA"
	code_btn.add_theme_font_size_override("font_size", 26 if RaceNet.code.length() == 13 else 32)
	circuit.text = GameState.track_name(int(RaceNet.settings[0]))
	laps.text = "%d TUR" % int(RaceNet.settings[1])
	laps.disabled = not RaceNet.is_host
	circuit.disabled = not RaceNet.is_host
	race_btn.disabled = not RaceNet.can_start()
	race_btn.text = ("YARIŞI BAŞLAT" if RaceNet.can_start() else "SÜRÜCÜ BEKLENİYOR") if RaceNet.is_host else "KURUCU BEKLENİYOR"
	for i in 4:
		var l: Label = members[i]
		if i >= RaceNet.drivers.size():
			l.text = "%02d     BOŞ" % (i + 1)
			l.modulate = MUTE
		else:
			var d: Array = RaceNet.drivers[i]
			l.text = "%02d     %s     /     %s" % [i + 1, "SEN" if d[0] == RaceNet.uid else ("KURUCU" if i == 0 else "SÜRÜCÜ"), CarCatalog.CARS[int(d[1])].name]
			l.modulate = BLUE if d[0] == RaceNet.uid else Color.WHITE
	if RaceNet.ping >= 0:
		hint.text += "     •     %d ms" % RaceNet.ping

func _process(_delta: float) -> void:
	if not leaving and Time.get_ticks_msec() > stamp:
		stamp = Time.get_ticks_msec() + 180
		_sync()

func _input(event: InputEvent) -> void:
	if not leaving and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()

func _launch() -> void:
	leaving = true
	hint.text = "Pist hazırlanıyor…"
	get_tree().call_deferred("change_scene_to_file", "res://scenes/Race.tscn")
