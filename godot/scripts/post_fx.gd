class_name PostFX
extends CanvasLayer
## Tam ekran efekt katmanı (HUD'un altında): hız bulanıklığı, nitro renk kayması ve hız çizgileri, çarpışma parlaması.

var target: RaceCar
var _mat: ShaderMaterial
var _flash := 0.0
var _t := 0.0

func _ready() -> void:
	layer = 1
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/post_fx.gdshader")
	var smp: int = [0, 4, 6, 8][clampi(GameState.quality, 0, 3)]
	_mat.set_shader_parameter("samples", smp)
	rect.material = _mat
	add_child(rect)
	visible = GameState.quality > 0

func impact(amount: float) -> void:
	_flash = maxf(_flash, clampf(amount, 0.0, 1.0))

func _process(delta: float) -> void:
	if not visible or target == null or not is_instance_valid(target):
		return
	_t += delta
	var spd := target.speed
	var nitro := 1.0 if target.nitro_active else 0.0
	_flash = maxf(0.0, _flash - delta * 3.5)
	_mat.set_shader_parameter("blur", clampf((spd - 25.0) / 55.0, 0.0, 1.0) * 0.8 + nitro * 0.5)
	_mat.set_shader_parameter("aberr", nitro * (1.0 if GameState.quality >= 2 else 0.0))
	_mat.set_shader_parameter("lines", maxf(nitro, clampf((spd - 62.0) / 20.0, 0.0, 1.0) * 0.6))
	_mat.set_shader_parameter("flash", _flash)
	_mat.set_shader_parameter("time_s", _t)
