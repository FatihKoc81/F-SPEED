extends "res://scripts/race.gd"
## Yerel, bağımsız iki yarışçı: aynı pist ve fizik dünyası; ayrı kamera ve cihaz.

const DEADZONE := 0.17
const JOIN_THRESHOLD := 0.68
const JOIN_NEUTRAL := 0.32
const COLORS := [Color(0.18, 0.78, 1), Color(1.0, 0.46, 0.2)]
var pads: Array[int] = [-1, -1]
var axes: Array[Dictionary] = [{}, {}]
var buttons: Array[Dictionary] = [{}, {}]
var join_history: Dictionary = {}
var seen_joy_ids: Dictionary = {}
var slot_was_listed: Array[bool] = [false, false]
var fallback_steer_axis: Array[int] = [-1, -1]
var fallback_gas_button: Array[int] = [-1, -1]
var os_pad_count := 0
var last_input_text := "Henüz oyun kolu olayı yok."
var diag_timer := 0.0
var diagnostic: Label
var local_cameras: Array[ChaseCamera] = []
var views: Array[SubViewport] = []
var panel_labels: Array[Label] = []
var overlay: PanelContainer
var heading: Label
var detail: Label
var start_button: Button
var resume_button: Button
var winner := -1
var lap_target := 3
var was_racing := false
var _count := 3.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	state = "joining"
	lap_target = maxi(GameState.race_laps(), 1)
	_build_environment()
	track = Track.new()
	track.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(track)
	track.build(GameState.quality, GameState.race_track())
	skid_marks = SkidMarks.new()
	skid_marks.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(skid_marks)
	if GameState.race_weather() == GameState.WEATHER_RAIN:
		track.set_wet(1.0)
		if track.road_mat:
			track.road_mat.set_shader_parameter("rain_wet", 1.0)
	for i in 2:
		var c := RaceCar.new()
		c.name = "LocalPlayer%d" % (i + 1)
		c.setup(track, COLORS[i], false, "OYUNCU %d" % (i + 1), GameState.car(), GameState.car_stats(), GameState.style_for())
		c.manual = GameState.gearbox == GameState.GEARBOX_MANUAL
		c.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(c)
		var idx := track.widx(-5)
		c.global_transform = track.transform_at(idx, -3.6 if i == 0 else 3.6, 0.55)
		c.track_idx = idx
		c.skid = skid_marks
		c.frozen = true
		cars.append(c)
		c.lap_completed.connect(_local_lap)
	for c in cars:
		c.ai_neighbors = cars
	player = cars[0]
	audio = EngineAudio.new()
	audio.car = player
	audio.rakipler = [cars[1]]
	audio.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(audio)
	GameState.play_music("race")
	_build_split()
	Input.joy_connection_changed.connect(_controller_changed)
	_show_join()

func _label_local(t: String, px: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.07))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _button_local(parent: Control, t: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(240, 62)
	b.add_theme_font_size_override("font_size", 30)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func _build_split() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var split := HBoxContainer.new()
	layer.add_child(split)
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 5)
	var world := get_viewport().world_3d
	for i in 2:
		var pane := Control.new()
		pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pane.clip_contents = true
		split.add_child(pane)
		var container := SubViewportContainer.new()
		container.stretch = true
		container.stretch_shrink = 1
		container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pane.add_child(container)
		container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var vp := SubViewport.new()
		vp.world_3d = world
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.handle_input_locally = false
		GameState.apply_split_quality(vp)
		container.add_child(vp)
		views.append(vp)
		var cam := ChaseCamera.new()
		cam.mode = 1
		cam.target = cars[i]
		cam.process_mode = Node.PROCESS_MODE_PAUSABLE
		cam.keep_aspect = Camera3D.KEEP_WIDTH
		vp.add_child(cam)
		cam.make_current()
		cam.snap()
		local_cameras.append(cam)
		if GameState.race_weather() == GameState.WEATHER_SNOW:
			preload("res://scripts/nivalis.gd").snowfall(cam, 0)
		var label := _label_local("OYUNCU %d" % (i + 1), 35, COLORS[i])
		pane.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		label.offset_top = 25
		panel_labels.append(label)
	var bar := HBoxContainer.new()
	layer.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_left = -270
	bar.offset_right = 270
	bar.offset_top = -85
	bar.offset_bottom = -18
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_button_local(bar, "DURAKLAT", _pause_local)
	_button_local(bar, "MENÜ", _leave_local)
	overlay = PanelContainer.new()
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	overlay.offset_left = -460
	overlay.offset_right = 460
	overlay.offset_top = -300
	overlay.offset_bottom = 300
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.045, 0.075, 0.96)
	style.border_color = Color(0.3, 0.7, 1.0)
	style.set_border_width_all(3)
	style.set_corner_radius_all(24)
	style.set_content_margin_all(30)
	overlay.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	overlay.add_child(box)
	heading = _label_local("Gamepad Plus", 54)
	box.add_child(heading)
	detail = _label_local("", 27)
	box.add_child(detail)
	diagnostic = _label_local("", 21, Color(0.65, 0.86, 1.0))
	diagnostic.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	diagnostic.custom_minimum_size = Vector2(790, 0)
	box.add_child(diagnostic)
	start_button = _button_local(box, "YARIŞI BAŞLAT", _begin_countdown)
	resume_button = _button_local(box, "DEVAM ET", _resume_local)
	_button_local(box, "ANA MENÜ", _leave_local)

