class_name Cinematic
extends Node
## 3.0 sinematik sunum (PS5 tarzı): siyahtan açılış, yarış öncesi tanıtım (sinema şeritleri, üç kamera planı,
## alan derinliği, etkinlik başlığı) ve bitişte ağır çekim yörünge kamerası. Dokunuş / tuş / kol tuşu ile geçilir.

signal intro_done

const BAR_H := 128.0

var cam: Camera3D
var attrs: CameraAttributesPractical
var layer: CanvasLayer
var _top: ColorRect
var _bot: ColorRect
var _fade: ColorRect
var _title_box: Control
var _title: Label
var _sub: Label
var _tag: Label
var _skip: Label
var _shots: Array = []
var _shot := -1
var _t := 0.0
var _mode := ""
var _target: Node3D
var _base: Transform3D
var _track_base: Transform3D
var _end_cam: Camera3D
var _orbit_a := 0.0
var _orbit_r := 6.5

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = CanvasLayer.new()
	layer.layer = 12
	add_child(layer)
	_top = _rect(Color.BLACK, Vector2(0, -BAR_H), Vector2(1920, BAR_H))
	_bot = _rect(Color.BLACK, Vector2(0, 1080), Vector2(1920, BAR_H))
	_title_box = Control.new()
	_title_box.position = Vector2(96, 760)
	_title_box.size = Vector2(1400, 180)
	_title_box.modulate.a = 0.0
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_title_box)
	var accent := ColorRect.new()
	accent.color = Color(1.0, 0.36, 0.14)
	accent.position = Vector2(0, 14)
	accent.size = Vector2(8, 128)
	_title_box.add_child(accent)
	_tag = _label(26, Color(1.0, 0.62, 0.3), Vector2(30, 0))
	_title = _label(78, Color.WHITE, Vector2(28, 30))
	_sub = _label(30, Color(0.72, 0.8, 0.92), Vector2(30, 126))
	for l in [_tag, _title, _sub]:
		_title_box.add_child(l)
	_skip = _label(24, Color(0.7, 0.72, 0.78), Vector2(1440, 1080 - BAR_H * 0.5 - 16))
	_skip.text = "GEÇ: DOKUN / A"
	_skip.modulate.a = 0.0
	layer.add_child(_skip)
	_fade = _rect(Color.BLACK, Vector2.ZERO, Vector2(1920, 1080))
	_fade.modulate.a = 0.0
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.far = 900.0
	attrs = CameraAttributesPractical.new()
	# 8.6: gündüz pistlerinde alan derinliği kapalı; aracı da bulandırıyordu
	attrs.dof_blur_far_enabled = GameState.quality >= 2 and not GameState.low_gpu and not GameState.is_world_track()
	attrs.dof_blur_far_distance = 12.0
	attrs.dof_blur_far_transition = 10.0
	attrs.dof_blur_amount = 0.06
	cam.attributes = attrs
	add_child(cam)
	_olcule()
	get_viewport().size_changed.connect(_olcule)

## 8.6: karartma ve sinema şeritleri 1920 px sabitti; 20:9 telefonda ekranın sağ beşte birini açık bırakıyordu
var _serit := false
func _olcule() -> void:
	var g := get_viewport().get_visible_rect().size
	_top.size = Vector2(g.x, BAR_H)
	_bot.size = Vector2(g.x, BAR_H)
	_bot.position.y = g.y - BAR_H if _serit else g.y
	_fade.size = g
	_title_box.position.y = g.y - 320.0
	_skip.position = Vector2(g.x - 330.0, g.y - BAR_H * 0.5 - 16)

