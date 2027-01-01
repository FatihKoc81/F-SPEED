class_name SkidMarks
extends MultiMeshInstance3D
## Lastik izleri (2. aşama): drift / sert fren / el freninde arka tekerlekler yola koyu iz bırakır.
## Halka tampon: en eski iz yerine yenisi yazılır (sabit maliyet).

var _count := 0
var _next := 0

func _ready() -> void:
	var winter := GameState.is_alpine() or GameState.race_weather() == GameState.WEATHER_SNOW
	var n: int = ([360, 780, 1200, 1600] if winter else [180, 500, 900, 1400])[clampi(GameState.quality, 0, 3)]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = n
	mm.visible_instance_count = 0
	var q := QuadMesh.new()
	q.size = Vector2(0.24, 0.5)
	q.orientation = PlaneMesh.FACE_Y
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.22, 0.34, 0.49, 0.50) if winter else Color(0.0, 0.0, 0.0, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.9
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = m
	mm.mesh = q
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = n > 0

## pos: yol yüzeyindeki nokta, dir: aracın hız yönü
func add_mark(pos: Vector3, dir: Vector3, up: Vector3, boy := 0.5) -> void:
	if not visible or multimesh.instance_count == 0:
		return
	var z := dir.normalized()
	if z.length() < 0.5:
		return
	var x := up.cross(z).normalized()
	# 8.7: iz, son noktadan beri gidilen yol kadar uzun; 300 km/s'te de kesintisiz çizgi
	var b := Basis(x, up, z * (boy * 1.12 / 0.5))
	multimesh.set_instance_transform(_next, Transform3D(b, pos + up * 0.025 - z * boy * 0.5))
	_next = (_next + 1) % multimesh.instance_count
	_count = mini(_count + 1, multimesh.instance_count)
	multimesh.visible_instance_count = _count
