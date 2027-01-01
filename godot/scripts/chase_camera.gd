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
	# 8.6: örnek videolardan ölçüldü (araç ekran genişliğinin ~%24'ü, ufuk %45): dar açı + biraz geriden = çevre büyük durur
	{"back": 6.2, "up": 1.78, "look_up": 0.98, "fov": 52.0}, # 4.1: alçak, yakın (araba ekranın alt ortasında büyük)
	{"back": 8.8, "up": 2.75, "look_up": 1.15, "fov": 52.0},
	{"back": 0.0, "up": 0.0, "look_up": 0.0, "fov": 66.0},
	{"back": 0.0, "up": 0.0, "look_up": 0.0, "fov": 70.0}, # 3: araç içi (sürücü koltuğu)
]
const MODE_NAMES := ["YAKIN", "UZAK", "KAPUT", "ARAÇ İÇİ"]

func _ready() -> void:
	near = 0.12
	far = 2600.0
	_gur.frequency = 0.05
	fov = 66.0

## 8.8: yüksek araçta kamera biraz yukarı ve geri; önündeki yol kapanmasın (düşünce F-SPEED Chroma'dan)
func _boy_payi() -> float:
	return clampf(float((target.car_spec.get("body", {}) as Dictionary).get("H", 1.0)) - 1.12, 0.0, 0.7) if mode < 2 else 0.0

func cycle_mode() -> void:
	mode = (mode + 1) % MODES.size()
	snap()

func snap() -> void:
	if target == null:
		return
	var m: Dictionary = MODES[mode]
	var b := target.global_transform.basis
	if mode == 2:
		_set_hood(0.0, b, target.speed, Vector3.ZERO)
		_fwd = b.z.normalized()
		return
	var pay := _boy_payi()
	global_position = target.global_position - b.z * (float(m["back"]) + pay * 1.3) + Vector3.UP * (float(m["up"]) + pay * 1.1)
	_fwd = Vector3(b.z.x, 0, b.z.z).normalized()
	_look = target.global_position + b.z * 4.0 + Vector3.UP * (float(m["look_up"]) + pay * 0.6)
	look_at(_look, Vector3.UP)

var _fwd := Vector3.FORWARD
## Kask kamerası (SHIFT tarzı): G kuvvetiyle baş hareketi, viraja bakış, yol titreşimi
var _prev_vel := Vector3.ZERO
var _g := Vector3.ZERO
var _look_x := 0.0
var _gecik := 0.0
var _yat := 0.0
var _sn := 0.0
var _gur := FastNoiseLite.new()

func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var m: Dictionary = MODES[mode]
	var b := target.global_transform.basis
	var car_fwd := Vector3(b.z.x, b.z.y * (0.85 if target.track and target.track.is_world() else 0.0), b.z.z).normalized()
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
	var hv := Vector3(target.linear_velocity.x, car_fwd.y * spd, target.linear_velocity.z)
	if mode < 2 and spd > 8.0 and hv.normalized().dot(car_fwd) > 0.3:
		# 8.7: kayışta kamera aracın gittiği yöne bakar, araba yan döner (örnek otoyol videosu); toplanınca yumuşakça arkaya geçer
		var kay := smoothstep(0.045, 0.27, absf(target.slip_angle))
		aim = car_fwd.slerp(hv.normalized(), minf(0.74 * kay, 0.36 / maxf(absf(target.slip_angle), 0.01))).normalized()
	_fwd = _fwd.slerp(aim, clampf(delta * 7.0, 0.0, 1.0)).normalized()
	var h01 := clampf(spd / 78.0, 0.0, 1.0)
	# 8.6: gazda araç öne atılır, frende kameraya yaklaşır; hız arttıkça açı genişler ama araç boyu aynı kalır
	_gecik = lerpf(_gecik, clampf(_g.z * 0.05, -0.75, 0.5) + (0.35 if target.nitro_active else 0.0), clampf(delta * 4.0, 0.0, 1.0))
	var back: float = float(m["back"]) - h01 * 0.55 + (_gecik if mode < 2 else 0.0)
	var pay := _boy_payi()
	back += pay * 1.3
	var up: float = float(m["up"]) + pay * 1.1
	var look_up: float = float(m["look_up"]) + pay * 0.6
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
		_set_hood(delta, b, spd, _g)
		return
	else:
		var desired: Vector3 = target.global_position - _fwd * back + Vector3.UP * up
		global_position = global_position.lerp(desired, clampf(delta * 18.0, 0.0, 1.0))
		global_position.y = maxf(global_position.y, target.global_position.y + 0.9)
		_look = target.global_position + _fwd * (4.0 + spd * 0.05) + Vector3.UP * look_up
	# Sarsıntı: beyaz gürültü yerine süzülmüş yol titreşimi; bordürde ve çimde belirgin
	_sn += delta * (9.0 + spd * 0.35)
	var hedef_s := 0.0025 + 0.010 * h01 * h01 + (0.018 if target.nitro_active else 0.0) + target.sarsinti * 0.055
	_shake = lerpf(_shake, hedef_s, clampf(delta * 7.0, 0.0, 1.0))
	var jitter := Vector3(_gur.get_noise_1d(_sn * 7.0), _gur.get_noise_1d(500.0 + _sn * 9.0) * 1.3, 0) * _shake * 2.2 + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _hit * 0.35
	var don := clampf(_g.x * 0.0026, -0.045, 0.045)
	_yat = lerpf(_yat, don, clampf(delta * 4.5, 0.0, 1.0))
	if global_position.distance_squared_to(_look) > 0.01:
		global_position += b.y * jitter.y * 0.5
		look_at(_look + jitter * 3.0, Vector3.UP.rotated((_look - global_position).normalized(), _yat if mode < 3 else 0.0))
	var target_fov: float = float(m["fov"]) + h01 * 11.0 + (6.0 if target.nitro_active else 0.0)
	fov = lerpf(fov, target_fov, clampf(delta * 3.0, 0.0, 1.0))

## A hood-fixed view keeps the actual paint near the lower frame, avoids speed-dependent camera drift.
func _set_hood(delta: float, b: Basis, spd: float, accel: Vector3) -> void:
	var eye := target.hood_eye()
	_sn += delta * (12.0 + spd * 0.41)
	var speed01 := clampf(spd / 80.0, 0.0, 1.0)
	var shake := 0.004 + speed01 * speed01 * 0.017 + target.sarsinti * 0.029 + _hit * 0.038
	var motion := Vector3(_gur.get_noise_1d(_sn * 8.0), _gur.get_noise_1d(71.0 + _sn * 10.0), 0) * shake
	global_position = target.to_global(eye + motion)
	# Aimed slightly down relative to the chassis: the road crest follows the car naturally.
	_look = target.to_global(eye + Vector3(clampf(-accel.x * 0.012, -0.18, 0.18), -1.14, 18.0))
	look_at(_look, b.y.rotated(b.z.normalized(), clampf(accel.x * 0.0018, -0.026, 0.026)))
	var wanted := 66.0 + speed01 * 10.0 + (2.0 if target.nitro_active else 0.0)
	fov = wanted if delta <= 0.0 else lerpf(fov, wanted, 1.0 - exp(-delta * 5.0))
