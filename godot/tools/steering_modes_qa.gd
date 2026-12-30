extends SceneTree
## Isolated genuine controls regression, no real network, account, leaderboard or game progression.
var failures: Array[String] = []
func _initialize() -> void:
	_run.call_deferred()
func expect(ok: bool, msg: String) -> void:
	if ok: print("PASS ",msg)
	else:
		failures.append(msg)
		printerr("FAIL ",msg)
func touch_event(t: Control, idx: int, at: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index=idx
	ev.position=root.get_final_transform()*t.get_global_transform_with_canvas()*at
	ev.pressed=down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func drag_event(t: Control, idx: int, at: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index=idx
	ev.position=root.get_final_transform()*t.get_global_transform_with_canvas()*at
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func _run() -> void:
	OS.set_environment("FSPEED_TOUCH","1")
	root.size=Vector2i(1280,576)
	var gs = root.get_node("GameState")
	var menu = (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene=menu
	for i in range(6): await process_frame
	menu._home_hits[4].pressed.emit()
	for i in range(6): await process_frame
	var mode_names:=["ControlWheel","ControlGyro","ControlGamepad"]
	var labels:=["DİREKSİYON","JİROSKOP","OYUN KOLU"]
	var choices:Array[Button]=[]
	for i in range(3):
		var b:=menu.find_child(mode_names[i],true,false) as Button
		expect(b!=null and b.is_visible_in_tree() and b.text.begins_with(labels[i]),"actual settings control visible "+labels[i])
		if b!=null: choices.append(b)
	if choices.size()!=3: quit(1);return
	for i in range(3):
		for j in range(i+1,3):
			expect(not choices[i].get_global_rect().intersects(choices[j].get_global_rect()),"separate controls %d and %d"%[i,j])
		choices[i].pressed.emit()
		expect(gs.control==i and choices[i].button_pressed,"explicit selectable mode "+labels[i])
		var cfg:=ConfigFile.new()
		expect(cfg.load(gs.SAVE_PATH)==OK and int(cfg.get_value("settings","control",-1))==i,"saved control "+labels[i])
		gs.control=(i+1)%3
		gs.load_data()
		expect(gs.control==i,"saved mode survives settings reload "+labels[i])
	var event:=InputEventScreenTouch.new();event.index=99;event.pressed=true
	gs._input(event)
	expect(gs.control==gs.CONTROL_PAD and gs.effective_control()==gs.CONTROL_WHEEL,"temporary touchscreen fallback preserves selected gamepad")
	var cfg2:=ConfigFile.new();cfg2.load(gs.SAVE_PATH)
	expect(int(cfg2.get_value("settings","control",-1))==gs.CONTROL_PAD,"touch fallback does not rewrite persisted mode")
	gs.set_control(gs.CONTROL_WHEEL)
	menu.queue_free()
	await process_frame
	gs.rivals=0;gs.mode="race";gs.track_id=0;gs.laps=9;gs.weather=0
	var race=(load("res://scenes/Race.tscn") as PackedScene).instantiate()
	race.skip_intro=true
	root.add_child(race);current_scene=race
	for i in range(6):await process_frame
	race.state="racing"
	for c in race.cars:c.frozen=false
	var wheel = race.hud.touch
	if wheel==null: expect(false,"actual race touch node missing");quit(1);return
	wheel.visible=true
	wheel._layout()
	var center:Vector2=wheel._wheel_center
	var distance:float=wheel.STEER_DRAG*wheel._area().y/1080.0
	var gas:Vector2=wheel._rects["gas"].get_center()
	var brake:Vector2=wheel._rects["brake"].get_center()
	touch_event(wheel,0,center,true);drag_event(wheel,0,center+Vector2(distance*0.35,0));await process_frame
	race._read_input()
	var small:float=race.player.in_steer
	drag_event(wheel,0,center+Vector2(distance*0.70,0));await process_frame;race._read_input()
	expect(small>0.15 and race.player.in_steer>small+0.2 and race.player.in_steer<=1.0,"smooth proportional touch steering through actual race input")
	touch_event(wheel,1,gas,true);await process_frame;race._read_input()
	expect(race.player.in_throttle>0.99 and race.player.in_steer>0.4,"simultaneous real wheel and gas")
	var start:Vector3=race.player.global_position
	for i in range(90):await physics_frame
	expect(race.player.speed>1.0 and race.player.global_position.distance_to(start)>0.5,"actual car moves under wheel+throttle")
	drag_event(wheel,0,center-Vector2(distance*0.6,0));await process_frame;await process_frame;race._read_input()
	expect(race.player.in_steer < -0.3,"actual left steering")
	touch_event(wheel,0,center,false);await process_frame;race._read_input()
	expect(absf(race.player.in_steer)<0.001 and race.player.in_throttle>0.99,"wheel release neutral, gas remains held")
	touch_event(wheel,1,gas,false);touch_event(wheel,2,brake,true);await process_frame;race._read_input()
	expect(race.player.in_brake>0.99 and race.player.in_throttle<0.001,"independent brake")
	touch_event(wheel,2,brake,false)
	var radius:float=wheel._wheel_radius
	touch_event(wheel,3,center+Vector2(0,-radius*0.8),true)
	drag_event(wheel,3,center+Vector2(radius*0.57,-radius*0.57));await process_frame;race._read_input()
	expect(race.player.in_steer>0.2,"rotary steering simit actual input")
	wheel._notification(NOTIFICATION_APPLICATION_FOCUS_OUT);race._read_input()
	expect(absf(race.player.in_steer)<0.001 and race.player.in_brake<0.001,"focus loss clears held touch")
	gs.set_control(gs.CONTROL_TILT);await process_frame
	touch_event(wheel,4,center,true);drag_event(wheel,4,center+Vector2(distance,0));await process_frame;race._read_input()
	expect(absf(wheel.steer)<0.001 and gs.effective_control()==gs.CONTROL_TILT,"gyro selection ignores manual steering; sensor branch preserved")
	touch_event(wheel,4,center,false)
	touch_event(wheel,5,gas,true);await process_frame;race._read_input()
	expect(race.player.in_throttle>0.99,"gyro retains touch pedal")
	touch_event(wheel,5,gas,false)
	gs.set_control(gs.CONTROL_PAD);await process_frame
	Input.action_press("steer_left",0.65);race._read_input()
	expect(race.player.in_steer<-0.6,"gamepad/keyboard steer action remains functional")
	Input.action_release("steer_left")
	gs.set_control(gs.CONTROL_WHEEL)
	if failures.is_empty():
		print("FSPEED STEERING PASS: all settings modes visible, persistent, actual touch wheel, gas/brake, gyro branch, gamepad action and neutral.")
		quit(0)
	else: quit(1)

