extends SceneTree
var role := ""
var failed := false
func _initialize() -> void:
	_run.call_deferred()

func _fail(s: String) -> void:
	printerr("FSPEED ONLINE FAIL ",role,": ",s)
	failed=true
	quit(1)

func _run() -> void:
	role=OS.get_environment("FSPEED_QA_ROLE")
	var file := OS.get_environment("FSPEED_QA_CODE_FILE")
	var net = root.get_node("RaceNet")
	var gs = root.get_node("GameState")
	gs.quality=0
	gs.gearbox=gs.GEARBOX_AUTO
	net.lost.connect(func(reason): _fail(reason))
	net.launch.connect(func(): change_scene_to_file.call_deferred("res://scenes/Race.tscn"))
	if role=="host":
		net.open_room(true)
		var f:=FileAccess.open(file,FileAccess.WRITE)
		f.store_string(net.code)
		f.close()
	else:
		var wait_until:=Time.get_ticks_msec()+30000
		while not FileAccess.file_exists(file) or FileAccess.get_file_as_string(file).strip_edges().is_empty():
			if Time.get_ticks_msec()>wait_until:
				_fail("host code missing")
				return
			await process_frame
		net.open_room(false,FileAccess.get_file_as_string(file))
	var deadline:=Time.get_ticks_msec()+120000
	while not failed and (net.phase!="lobby" or net.drivers.size()!=2):
		if Time.get_ticks_msec()>deadline:
			_fail("two-client lobby timeout")
			return
		await process_frame
	print("FSPEED ONLINE LOBBY ",role," drivers=",net.drivers.size()," uid=",net.uid)
	if role=="host":
		await create_timer(1.5).timeout
		net.begin()
	while not failed and (current_scene==null or current_scene.state!="racing"):
		if Time.get_ticks_msec()>deadline:
			_fail("race start timeout")
			return
		await process_frame
	var scene = current_scene
	if not scene.net_mode or scene.cars.size()!=2 or scene.net_rakip.size()!=1:
		_fail("real race scene roster")
		return
	var other: String=scene.net_rakip.keys()[0]
	var remote = scene.net_rakip[other]
	var first: Vector3=remote.global_position
	Input.action_press("throttle")
	var move_deadline:=Time.get_ticks_msec()+15000
	while not failed and (not net.sequence.has(other) or remote.global_position.distance_to(first)<1.0):
		if Time.get_ticks_msec()>move_deadline:
			_fail("remote moving state missing")
			return
		await process_frame
	print("FSPEED ONLINE REAL MOTION ",role," remote_distance=",remote.global_position.distance_to(first)," latency=",net.ping)
	if role=="guest":
		var resume: String=net.link.resume
		net.link.socket.close()
		var reconnect_deadline:=Time.get_ticks_msec()+18000
		var saw_retry:=false
		while not failed:
			saw_retry=saw_retry or net.link.reconnecting
			if saw_retry and net.link.online and net.link.resume==resume:
				break
			if Time.get_ticks_msec()>reconnect_deadline:
				_fail("resume timeout")
				return
			await process_frame
		var prev: int=net.sequence.get(other,-1)
		while not failed and int(net.sequence.get(other,-1))<=prev:
			if Time.get_ticks_msec()>reconnect_deadline:
				_fail("state did not resume")
				return
			await process_frame
		print("FSPEED ONLINE RESUME PASS same identity and fresh peer state")
	Input.action_release("throttle")
	# Host remains running long enough for independently reconnecting guest.
	await create_timer(10.0 if role=="host" else 1.0).timeout
	print("FSPEED ONLINE CLIENT PASS ",role)
	quit()
