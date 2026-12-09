class_name PhotoMode
extends CanvasLayer
## Fotoğraf modu: oyun duraklatılmışken arabanın çevresinde serbest kamera, filtreler, PNG kaydı.
## Dokunma: sürükle = döndür, iki parmak / tekerlek = yakınlaş. Kol: sol çubuk döndür, sağ çubuk
## yakınlık/yükseklik, A çek, Y filtre, B çık.

signal closed

const FILTERS := ["NORMAL", "SİNEMA", "SİYAH-BEYAZ", "SICAK", "SOĞUK NEON"]

var active := false
var cam: Camera3D
var target: Node3D
var env: Environment
var yaw := 0.6
var pitch := 0.18
var dist := 6.5
var fov := 55.0
var filter := 0
var last_path := ""
var _saved := {}
var _ui: Control
var _filter_btn: Button
var _info: Label
var _touches := {}
var _pinch := 0.0

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	var title := _lbl("FOTOĞRAF MODU", 40, Color(1.0, 0.55, 0.15))
	title.position = Vector2(48, 34)
	_ui.add_child(title)
	_info = _lbl("Sürükle: döndür  ·  İki parmak: yakınlaş", 24, Color(0.85, 0.9, 1.0))
	_info.position = Vector2(48, 92)
	_ui.add_child(_info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.position = Vector2(48, 950)
	_ui.add_child(row)
	var shoot := _btn("ÇEK", Vector2(220, 92))
	shoot.pressed.connect(capture)
	row.add_child(shoot)
	_filter_btn = _btn("FİLTRE: NORMAL", Vector2(380, 92))
	_filter_btn.pressed.connect(next_filter)
	row.add_child(_filter_btn)
	var zin := _btn("YAKIN", Vector2(170, 92))
	zin.pressed.connect(func(): zoom(-1.2))
	row.add_child(zin)
	var zout := _btn("UZAK", Vector2(170, 92))
	zout.pressed.connect(func(): zoom(1.2))
	row.add_child(zout)
	var lens := _btn("LENS", Vector2(170, 92))
	lens.pressed.connect(func(): fov = 30.0 if fov > 60.0 else fov + 15.0; _apply())
	row.add_child(lens)
	var back := _btn("ÇIK", Vector2(170, 92))
	back.pressed.connect(close)
	row.add_child(back)
	shoot.focus_neighbor_left = back.get_path()
	back.focus_neighbor_right = shoot.get_path()
	_ui.set_meta("first", shoot)

func _lbl(t: String, s: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", GameState.ui_font(900, true))
	l.add_theme_font_size_override("font_size", s)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_outline_size", 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _btn(t: String, sz: Vector2) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = sz
	b.focus_mode = Control.FOCUS_ALL
	RaceHUD.style_button(b, 28)
	return b

func open(car: Node3D, environment: Environment) -> void:
	target = car
	env = environment
	if cam == null:
		cam = Camera3D.new()
		cam.far = 3000.0
		get_parent().add_child(cam)
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	var prev := get_viewport().get_camera_3d()
	if prev:
		var rel: Vector3 = prev.global_position - car.global_position
		yaw = atan2(rel.x, rel.z)
		dist = clampf(rel.length(), 3.0, 14.0)
		pitch = clampf(asin(clampf(rel.y / maxf(rel.length(), 0.01), -1.0, 1.0)), 0.02, 1.2)
	if env:
		for k in ["adjustment_enabled", "adjustment_contrast", "adjustment_saturation", "adjustment_brightness", "tonemap_exposure"]:
			_saved[k] = env.get(k)
	active = true
	visible = true
	cam.make_current()
	_apply()
	(_ui.get_meta("first") as Button).grab_focus()

func close() -> void:
	if not active:
		return
	_set_filter(0)
	active = false
	visible = false
	var f := get_viewport().gui_get_focus_owner()
	if f:
		f.release_focus()
	closed.emit()

func zoom(d: float) -> void:
	dist = clampf(dist + d, 2.5, 18.0)
	_apply()

func next_filter() -> void:
	_set_filter((filter + 1) % FILTERS.size())

func _set_filter(i: int) -> void:
	filter = i
	if _filter_btn:
		_filter_btn.text = "FİLTRE: " + FILTERS[i]
	if env == null or _saved.is_empty():
		return
	for k in _saved:
		env.set(k, _saved[k])
	env.adjustment_enabled = true
	match i:
		1:
			env.adjustment_contrast = float(_saved["adjustment_contrast"]) * 1.25
			env.adjustment_saturation = float(_saved["adjustment_saturation"]) * 0.75
		2:
			env.adjustment_saturation = 0.0
			env.adjustment_contrast = float(_saved["adjustment_contrast"]) * 1.2
		3:
			env.adjustment_brightness = 1.06
			env.adjustment_saturation = float(_saved["adjustment_saturation"]) * 1.1
			env.tonemap_exposure = float(_saved["tonemap_exposure"]) * 1.12
		4:
			env.adjustment_saturation = float(_saved["adjustment_saturation"]) * 1.45
			env.adjustment_contrast = float(_saved["adjustment_contrast"]) * 1.1

func _apply() -> void:
	if cam == null or target == null:
		return
	var c: Vector3 = target.global_position + Vector3(0, 0.6, 0)
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	var p := c + off
	p.y = maxf(p.y, target.global_position.y + 0.25)
	cam.global_position = p
	cam.fov = fov
	cam.look_at(c, Vector3.UP)

func _process(delta: float) -> void:
	if not active:
		return
	var lx := 0.0
	for id in Input.get_connected_joypads():
		var ax := Input.get_joy_axis(id, JOY_AXIS_LEFT_X)
		var ay := Input.get_joy_axis(id, JOY_AXIS_LEFT_Y)
		var ry := Input.get_joy_axis(id, JOY_AXIS_RIGHT_Y)
		var rx := Input.get_joy_axis(id, JOY_AXIS_RIGHT_X)
		if absf(ax) > 0.15:
			lx += ax
		if absf(ay) > 0.15:
			pitch = clampf(pitch + ay * delta * 1.2, 0.02, 1.3)
		if absf(ry) > 0.15:
			dist = clampf(dist + ry * delta * 6.0, 2.5, 18.0)
		if absf(rx) > 0.15:
			lx += rx
	if lx != 0.0:
		yaw -= lx * delta * 1.8
	_apply()

func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_B:
				get_viewport().set_input_as_handled()
				close()
			JOY_BUTTON_Y:
				get_viewport().set_input_as_handled()
				next_filter()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		_pinch = _pinch_len()
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() >= 2:
			var l := _pinch_len()
			if _pinch > 0.0:
				dist = clampf(dist * _pinch / maxf(l, 1.0), 2.5, 18.0)
			_pinch = l
		else:
			_orbit(event.relative)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_orbit(event.relative)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(-0.6)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(0.6)

func _pinch_len() -> float:
	if _touches.size() < 2:
		return 0.0
	var v := _touches.values()
	return (v[0] as Vector2).distance_to(v[1])

func _orbit(rel: Vector2) -> void:
	yaw -= rel.x * 0.006
	pitch = clampf(pitch + rel.y * 0.004, 0.02, 1.3)
	_apply()

## Arayüzü gizleyip bir kare bekler, görüntüyü PNG kaydeder. Önce Resimler/F-SPEED, olmazsa user://photos.
func capture() -> void:
	_ui.visible = false
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_ui.visible = true
	var name := "fspeed_%s.png" % Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var dirs: Array = []
	var pics := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if pics != "":
		dirs.append(pics.path_join("F-SPEED"))
	dirs.append("user://photos")
	last_path = ""
	for d in dirs:
		DirAccess.make_dir_recursive_absolute(d)
		var p: String = d.path_join(name)
		if img and img.save_png(p) == OK:
			last_path = p
			break
	if last_path != "":
		GameState.photos += 1
		GameState.save_settings()
		_info.text = "KAYDEDİLDİ: " + (last_path.get_base_dir().get_file() + "/" + name)
	else:
		_info.text = "KAYDEDİLEMEDİ"
