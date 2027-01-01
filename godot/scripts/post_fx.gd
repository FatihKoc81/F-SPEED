class_name PostFX
extends CanvasLayer
## Tam ekran efekt katmanı (HUD'un altında): 8.6 hareket bulanıklığı (yön ve derinlik kestirimli, oyuncu aracı net),
## nitro renk kayması, hız çizgileri, çarpışma parlaması.

var target: RaceCar
var _mat: ShaderMaterial
var _flash := 0.0
var _t := 0.0
var _onceki := Basis.IDENTITY
var _donme := Vector2.ZERO

# Standalone SceneTree capture tools can preload this class before autoload symbol
# analysis; resolve the real singleton only when on the tree.
func _quality() -> int:
	var state := get_node_or_null("/root/GameState")
	return int(state.get("quality")) if state else 0

func _ready() -> void:
	layer = 1
	process_priority = 100 # kameradan sonra
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/post_fx.gdshader")
	var smp: int = [0, 4, 6, 7][clampi(_quality(), 0, 3)]
	if target and target.track and (target.track.is_coast() or target.track.is_alpine()):
		smp = 0  # avoid low-sample moiré on wire, spray and palm edges
		_mat.set_shader_parameter("vignette",.16)
	_mat.set_shader_parameter("samples", smp)
	rect.material = _mat
	add_child(rect)
	visible = _quality() > 0

func impact(amount: float) -> void:
	_flash = maxf(_flash, clampf(amount, 0.0, 1.0))

func _process(delta: float) -> void:
	if not visible or target == null or not is_instance_valid(target):
		return
	_t += delta
	var nitro := 1.0 if target.nitro_active else 0.0
	_flash = maxf(0.0, _flash - delta * 3.5)
	_mat.set_shader_parameter("aberr", nitro * (1.0 if _quality() >= 2 else 0.0))
	_mat.set_shader_parameter("lines", maxf(nitro * 0.8, clampf((target.speed - 70.0) / 25.0, 0.0, 1.0) * 0.4))
	_mat.set_shader_parameter("flash", _flash)
	_mat.set_shader_parameter("time_s", _t)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var vs := get_viewport().get_visible_rect().size
	var oran := vs.x / maxf(vs.y, 1.0)
	var odak := 0.5 / tan(deg_to_rad(cam.fov) * 0.5)
	var ct := cam.global_transform
	var vel := target.linear_velocity
	var spd := vel.length()
	# Pozlama 1/70 sn: kare hızı değişse de bulanıklık aynı kalır
	var ileri := maxf(vel.dot(-ct.basis.z), 0.0)
	if target.track and target.track.is_coast():
		ileri *= 0.22
	_mat.set_shader_parameter("blur", ileri * (0.0145 + 0.005 * nitro) * clampf((spd - 8.0) / 20.0, 0.0, 1.0))
	var foe := Vector2(0.5, 0.46)
	if spd > 6.0:
		var yer := ct.basis.inverse() * vel
		if yer.z < -1.0:
			foe = Vector2(0.5 + yer.x / -yer.z * odak / oran, 0.5 - yer.y / -yer.z * odak)
	_mat.set_shader_parameter("kacis", foe.clamp(Vector2(0.1, 0.1), Vector2(0.9, 0.9)))
	# Kamera dönüşü: bir önceki kareye göre açı / süre × pozlama
	var dd := (_onceki.inverse() * ct.basis).get_euler()
	_onceki = ct.basis
	var don := Vector2(-dd.y * odak / oran, -dd.x * odak) / maxf(delta, 0.004) * 0.0145
	if don.length() > 0.2:
		don = Vector2.ZERO # kamera sıçradı
	_donme = _donme.lerp(don, clampf(delta * 14.0, 0.0, 1.0))
	_mat.set_shader_parameter("donme", _donme)
	_mat.set_shader_parameter("oran", oran)
	_mat.set_shader_parameter("odak", odak)
	_mat.set_shader_parameter("goz", clampf(ct.origin.y - target.global_position.y + 0.35, 0.8, 4.0))
	# Oyuncu aracının ekrandaki kutusu
	var a := Vector4(0.5, 0.7, 0.0, 0.0)
	var mod: int = cam.get("mode") if cam is ChaseCamera else 0
	if mod < 2:
		var lo := Vector2(9, 9)
		var hi := Vector2(-9, -9)
		var bd: Dictionary = target.car_spec.get("body", {})
		var hx: float = 0.98 * float(bd.get("W", 1.0))
		var hz: float = 2.3 * float(bd.get("L", 1.0))
		var ust: float = 1.18 * maxf(float(bd.get("H", 1.0)), 0.95)
		for i in 8:
			var p := target.global_transform * Vector3(hx if i & 1 else -hx, ust if i & 2 else -0.3, hz if i & 4 else -hz)
			if cam.is_position_behind(p):
				continue
			var q := cam.unproject_position(p) / vs
			lo = lo.min(q)
			hi = hi.max(q)
		if hi.x > lo.x:
			var c := (lo + hi) * 0.5
			var h := (hi - lo) * 0.5
			a = Vector4(c.x, c.y, h.x, h.y)
	elif mod == 2:
		# Mask the hood's broad lower silhouette without blurring sponsor numbers.
		a = Vector4(0.5, 1.01, 0.62, 0.30)
		_mat.set_shader_parameter("lines", 0.0)
		_mat.set_shader_parameter("aberr", 0.0)
	_mat.set_shader_parameter("arac", a)
