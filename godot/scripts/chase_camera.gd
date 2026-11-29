class_name ChaseCamera
extends Camera3D
## Takip kamerası: yumuşak konum/bakış, hıza ve nitroya göre görüş açısı, hafif titreşim. 3 mod.

var target: RaceCar
var mode := 0
var _shake := 0.0
var _look := Vector3.ZERO
var _hit := 0.0

## Çarpışma sarsıntısı (0..1)
func impact(amount: float) -> void:
	_hit = maxf(_hit, clampf(amount, 0.0, 1.0))
const MODES := [
	{"back": 6.6, "up": 2.85, "look_up": 0.25, "fov": 66.0},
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
	global_position = target.global_position - b.z * float(m["back"]) + Vector3.UP * float(m["up"])
	_fwd = Vector3(b.z.x, 0, b.z.z).normalized()
	_look = target.global_position + b.z * 4.0 + Vector3.UP * float(m["look_up"])
	look_at(_look, Vector3.UP)

var _fwd := Vector3.FORWARD

func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var m: Dictionary = MODES[mode]
	var b := target.global_transform.basis
	var car_fwd := Vector3(b.z.x, 0, b.z.z).normalized()
	var spd := target.speed
	# Yalnızca yön yumuşatılır; konum araca kilitli kalır (yüksek hızda kamera geride kalmaz)
	if _fwd.dot(car_fwd) < -0.2 or _fwd.length() < 0.5:
		_fwd = car_fwd
	_fwd = _fwd.slerp(car_fwd, clampf(delta * 6.0, 0.0, 1.0)).normalized()
	var back: float = float(m["back"]) + clampf(spd / 70.0, 0.0, 1.0) * (0.9 if mode < 2 else 0.0)
	var up: float = m["up"]
	var look_up: float = m["look_up"]
	if mode == 3:
		var eye := target.cockpit_eye()
		global_position = target.to_global(eye)
		_look = target.to_global(eye + Vector3(0, -0.05, 12.0))
		look_at(_look, target.global_transform.basis.y)
		fov = lerpf(fov, 70.0 + clampf(spd / 75.0, 0.0, 1.0) * 6.0, clampf(delta * 3.0, 0.0, 1.0))
		return
	if mode == 2:
		global_position = target.global_position - b.z * back + b.y * up
		_look = target.global_position + b.z * 20.0 + b.y * 0.9
	else:
		var desired: Vector3 = target.global_position - _fwd * back + Vector3.UP * up
		global_position = global_position.lerp(desired, clampf(delta * 18.0, 0.0, 1.0))
		global_position.y = maxf(global_position.y, target.global_position.y + 0.9)
		_look = target.global_position + _fwd * (4.0 + spd * 0.05) + Vector3.UP * look_up
	_shake = lerpf(_shake, (0.05 if target.nitro_active else 0.0) + clampf((spd - 50.0) / 500.0, 0.0, 0.02), delta * 4.0)
	_hit = maxf(0.0, _hit - delta * 2.5)
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * (_shake + _hit * 0.35)
	if global_position.distance_squared_to(_look) > 0.01:
		look_at(_look + jitter, Vector3.UP)
	var target_fov: float = float(m["fov"]) + clampf(spd / 75.0, 0.0, 1.0) * 14.0 + (8.0 if target.nitro_active else 0.0)
	fov = lerpf(fov, target_fov, clampf(delta * 3.0, 0.0, 1.0))