func _show_join() -> void:
	overlay.show()
	heading.text = "Gamepad Plus"
	detail.text = "1. kol: %s\n2. kol: %s\nHer oyuncu kendi kolunda herhangi bir düğmeye bassın\nveya çubuğu belirgin şekilde sağa/sola hareket ettirsin.\nSol çubuk: yön • R1/A: gaz • L1: fren\nR2: nitro • L2: el freni" % [_pad_text(0), _pad_text(1)]
	_refresh_device_diagnostics()
	start_button.visible = not was_racing
	start_button.disabled = not _both_joined()
	resume_button.visible = was_racing
	resume_button.disabled = not _both_joined()

func _both_joined() -> bool:
	return pads[0] >= 0 and pads[1] >= 0 and pads[0] != pads[1]

func _pad_text(i: int) -> String:
	if pads[i] < 0:
		return "Bekleniyor"
	var pad_name := Input.get_joy_name(pads[i]) if Input.get_connected_joypads().has(pads[i]) else ""
	return "Hazır • ID %d%s" % [pads[i], " · " + pad_name.left(32) if not pad_name.is_empty() else ""]

func _refresh_device_diagnostics() -> void:
	var ids := Input.get_connected_joypads()
	os_pad_count = ids.size()
	for i in 2:
		if pads[i] < 0:
			continue
		if ids.has(pads[i]):
			slot_was_listed[i] = true
		elif slot_was_listed[i]:
			_controller_changed(pads[i], false)
			return
	if diagnostic == null:
		return
	var descriptions: PackedStringArray = []
	for device in ids:
		var pad_name := Input.get_joy_name(device)
		descriptions.append("%d:%s" % [device, pad_name.left(28) if not pad_name.is_empty() else "kol"])
	var observed: PackedStringArray = []
	for device in seen_joy_ids.keys():
		observed.append(str(device))
	var warning := "İki ayrı Android cihaz kimliği gerekir." if os_pad_count < 2 and not _both_joined() else ""
	if os_pad_count < 2 and _both_joined():
		warning = "Android listesindeki sayı farklı; iki ayrı gerçek olay kimliği algılandı."
	diagnostic.text = "Android/Godot kol sayısı: %d • %s\nOturumda olay gönderen ID: %s | %s\n%s" % [os_pad_count, ", ".join(descriptions) if not descriptions.is_empty() else "listede yok", ", ".join(observed) if not observed.is_empty() else "yok", last_input_text, warning]

func _assign_device(device: int, join_axis: int = -1, join_button: int = -1) -> bool:
	if device < 0 or pads.has(device):
		return false
	var slot := pads.find(-1)
	if slot < 0:
		return false
	pads[slot] = device
	slot_was_listed[slot] = Input.get_connected_joypads().has(device)
	fallback_steer_axis[slot] = join_axis if join_axis >= 0 and join_axis not in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] else -1
	fallback_gas_button[slot] = join_button if join_button >= 0 and join_button not in [JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_BACK,JOY_BUTTON_GUIDE,JOY_BUTTON_START,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,15,16] else -1
	axes[slot].clear()
	buttons[slot].clear()
	_show_join()
	return true

