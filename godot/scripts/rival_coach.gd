extends Node3D

const SAVE := "user://rivals_sectors.cfg"
const COUNT := 25
var track: Track
var car: RaceCar
var label: Label
var timed := false
var cfg := ConfigFile.new()
var key := ""
var best := [0.0, 0.0, 0.0]
var splits: Array = []
var report := ""
var stamp := 0.0
var prev := -1
var prev_time := 0.0
var flash_until := 0.0
var refresh := 0.0
var invalid := false
var arrows: MultiMesh
var guide_points := PackedVector3Array()
var speeds := PackedFloat32Array()

func setup(t: Track, p: RaceCar, l: Label, timing: bool) -> void:
	track = t
	car = p
	label = l
	timed = timing
	key = "%s_%s_%d" % [track.layout["id"], GameState.car_id, GameState.race_weather()]
	if timed and cfg.load(SAVE) == OK:
		for i in 3:
			var v := float(cfg.get_value(key, str(i), 0.0))
			if is_finite(v) and v > 0.0:
				best[i] = v
	if GameState.line_guide:
		_build_guide()

func _bend(i: int) -> float:
	var a := track.tangents[track.widx(i - 9)]
	var b := track.tangents[track.widx(i + 9)]
	return clampf(-a.cross(b).y * 2.4, -1.0, 1.0)

func _build_guide() -> void:
	var wet := GameState.race_weather() == GameState.WEATHER_RAIN
	var grip := clampf(car.grip_mult, 0.8, 1.25) * (0.84 if wet else 1.0)
	var n := track.count()
	guide_points.resize(n)
	speeds.resize(n)
	for i in n:

		var offset := clampf(5.0 * _bend(i) - 2.5 * (_bend(i + 32) + _bend(i - 32)), -4.8, 4.8)
		guide_points[i] = track.points[i] + track.rights[i] * offset + Vector3.UP * 0.095
		speeds[i] = sqrt(14.0 * grip * track.radii[i])
	for k in range(2 * n - 1, -1, -1):
		var i := k % n
		var nxt := speeds[(i + 1) % n]
		speeds[i] = minf(speeds[i], sqrt(nxt * nxt + 2.0 * 10.0 * grip * Track.SPACING))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shape := [Vector3(-1.05, 0, 0.22), Vector3(0, 0, -0.83), Vector3(1.05, 0, 0.22), Vector3(1.05, 0, 0.8), Vector3(0, 0, -0.25), Vector3(-1.05, 0, 0.8)]
	for i in [0, 1, 4, 0, 4, 5, 1, 2, 3, 1, 3, 4]:
		st.add_vertex(shape[i])
	var mesh := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.surface_set_material(0, m)
	arrows = MultiMesh.new()
	arrows.transform_format = MultiMesh.TRANSFORM_3D
	arrows.use_colors = true
	arrows.mesh = mesh
	arrows.instance_count = COUNT
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = arrows
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	visible = false

func _guide(idx: int) -> void:
	if arrows == null:
		return
	visible = car.wrong_way_time < 0.4 and car.forward_speed > -1.0
	if not visible:
		return
	var start := idx - idx % 3 + 6
	for j in COUNT:
		var i := track.widx(start + j * 3)
		var dir := guide_points[track.widx(i + 1)] - guide_points[track.widx(i - 1)]
		var basis := Basis.looking_at(dir.normalized(), Vector3.UP)
		arrows.set_instance_transform(j, Transform3D(basis, guide_points[i]))
		var margin := speeds[i] - car.speed
		var c := Color("43f5c6") if margin > 4.0 else (Color("ffc54b") if margin > -1.0 else Color("ff4049"))
		c.a = 0.76 * (1.0 - smoothstep(16.0, 25.0, j))
		arrows.set_instance_color(j, c)

func _split(t: float) -> void:
	var i := splits.size()
	var elapsed := t - stamp
	stamp = t
	splits.append(elapsed)
	var diff := elapsed - float(best[i])
	var first := float(best[i]) <= 0.0
	label.text = "S%d   %.2f   %s" % [i + 1, elapsed, "İLK" if first else "%+.2f sn" % diff]
	label.add_theme_color_override("font_color", Color("63f7bb") if first or diff <= 0 else Color("ffa266"))
	flash_until = car.race_time + 3.0

func tick(delta: float) -> void:
	var i := car.track_idx
	if i < 0:
		return
	if timed and car.lap > 0:
		var now := car.race_time - car.lap_start
		if prev >= 0 and i > prev and i - prev <= 30 and splits.size() < 2:
			var gate := ceili(track.count() * (splits.size() + 1) / 3.0)
			if prev < gate and gate <= i:
				_split(lerpf(prev_time, now, float(gate - prev) / float(i - prev)))
		if prev >= 0 and abs(i - prev) > 30:
			invalid = true
		prev = i
		prev_time = now
	refresh -= delta
	if refresh > 0.0:
		return
	refresh = 0.05
	_guide(i)
	if car.race_time < flash_until:
		return
	label.add_theme_color_override("font_color", Color("76dbff"))
	if car.draft > 0.35 and car.forward_speed > 18 and car.nitro < 0.99 and not car.nitro_active and car.wall_time <= 0 and car.car_touch_time <= 0 and car.in_brake < 0.1 and not car.in_handbrake:
		label.text = "HAVA KORİDORU  •  +NİTRO"
	elif timed and car.lap > 0:
		var j := splits.size()
		label.text = "S%d / 3   •   %s" % [j + 1, "İLK TUR" if best[j] <= 0 else "HEDEF %.2f" % best[j]]
	else:
		label.text = ""
	label.visible = not label.text.is_empty()

func finish_lap(t: float) -> void:
	if not timed:
		return
	if not invalid and splits.size() == 2 and t > stamp:
		_split(t)
		var changed := false
		for i in 3:
			if best[i] <= 0.0 or splits[i] < best[i]:
				best[i] = splits[i]
				cfg.set_value(key, str(i), best[i])
				changed = true
		if changed:
			cfg.save(SAVE)
		report = "S1 %.2f    S2 %.2f    S3 %.2f    •    İdeal tur %s" % [splits[0], splits[1], splits[2], GameState.format_time(best[0] + best[1] + best[2])]
	else:
		report = ""
	splits.clear()
	stamp = 0.0
	prev = -1
	prev_time = 0.0
	invalid = false
