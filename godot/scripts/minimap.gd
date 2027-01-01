class_name Minimap
extends Control
## Pist haritası: pist çizgisi, başlangıç noktası, araç noktaları (oyuncu turuncu ok).

var track: Track
var cars: Array = []
var player: RaceCar
var _poly := PackedVector2Array()
var _min := Vector2.ZERO
var _scale := 1.0
var _off := Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(300, 300)
	resized.connect(_rebuild)

func set_track(t: Track) -> void:
	track = t
	_rebuild()

func _rebuild() -> void:
	if track == null:
		return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in track.points:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	var ext := hi - lo
	var pad := 26.0
	_scale = minf((size.x - pad * 2) / ext.x, (size.y - pad * 2) / ext.y)
	_min = lo
	_off = Vector2(pad, pad) + (Vector2(size.x - pad * 2, size.y - pad * 2) - ext * _scale) * 0.5
	_poly = PackedVector2Array()
	var end := track.sprint_end if track.sprint_end >= 0 else track.count()
	for i in range(0, end, 4):
		_poly.append(_map(track.points[i]))
	_poly.append(_map(track.points[end]) if track.sprint_end >= 0 else _poly[0])

func _map(p: Vector3) -> Vector2:
	return _off + (Vector2(p.x, p.z) - _min) * _scale

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	if track == null or _poly.size() < 2:
		return
	if track.is_coast() or track.is_alpine():
		draw_polyline(_poly, Color(0.01,0.03,0.06,.87), 13.0, true)
		if track.sprint_end >= 0:
			draw_circle(_poly[-1],11.,Color("#ff5e36"))
			draw_circle(_poly[-1],6.,Color.WHITE)
	else:
		draw_polyline(_poly, Color(1, 1, 1, 0.16), 14.0, true)
	draw_polyline(_poly, Color(0.85, 0.9, 1.0, 0.85), 4.0, true)
	if track.is_alpine():
		var lake := PackedVector2Array()
		for i in range(track.ice_start, track.ice_end, 4):
			lake.append(_map(track.points[i]))
		draw_polyline(lake, Color(.18,.86,1.), 5.5, true)
	var s := _map(track.points[0])
	draw_circle(s, 7, Color(1, 1, 1))
	for c in cars:
		if not is_instance_valid(c) or c == player or (track.sprint_end >= 0 and c.is_finished):
			continue
		draw_circle(_map(c.global_position), 5 if track.is_coast() or track.is_alpine() else 8, Color(0.2, 0.85, 1.0))
	if player and is_instance_valid(player):
		var p := _map(player.global_position)
		var f := player.global_transform.basis.z
		var d := Vector2(f.x, f.z).normalized()
		var n := Vector2(-d.y, d.x)
		draw_colored_polygon(PackedVector2Array([p + d * 15, p - d * 9 + n * 9, p - d * 4, p - d * 9 - n * 9]), Color(1.0, 0.42, 0.12))