func _consider_motion_join(m: InputEventJoypadMotion) -> bool:
	var key := "%d:%d" % [m.device, m.axis]
	var prior: Variant = join_history.get(key)
	join_history[key] = m.axis_value
	if absf(m.axis_value) < JOIN_THRESHOLD:
		return false
	# A known stick movement is intentional even if Android did not report idle.
	# For generic axes require a neutral sample before a large excursion; a resting
	# trigger at -1 cannot accidentally claim a player slot.
	if m.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		return false
	var known_stick := m.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]
	if (known_stick and (prior == null or absf(float(prior)) <= JOIN_NEUTRAL)) or (not known_stick and prior != null and absf(float(prior)) <= JOIN_NEUTRAL):
		return _assign_device(m.device, m.axis)
	return false

func _controller_changed(device: int, connected: bool) -> void:
	if connected:
		if state == "joining":
			_show_join()
		return
	for key in join_history.keys():
		if str(key).begins_with("%d:" % device):
			join_history.erase(key)
	var slot := pads.find(device)
	if slot < 0:
		_refresh_device_diagnostics()
		return
	pads[slot] = -1
	slot_was_listed[slot] = false
	fallback_steer_axis[slot] = -1
	fallback_gas_button[slot] = -1
	last_input_text = "ID %d bağlantısı kesildi." % device
	for i in 2:
		axes[i].clear()
		buttons[i].clear()
		_neutral(i)
	if state == "finished":
		return
	if state == "racing":
		was_racing = true
	elif state == "countdown":
		was_racing = false
	# A manually paused countdown must stay a countdown after reconnection.
	# A manually paused running race preserves its was_racing flag.
	state = "joining"
	get_tree().paused = true
	_show_join()

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var b := event as InputEventJoypadButton
		if b.device >= 0:
			seen_joy_ids[b.device] = true
		last_input_text = "ID %d düğme %d%s" % [b.device,b.button_index," basıldı" if b.pressed else " bırakıldı"]
		if state == "joining" and b.pressed and not pads.has(b.device):
			_assign_device(b.device, -1, b.button_index)
			get_viewport().set_input_as_handled()
			return
		var slot := pads.find(b.device)
		if slot < 0:
			return
		buttons[slot][b.button_index] = b.pressed
		if b.pressed:
			if b.button_index == JOY_BUTTON_START:
				if state == "joining" and _both_joined():
					if was_racing:
						_resume_local()
					else:
						_begin_countdown()
				elif state == "paused":
					_resume_local()
				elif state in ["countdown", "racing"]:
					_pause_local()
				elif state == "finished":
					_leave_local()
			elif state == "racing" and not cars[slot].is_finished:
				if b.button_index == JOY_BUTTON_BACK:
					local_cameras[slot].cycle_mode()
				elif b.button_index == JOY_BUTTON_Y:
					cars[slot].reset_to_track()
				elif b.button_index == JOY_BUTTON_DPAD_UP:
					cars[slot].shift_up()
				elif b.button_index == JOY_BUTTON_DPAD_DOWN:
					cars[slot].shift_down()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion:
		var m := event as InputEventJoypadMotion
		if m.device >= 0:
			seen_joy_ids[m.device] = true
		last_input_text = "ID %d eksen %d: %.2f" % [m.device,m.axis,m.axis_value]
		if state == "joining" and not pads.has(m.device):
			if _consider_motion_join(m):
				get_viewport().set_input_as_handled()
			return
		var slot := pads.find(m.device)
		if slot >= 0:
			axes[slot][m.axis] = m.axis_value
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode != KEY_ESCAPE:
		last_input_text = "Klavye tuşu algılandı; ayrı kol kimliği bildirilmiyor."
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if state in ["racing", "countdown"]:
			_pause_local()
		elif state == "paused":
			_resume_local()
		else:
			_leave_local()
		get_viewport().set_input_as_handled()

func _axis(slot: int, key: int) -> float:
	var value := float(axes[slot].get(key, 0.0))
	return signf(value) * clampf((absf(value) - DEADZONE) / (1.0 - DEADZONE), 0.0, 1.0)

func _button(slot: int, key: int) -> bool:
	return bool(buttons[slot].get(key, false))

func _neutral(i: int) -> void:
	var c: RaceCar = cars[i]
	c.in_throttle = 0.0
	c.in_brake = 1.0
	c.in_steer = 0.0
	c.in_nitro = false
	c.in_handbrake = false