func _rect(c: Color, pos: Vector2, size: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.position = pos
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(r)
	return r

func _label(px: int, col: Color, pos: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_override("font", GameState.ui_font(900, true))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## Siyahtan açılış (sahne kurulumu gizlenir)
func fade_in(duration := 0.9) -> void:
	_fade.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(_fade, "modulate:a", 0.0, duration)

func _bars(show: bool) -> void:
	_serit = show
	var alt := get_viewport().get_visible_rect().size.y
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_top, "position:y", 0.0 if show else -BAR_H, 0.5)
	tw.tween_property(_bot, "position:y", alt - BAR_H if show else alt, 0.5)

## Yarış öncesi tanıtım. target: oyuncu aracı (gridde), end_cam: sürüş kamerası (son plan ona süzülür)
var _tw_title: Tween
var _tw_skip: Tween

func play_intro(target: Node3D, end_cam: Camera3D, track_base: Transform3D, side: float, tag: String, title: String, sub: String) -> void:
	_target = target
	_base = target.global_transform
	_track_base = track_base
	_end_cam = end_cam
	_tag.text = tag
	_title.text = title
	_sub.text = sub
	# Araç yerel ekseni: +X sol, +Y yukarı, +Z ileri. a→b kamera, la→lb bakış noktası
	_shots = [
		{"dur": 2.7, "a": Vector3(3.4, 0.75, 7.0), "b": Vector3(-2.4, 0.9, 6.0), "la": Vector3(0, 0.45, 0.5), "lb": Vector3(0, 0.45, 0.0), "fov": 42.0, "focus": 5.5},
		{"dur": 2.5, "space": "track", "a": Vector3(8.6 * side, 1.3, -7.0), "b": Vector3(8.6 * side, 1.8, 19.0), "la": Vector3(3.6 * side, 0.6, 0.0), "lb": Vector3(0, 0.6, 9.0), "fov": 48.0, "focus": 8.5},
		{"dur": 2.6, "a": Vector3(3.0, 13.0, -24.0), "b": Vector3(0.0, 3.0, -8.0), "la": Vector3(0, 0.5, 14.0), "lb": Vector3(0, 0.8, 6.0), "fov": 55.0, "focus": 30.0},
	]
	_mode = "intro"
	_shot = -1
	cam.make_current()
	_bars(true)
	_tw_title = create_tween()
	_tw_title.tween_interval(0.5)
	_tw_title.tween_property(_title_box, "modulate:a", 1.0, 0.5)
	_tw_skip = create_tween()
	_tw_skip.tween_property(_skip, "modulate:a", 1.0, 0.6).set_delay(0.8)
	_next_shot()

func _next_shot() -> void:
	_shot += 1
	_t = 0.0
	if _shot >= _shots.size():
		finish_intro()
		return
	var s: Dictionary = _shots[_shot]
	cam.fov = s["fov"]
	attrs.dof_blur_far_distance = float(s["focus"]) + 3.0
	attrs.dof_blur_far_transition = float(s["focus"]) * 1.2
	_apply_shot(0.0)

## 8.6: yol boyunca süzülen plan yolun kendisini izler; virajlı ya da eğimli başlangıçta duvarın ve yerin içine girmez
var iz: Track
var iz_idx := 0
func _yolda(v: Vector3) -> Vector3:
	var f := v.z / Track.SPACING
	var i := floori(f)
	var o: Array[Vector3] = []
	for q in [iz_idx + i, iz_idx + i + 1]:
		var w := iz.widx(q)
		var yan := -v.x
		o.append(iz.points[w] + iz.rights[w] * clampf(yan, 1.1 - iz.wall_at(w, -1.0), iz.wall_at(w, 1.0) - 1.1) + Vector3.UP * v.y)
	return o[0].lerp(o[1], f - i)

func _apply_shot(k: float) -> void:
	var s: Dictionary = _shots[_shot]
	var e := k * k * (3.0 - 2.0 * k)
	var base := _track_base if s.get("space", "car") == "track" else _base
	var pos: Vector3 = base * (s["a"] as Vector3).lerp(s["b"], e)
	var look: Vector3 = base * (s["la"] as Vector3).lerp(s["lb"], e)
	if s.get("space", "car") == "track" and iz != null and iz.is_world():
		pos = _yolda((s["a"] as Vector3).lerp(s["b"], e))
		look = _yolda((s["la"] as Vector3).lerp(s["lb"], e))
	var t := Transform3D(Basis.looking_at(look - pos, Vector3.UP), pos)
	if _shot == _shots.size() - 1 and _end_cam:
		# Son plan sürüş kamerasına süzülür
		var w := clampf((k - 0.45) / 0.55, 0.0, 1.0)
		w = w * w * (3.0 - 2.0 * w)
		t = t.interpolate_with(_end_cam.global_transform, w)
		cam.fov = lerpf(float(s["fov"]), _end_cam.fov, w)
	cam.global_transform = t

func finish_intro() -> void:
	if _mode != "intro":
		return
	_mode = ""
	_bars(false)
	# Erken geçilince gecikmeli belirme tween'leri yazıyı yeniden açmasın (sahip ekranında yarış boyunca kalıyordu)
	for t in [_tw_title, _tw_skip]:
		if t and t.is_valid():
			t.kill()
	var tw := create_tween().set_parallel()
	tw.tween_property(_title_box, "modulate:a", 0.0, 0.3)
	tw.tween_property(_skip, "modulate:a", 0.0, 0.3)
	if _end_cam:
		_end_cam.make_current()
	intro_done.emit()

func is_playing() -> bool:
	return _mode == "intro"

## Bitiş: aracın çevresinde dönen kamera, sinema şeritleri, alan derinliği
func orbit(target: Node3D, title := "") -> void:
	_target = target
	_mode = "orbit"
	_orbit_a = target.global_transform.basis.get_euler().y + PI * 0.75
	_orbit_r = 6.5
	cam.fov = 46.0
	attrs.dof_blur_far_distance = 10.0
	attrs.dof_blur_far_transition = 12.0
	cam.make_current()
	_bars(true)
	if title != "":
		_tag.text = ""
		_title.text = title
		_sub.text = ""
		create_tween().tween_property(_title_box, "modulate:a", 1.0, 0.4)

func hide_title() -> void:
	create_tween().tween_property(_title_box, "modulate:a", 0.0, 0.3)

func _process(delta: float) -> void:
	if _mode == "intro":
		_t += delta
		var s: Dictionary = _shots[_shot]
		_apply_shot(clampf(_t / float(s["dur"]), 0.0, 1.0))
		if _t >= float(s["dur"]):
			_next_shot()
	elif _mode == "orbit" and is_instance_valid(_target):
		_orbit_a += delta * 0.32
		var c := _target.global_position + Vector3.UP * 0.7
		var pos := c + Vector3(sin(_orbit_a) * _orbit_r, 1.6, cos(_orbit_a) * _orbit_r)
		cam.global_transform = Transform3D(Basis.looking_at(c - pos, Vector3.UP), pos)

func _input(event: InputEvent) -> void:
	if _mode != "intro":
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
		finish_intro()
