class_name Ghost
extends Node3D
## Hayalet araç (3.1.0, zamana karşı): oyuncunun pistteki en iyi turu kaydedilir ve yarı saydam araç olarak oynatılır.
## Kayıt: 20 Hz konum + dönüş; ayrıca pist örneği başına tur zamanı (canlı fark göstergesi için).
## Dosya: user://ghost_<pist>.dat ({t: lap süresi, f: PackedFloat32Array 7'li kareler, idx: PackedFloat32Array})

const RATE := 0.05
const STRIDE := 7

var track: Track
var key := ""
var best_time := 0.0
var best_frames := PackedFloat32Array()
var best_idx := PackedFloat32Array()   # pist örneği -> o noktaya varış süresi (en iyi tur)
var _rec := PackedFloat32Array()
var _rec_idx := PackedFloat32Array()
var _rec_acc := 0.0
var _lap_t := 0.0
var _visual: Node3D
var playing := false

static func path_for(k: String) -> String:
	return "user://ghost_%s.dat" % k

func setup(p_track: Track, p_key: String, body: Dictionary, style: Dictionary) -> void:
	track = p_track
	key = p_key
	_load()
	_visual = Node3D.new()
	_visual.name = "GhostCar"
	add_child(_visual)
	var vis := Node3D.new()
	vis.position.y = -CarVisual.VISUAL_DROP
	_visual.add_child(vis)
	CarVisual.build(vis, Color(0.4, 0.85, 1.0), false, body, style)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.35, 0.85, 1.0, 0.28)
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.7, 1.0)
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	for spec in CarCatalog.wheel_specs(body):
		var w := Node3D.new()
		w.position = Vector3(spec[0] * body["W"], 0.27, spec[1])
		_visual.add_child(w)
		CarVisual.rival_wheel(w, CarCatalog.wheel_r(body), Color.AQUA, 0)
	if DisplayServer.get_name() != "headless":
		_apply_mat(_visual, mat)
	_visual.visible = false
	_reset_rec()

func _apply_mat(n: Node, mat: Material) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).material_override = mat
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if c is Light3D:
			(c as Light3D).visible = false
		_apply_mat(c, mat)

func has_best() -> bool:
	return best_time > 0.0 and best_frames.size() >= STRIDE * 10

func _reset_rec() -> void:
	_rec = PackedFloat32Array()
	_rec_idx = PackedFloat32Array()
	_rec_idx.resize(track.count())
	_rec_idx.fill(-1.0)
	_rec_acc = 0.0
	_lap_t = 0.0

## Her fizik karesinde çağrılır (yalnız tur içindeyken)
func tick(car: RaceCar, delta: float) -> void:
	_lap_t += delta
	_rec_acc += delta
	if _rec_acc >= RATE:
		_rec_acc -= RATE
		var tr := car.global_transform
		var q := tr.basis.get_rotation_quaternion()
		_rec.append_array(PackedFloat32Array([tr.origin.x, tr.origin.y, tr.origin.z, q.x, q.y, q.z, q.w]))
	var i := car.track_idx
	if i >= 0 and i < _rec_idx.size() and _rec_idx[i] < 0.0:
		_rec_idx[i] = _lap_t
	_play(_lap_t)

func _play(t: float) -> void:
	playing = has_best() and t < best_time
	_visual.visible = playing
	if not playing:
		return
	var n := best_frames.size() / STRIDE
	var ft := t / RATE
	var a := clampi(int(ft), 0, n - 1)
	var b := mini(a + 1, n - 1)
	var w := ft - float(a)
	var pa := Vector3(best_frames[a * STRIDE], best_frames[a * STRIDE + 1], best_frames[a * STRIDE + 2])
	var pb := Vector3(best_frames[b * STRIDE], best_frames[b * STRIDE + 1], best_frames[b * STRIDE + 2])
	var qa := Quaternion(best_frames[a * STRIDE + 3], best_frames[a * STRIDE + 4], best_frames[a * STRIDE + 5], best_frames[a * STRIDE + 6])
	var qb := Quaternion(best_frames[b * STRIDE + 3], best_frames[b * STRIDE + 4], best_frames[b * STRIDE + 5], best_frames[b * STRIDE + 6])
	_visual.global_transform = Transform3D(Basis(qa.slerp(qb, clampf(w, 0.0, 1.0)).normalized()), pa.lerp(pb, w))

## Canlı fark: şu anki tur süresi - en iyi turda bu noktaya varış (negatif = daha hızlı). Veri yoksa NAN.
func delta_at(idx: int) -> float:
	if not has_best() or idx < 0 or idx >= best_idx.size() or best_idx[idx] < 0.0 or _lap_t < 1.0:
		return NAN
	return _lap_t - best_idx[idx]

## Tur bitti: daha iyiyse kaydet. Dönüş: hayalet yenildi mi (önceki kayıt varken daha hızlı)
func lap_done(lap_time: float) -> bool:
	var beaten := has_best() and lap_time < best_time
	if (not has_best() or lap_time < best_time) and _rec.size() >= STRIDE * 10:
		best_time = lap_time
		best_frames = _rec
		best_idx = _rec_idx
		_save()
	_reset_rec()
	return beaten

func _load() -> void:
	if not FileAccess.file_exists(path_for(key)):
		return
	var f := FileAccess.open(path_for(key), FileAccess.READ)
	if f == null:
		return
	var d = f.get_var()
	if d is Dictionary and d.has("t") and d.has("f") and d.has("idx"):
		var idx: PackedFloat32Array = d["idx"]
		if idx.size() == track.count():
			best_time = float(d["t"])
			best_frames = d["f"]
			best_idx = idx

func _save() -> void:
	var f := FileAccess.open(path_for(key), FileAccess.WRITE)
	if f:
		f.store_var({"t": best_time, "f": best_frames, "idx": best_idx})
