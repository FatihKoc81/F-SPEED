class_name ChaseCamera
extends Camera3D
## Takip kamerası: yumuşak konum/bakış, hıza ve nitroya göre görüş açısı, hafif titreşim. 3 mod.

var target: RaceCar
var mode := 0
var _shake := 0.0
var _look := Vector3.ZERO
var _hit := 0.0
var _lift := 0.0
var _rear := 0.0
var _hood := 1.13

func _fit_vehicle() -> void:
	var model := target.get_node_or_null("Visual/" + str(target.car_spec.get("id", "")) + "/Body") as MeshInstance3D
	if model == null:
		return
	var bounds := model.get_aabb()
	_lift = clampf((bounds.end.y - 1.26) * 1.38, 0.0, 1.67)
	_rear = maxf(0.0, -bounds.position.z - 2.38) * 1.55 + _lift * 0.43
	_hood = maxf(1.13, target.cockpit_eye().y + 0.07)


## Çarpışma sarsıntısı (0..1)
func impact(amount: float) -> void:
	_hit = maxf(_hit, clampf(amount, 0.0, 1.0))
const MODES := [
	{"back": 5.85, "up": 2.02, "look_up": 0.72, "fov": 54.0},
	{"back": 9.5, "up": 3.4, "look_up": 1.2, "fov": 62.0},
	{"back": -0.35, "up": 1.12, "look_up": 1.05, "fov": 74.0},
	{"back": 0.0, "up": 0.0, "look_up": 0.0, "fov": 70.0}, # 3: araç içi (sürücü koltuğu)
]
const MODE_NAMES := ["YAKIN", "UZAK", "KAPUT", "ARAÇ İÇİ"]

func _ready() -> void:
	near = 0.08
	far = 1800.0
	fov = 66.0

func cycle_mode() -> void:
	mode = (mode + 1) % MODES.size()
	snap()

func snap() -> void:
	if target == null:
		return
	var m: Dictionary = MODES[mode]
	var b := target.global_transform.basis
	_fit_vehicle()
	global_position = target.global_position - b.z * (float(m["back"]) + _rear) + Vector3.UP * (float(m["up"]) + _lift)
	_fwd = Vector3(b.z.x, 0, b.z.z).normalized()
	_look = target.global_position + b.z * 4.0 + Vector3.UP * (float(m["look_up"]) + 0.53 * _lift)
	look_at(_look, Vector3.UP)

var _fwd := Vector3.FORWARD
## Kask kamerası (SHIFT tarzı): G kuvvetiyle baş hareketi, viraja bakış, yol titreşimi
var _prev_vel := Vector3.ZERO
var _g := Vector3.ZERO
var _look_x := 0.0

func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var m: Dictionary = MODES[mode]
	var b := target.global_transform.basis
	var car_fwd := Vector3(b.z.x, 0, b.z.z).normalized()
	var spd := target.speed
	var acc := (target.linear_velocity - _prev_vel) / maxf(delta, 0.001)
	_prev_vel = target.linear_velocity
	var acc_l := Vector3(acc.dot(b.x), acc.dot(b.y), acc.dot(b.z)).limit_length(60.0)
	_g = _g.lerp(acc_l, clampf(delta * 5.0, 0.0, 1.0))
	_hit = maxf(0.0, _hit - delta * 2.5)
	# Yalnızca yön yumuşatılır; konum araca kilitli kalır (yüksek hızda kamera geride kalmaz)
	if _fwd.dot(car_fwd) < -0.2 or _fwd.length() < 0.5:
		_fwd = car_fwd
	# 4.1: kayarken kamera gidiş yönüne döner, araba yan açıyla görünür
	var aim := car_fwd
	var hv := Vector3(target.linear_velocity.x, 0, target.linear_velocity.z)
	if mode < 2 and spd > 8.0 and hv.normalized().dot(car_fwd) > 0.3:
		aim = car_fwd.slerp(hv.normalized(), 0.92 * smoothstep(0.035, 0.2, absf(atan2(target.lateral_speed, maxf(1.0, target.forward_speed))))).normalized()
	_fwd = _fwd.slerp(aim, 1.0 - exp(-delta * 7.8)).normalized()
	var back: float = float(m["back"]) + clampf(spd / 70.0, 0.0, 1.0) * (0.9 if mode < 2 else 0.0)
	var up: float = m["up"]
	var look_up: float = m["look_up"]
	if mode < 2:
		back += _rear
		up += _lift
		look_up += 0.53 * _lift
	if mode == 3:
		var eye := target.cockpit_eye()
		# Baş, ivmenin tersine kayar: frende öne, gazda geriye, virajda dışa (yerel +X = aracın solu)
		var head := Vector3(clampf(-_g.x * 0.004, -0.07, 0.07), clampf(-_g.y * 0.002, -0.03, 0.03), clampf(-_g.z * 0.004, -0.08, 0.06))
		var rumble := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * (clampf(spd / 80.0, 0.0, 1.0) * 0.004 + _hit * 0.05 + (0.006 if target.nitro_active else 0.0))
		_look_x = lerpf(_look_x, target.steer_angle * 9.0, clampf(delta * 4.0, 0.0, 1.0))
		global_position = target.to_global(eye + head + rumble)
		_look = target.to_global(eye + Vector3(_look_x, -0.05 - clampf(-_g.z * 0.01, -0.3, 0.3), 12.0))
		var roll := clampf(_g.x * 0.003, -0.07, 0.07)
		look_at(_look, b.y.rotated(b.z.normalized(), roll))
		fov = lerpf(fov, 70.0 + clampf(spd / 75.0, 0.0, 1.0) * 6.0, clampf(delta * 3.0, 0.0, 1.0))
		return
	if mode == 2:
		global_position = target.global_position + b.z * (1.13 + _rear * 0.17) + b.y * _hood
		_look = target.global_position + b.z * 20.0 + b.y * (_hood - 0.75)
	else:
		var desired: Vector3 = target.global_position - _fwd * back + Vector3.UP * up
		global_position = (global_position + target.linear_velocity * delta).lerp(desired, 1.0 - exp(-delta * 16.0))
		global_position.y = maxf(global_position.y, target.global_position.y + 0.9)
		_look = target.global_position + _fwd * (4.0 + spd * 0.05) + Vector3.UP * look_up
	_shake = lerpf(_shake, (0.05 if target.nitro_active else 0.0) + clampf((spd - 50.0) / 500.0, 0.0, 0.02), delta * 4.0)
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * (_shake + _hit * 0.35)
	if global_position.distance_squared_to(_look) > 0.01:
		look_at(_look + jitter, Vector3.UP)
	var target_fov: float = float(m["fov"]) + clampf(spd / 75.0, 0.0, 1.0) * (8.0 if mode == 0 else 14.0) + (8.0 if target.nitro_active else 0.0)
	fov = lerpf(fov, target_fov, clampf(delta * 3.0, 0.0, 1.0))
