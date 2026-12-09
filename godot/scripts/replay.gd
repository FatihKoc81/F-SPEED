class_name Replay
extends Node3D
## Yarış tekrarı (3.2.0): yarışçıların konumu 15 Hz kaydedilir (son 60 sn); sonuç ekranında "TEKRARI İZLE"
## son 40 saniyeyi TV yayını kameralarıyla (pist kenarı, alçak takip, helikopter, ön tampon) oynatır.

signal done

const RATE := 1.0 / 15.0
const KEEP := 900          # kare (60 sn)
const PLAY := 600          # oynatılan kare (40 sn)
const SHOT_LEN := 3.6

var track: Track
var cars: Array = []
var focus: RaceCar
var _data := {}            # car -> PackedFloat32Array (7'li)
var _frames := 0
var _acc := 0.0
var playing := false
var _t := 0.0
var _start := 0
var _cam: Camera3D
var _prev_cam: Camera3D
var _shot := -1
var _shot_t := 0.0
var _anchor := Vector3.ZERO
var _layer: CanvasLayer
var _label: Label

func bind(p_track: Track, p_cars: Array, p_focus: RaceCar) -> void:
	track = p_track
	cars = p_cars.duplicate()
	focus = p_focus
	for c in cars:
		_data[c] = PackedFloat32Array()

func frames() -> int:
	return _frames

func tick(delta: float) -> void:
	if playing:
		return
	_acc += delta
	if _acc < RATE:
		return
	_acc -= RATE
	for c in cars:
		var arr: PackedFloat32Array = _data[c]
		var tr: Transform3D = c.global_transform if is_instance_valid(c) else Transform3D()
		var q := tr.basis.get_rotation_quaternion()
		arr.append_array(PackedFloat32Array([tr.origin.x, tr.origin.y, tr.origin.z, q.x, q.y, q.z, q.w]))
		_data[c] = arr
	_frames += 1
	if _frames > KEEP + 150:
		var cut := _frames - KEEP
		for c in cars:
			_data[c] = (_data[c] as PackedFloat32Array).slice(cut * 7)
		_frames = KEEP

func start() -> void:
	if _frames < 30 or playing:
		return
	playing = true
	_t = 0.0
	_start = maxi(0, _frames - PLAY)
	for c in cars:
		if is_instance_valid(c) and c.visible:
			c.freeze = true
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.near = 0.1
	_cam.far = 1800.0
	add_child(_cam)
	_cam.make_current()
	_layer = CanvasLayer.new()
	_layer.layer = 8
	add_child(_layer)
	_label = Label.new()
	_label.add_theme_font_override("font", GameState.ui_font(900, true))
	_label.add_theme_font_size_override("font_size", 40)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("outline_size", 10)
	_label.position = Vector2(60, 46)
	_layer.add_child(_label)
	var hint := Label.new()
	hint.text = "Geç: dokun / A"
	hint.add_theme_font_override("font", GameState.ui_font(700))
	hint.add_theme_font_size_override("font_size", 26)
	hint.add_theme_color_override("font_color", Color(0.8, 0.85, 0.95, 0.8))
	hint.position = Vector2(60, 1000)
	_layer.add_child(hint)
	_shot = -1
	_apply(0.0)

func stop() -> void:
	if not playing:
		return
	playing = false
	if _prev_cam and is_instance_valid(_prev_cam):
		_prev_cam.make_current()
	if _cam:
		_cam.queue_free()
	if _layer:
		_layer.queue_free()
	done.emit()

func _process(delta: float) -> void:
	if not playing:
		return
	_t += delta
	var f := _t / RATE
	if _start + int(f) >= _frames - 1:
		stop()
		return
	_apply(f)
	_label.text = "●  TEKRAR   %s" % GameState.format_time(_t)
	_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.25) if int(_t * 2.0) % 2 == 0 else Color.WHITE)

func _unhandled_input(event: InputEvent) -> void:
	if not playing:
		return
	if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed) or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		stop()

func _pose(c, f: float) -> Transform3D:
	var arr: PackedFloat32Array = _data[c]
	var n := arr.size() / 7
	var a := clampi(_start + int(f), 0, n - 1)
	var b := mini(a + 1, n - 1)
	var w := clampf(f - floorf(f), 0.0, 1.0)
	var pa := Vector3(arr[a * 7], arr[a * 7 + 1], arr[a * 7 + 2])
	var pb := Vector3(arr[b * 7], arr[b * 7 + 1], arr[b * 7 + 2])
	var qa := Quaternion(arr[a * 7 + 3], arr[a * 7 + 4], arr[a * 7 + 5], arr[a * 7 + 6])
	var qb := Quaternion(arr[b * 7 + 3], arr[b * 7 + 4], arr[b * 7 + 5], arr[b * 7 + 6])
	return Transform3D(Basis(qa.slerp(qb, w).normalized()), pa.lerp(pb, w))

func _apply(f: float) -> void:
	for c in cars:
		if is_instance_valid(c) and c.visible:
			c.global_transform = _pose(c, f)
	var ft := _pose(focus, f)
	var shot := int(_t / SHOT_LEN) % 4
	if shot != _shot:
		_shot = shot
		var idx := track.nearest_index(ft.origin, -1, 0)
		var side := 1.0 if (int(_t / SHOT_LEN) / 4) % 2 == 0 else -1.0
		_anchor = track.transform_at(track.widx(idx + 45), side * (Track.WALL_OFFSET + 3.0), 2.6).origin
	var p := ft.origin
	var fwd := ft.basis.z
	match _shot:
		0: # pist kenarı yayın kamerası (yakınlaştırma)
			_cam.global_position = _anchor
			_cam.fov = clampf(1800.0 / maxf(_anchor.distance_to(p), 8.0), 12.0, 60.0)
			_cam.look_at(p + Vector3.UP * 0.6, Vector3.UP)
		1: # alçak takip
			_cam.fov = 62.0
			_cam.global_position = p - fwd * 5.5 + Vector3.UP * 0.9 + ft.basis.x * 1.4
			_cam.look_at(p + fwd * 6.0 + Vector3.UP * 0.6, Vector3.UP)
		2: # helikopter
			_cam.fov = 50.0
			var a := _t * 0.25
			_cam.global_position = p + Vector3(cos(a) * 26.0, 18.0, sin(a) * 26.0)
			_cam.look_at(p, Vector3.UP)
		_: # ön tampon, geriye bakış
			_cam.fov = 58.0
			_cam.global_position = p + fwd * 4.6 + Vector3.UP * 0.75
			_cam.look_at(p - fwd * 10.0 + Vector3.UP * 0.5, Vector3.UP)