func _read_local(i: int) -> void:
	var c: RaceCar = cars[i]
	if pads[i] < 0 or c.is_finished:
		_neutral(i)
		return
	var steer := _axis(i, JOY_AXIS_LEFT_X)
	if absf(steer) < 0.01:
		steer = _axis(i, JOY_AXIS_RIGHT_X)
	if absf(steer) < 0.01 and fallback_steer_axis[i] >= 0:
		steer = _axis(i, fallback_steer_axis[i])
	steer += float(_button(i, JOY_BUTTON_DPAD_RIGHT)) - float(_button(i, JOY_BUTTON_DPAD_LEFT))
	c.in_steer = clampf(steer, -1.0, 1.0)
	var y1 := _axis(i, JOY_AXIS_RIGHT_Y)
	var y2 := _axis(i, JOY_AXIS_LEFT_Y)
	var vertical := y1 if absf(y1) >= absf(y2) else y2
	var gas := _button(i, JOY_BUTTON_RIGHT_SHOULDER) or _button(i, JOY_BUTTON_A) or (fallback_gas_button[i] >= 0 and _button(i, fallback_gas_button[i]))
	var stop := _button(i, JOY_BUTTON_LEFT_SHOULDER)
	if not c.manual:
		gas = gas or _button(i, JOY_BUTTON_DPAD_UP)
		stop = stop or _button(i, JOY_BUTTON_DPAD_DOWN)
	c.in_throttle = maxf(float(gas), -vertical)
	c.in_brake = maxf(float(stop), vertical)
	c.in_nitro = _button(i, JOY_BUTTON_X) or _button(i, 16) or _axis(i, JOY_AXIS_TRIGGER_RIGHT) > 0.34
	c.in_handbrake = _button(i, JOY_BUTTON_B) or _button(i, 15) or _axis(i, JOY_AXIS_TRIGGER_LEFT) > 0.34

func _begin_countdown() -> void:
	if state != "joining" or not _both_joined():
		return
	state = "countdown"
	_count = 3.0
	get_tree().paused = false
	overlay.hide()

func _pause_local() -> void:
	if state not in ["racing", "countdown"]:
		return
	was_racing = state == "racing"
	state = "paused"
	for i in 2:
		_neutral(i)
		axes[i].clear()
		buttons[i].clear()
	get_tree().paused = true
	overlay.show()
	heading.text = "DURAKLATILDI"
	detail.text = "Her iki oyuncu da hazır olduğunda devam edin."
	start_button.hide()
	resume_button.show()
	resume_button.disabled = not _both_joined()

func _resume_local() -> void:
	if state not in ["paused", "joining"] or not _both_joined():
		return
	state = "racing" if was_racing else "countdown"
	get_tree().paused = false
	overlay.hide()

func _process(delta: float) -> void:
	diag_timer += delta
	if diag_timer >= 0.25:
		diag_timer = 0.0
		_refresh_device_diagnostics()
	if state == "countdown":
		_count -= delta
		if _count <= 0.0:
			state = "racing"
			for c in cars:
				c.frozen = false
	if state in ["joining", "paused", "finished"]:
		return
	for i in 2:
		var c: RaceCar = cars[i]
		var status := " • BİTİRDİ" if c.is_finished else (" • %d" % maxi(1, int(ceil(_count))) if state == "countdown" else "")
		panel_labels[i].text = "OYUNCU %d%s\n%d km/sa     TUR %d/%d" % [i + 1, status, int(c.kmh()), clampi(c.lap, 1, lap_target), lap_target]
		if winner >= 0:
			panel_labels[i].text += "\nKAZANAN: OYUNCU %d" % (winner + 1)

func _physics_process(_delta: float) -> void:
	if state != "racing":
		return
	for i in 2:
		_read_local(i)

func _local_lap(c: RaceCar, _lap_time: float) -> void:
	if state != "racing" or c.is_finished or c.lap <= lap_target:
		return
	c.mark_finished()
	c.frozen = true
	var slot := cars.find(c)
	if winner < 0:
		winner = slot
	if cars[0].is_finished and cars[1].is_finished:
		state = "finished"
		overlay.show()
		heading.text = "OYUNCU %d KAZANDI!" % (winner + 1)
		detail.text = "Oyuncu 1: %s\nOyuncu 2: %s" % [GameState.format_time(cars[0].finish_time), GameState.format_time(cars[1].finish_time)]
		start_button.hide()
		resume_button.hide()

func _leave_local() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _exit_tree() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and overlay != null and state in ["racing", "countdown"]:
		_pause_local()
