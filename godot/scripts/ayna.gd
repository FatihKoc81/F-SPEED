class_name DikizAynasi
extends Control
## 8.7: dikiz aynası (örnek videolardaki gibi üst ortada). Küçük ayrı görünüm; her karede değil, birkaç karede bir çizilir.
## DÜŞÜK kalitede, zayıf GPU'da ve otomatik akıcılık çözünürlüğü iyice düşürdüğünde kapanır.

const BOYUT := Vector2(470, 112)
var hedef: RaceCar
var _vp: SubViewport
var _kam: Camera3D
var _resim: TextureRect
var _n := 0
var _kapali := 0.0

static func acik() -> bool:
	return GameState.quality >= 1 and not GameState.low_gpu and GameState.ayna

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = BOYUT
	_vp = SubViewport.new()
	_vp.size = Vector2i(470, 112) if GameState.quality >= 2 else Vector2i(352, 84)
	_vp.msaa_3d = Viewport.MSAA_2X if GameState.quality >= 2 else Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.handle_input_locally = false
	_vp.gui_disable_input = true
	_vp.positional_shadow_atlas_size = 0
	add_child(_vp)
	_kam = Camera3D.new()
	_kam.fov = 19.0  # dikey; 4,2:1 ekranda yatay yaklaşık 70 derece
	_kam.near = 0.3
	_kam.far = 260.0 if GameState.quality >= 2 else 180.0
	_vp.add_child(_kam)
	var cerceve := Panel.new()
	cerceve.set_anchors_preset(Control.PRESET_FULL_RECT)
	cerceve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.02, 0.022, 0.028, 0.95)
	st.set_corner_radius_all(20)
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 8
	cerceve.add_theme_stylebox_override("panel", st)
	add_child(cerceve)
	_resim = TextureRect.new()
	_resim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_resim.offset_left = 5
	_resim.offset_top = 5
	_resim.offset_right = -5
	_resim.offset_bottom = -5
	_resim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_resim.stretch_mode = TextureRect.STRETCH_SCALE
	_resim.texture = _vp.get_texture()
	_resim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform vec2 boy = vec2(460.0, 102.0);\nvoid fragment(){\n\tvec2 uv = vec2(1.0 - UV.x, UV.y);\n\tvec3 c = texture(TEXTURE, uv).rgb;\n\tvec2 p = abs(UV - 0.5) * boy - boy * 0.5 + 16.0;\n\tfloat d = length(max(p, vec2(0.0))) - 16.0;\n\tc *= 0.92 + 0.10 * (1.0 - UV.y);\n\tCOLOR = vec4(c, 1.0 - smoothstep(-0.8, 0.8, d));\n}\n"
	sm.shader = sh
	_resim.material = sm
	add_child(_resim)

func bagla(c: RaceCar) -> void:
	hedef = c
	_vp.world_3d = c.get_world_3d()
	_golgesiz(c.get_parent())

## Ayna gölge hesaplamaz: asıl güneş aynadan gizlenir, yerine gölgesiz eşi yalnız aynaya görünür (çizim çağrısı üçte bire iner)
const ASIL := 1 << 18
const ES := 1 << 19
func _golgesiz(sahne: Node) -> void:
	if sahne == null or _kam.cull_mask & ASIL == 0:
		return
	for n in sahne.find_children("*", "DirectionalLight3D", true, false):
		var g := n as DirectionalLight3D
		if not g.shadow_enabled:
			continue
		var es := g.duplicate(0) as DirectionalLight3D
		es.name = "AynaIsigi"
		es.shadow_enabled = false
		es.layers = ES
		g.layers = ASIL
		sahne.add_child(es)
		es.global_transform = g.global_transform
	_kam.cull_mask = 0xFFFFF & ~ASIL
	for k in get_tree().root.find_children("*", "Camera3D", true, false):
		_kamera_ayar(k)
	if not get_tree().node_added.is_connected(_kamera_ayar):
		get_tree().node_added.connect(_kamera_ayar)

func _kamera_ayar(n: Node) -> void:
	if n is Camera3D and n != _kam:
		(n as Camera3D).cull_mask &= ~ES

func _process(delta: float) -> void:
	if hedef == null or not is_instance_valid(hedef) or not hedef.is_inside_tree():
		return
	# telefon zorlanıyorsa (otomatik çözünürlük %70'in altında) ayna 8 saniye dinlenir
	if GameState.adaptive_enabled() and get_viewport().scaling_3d_scale < 0.7:
		_kapali = 8.0
	_kapali = maxf(0.0, _kapali - delta)
	visible = _kapali <= 0.0
	_n += 1
	if not is_visible_in_tree() or _n % (2 if GameState.quality >= 2 else 3) != 0:
		return
	var b := hedef.global_transform.basis.orthonormalized()
	var goz := hedef.global_position + b.y * 1.25 - b.z * 2.6
	_kam.global_transform = Transform3D(Basis.looking_at((-b.z - b.y * 0.045).normalized(), Vector3.UP), goz)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
