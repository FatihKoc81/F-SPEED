class_name FX
extends RefCounted
## 3.0 görsel efekt yardımcıları (PS5 tarzı sunum): gökyüzü, yumuşak parçacık dokusu, ıslak yol ışık yansımaları,
## far hüzmeleri. Hepsi kodla üretilir, dosya gerekmez.

const TOD_NIGHT := 0
const TOD_DUSK := 1

static var _soft: Texture2D
static var _mist: Texture2D
static var _clouds: Texture2D
static var _beam_mesh: CylinderMesh
static var _beam_mat: ShaderMaterial
static var _streak_mesh: QuadMesh

## Yumuşak yuvarlak parçacık dokusu (duman, su sisi, alev)
static func soft_texture() -> Texture2D:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.4, Color(1, 1, 1, 0.6))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_soft = t
	return _soft

## 8.4.2 (sahip 2026-12-19: "arka tekerler büyük görünüyor bazen, arabadan bile büyük"): yağmur su sisi ve lastik
## dumanı için kenarı tam saydam, merkezden yumuşakça sönen sis lekesi (telefonda kare ya da disk gibi görünmez).
static func mist_texture() -> Texture2D:
	if _mist == null:
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5)
				var a := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a * a))
		img.generate_mipmaps()
		_mist = ImageTexture.create_from_image(img)
	return _mist

static func _cloud_texture() -> Texture2D:
	if _clouds == null:
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.008
		fn.fractal_octaves = 5
		fn.seed = 2026
		# Eşzamanlı üretim: yansıma haritası bulutlu hesaplansın
		var img := fn.get_seamless_image(512, 512)
		img.generate_mipmaps()
		_clouds = ImageTexture.create_from_image(img)
	return _clouds

## Gökyüzü malzemesi: gece (ay, yıldız, şehir parıltısı) ya da gün batımı (alçak güneş, turuncu ufuk)
static func sky_material(tod: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sky.gdshader")
	m.set_shader_parameter("cloud_tex", _cloud_texture())
	if tod == TOD_DUSK:
		m.set_shader_parameter("top_color", Color(0.07, 0.11, 0.28))
		m.set_shader_parameter("mid_color", Color(0.32, 0.22, 0.42))
		m.set_shader_parameter("horizon_color", Color(1.0, 0.48, 0.22))
		m.set_shader_parameter("glow_color", Color(1.0, 0.42, 0.18))
		m.set_shader_parameter("glow_energy", 0.4)
		m.set_shader_parameter("ground_color", Color(0.05, 0.04, 0.06))
		m.set_shader_parameter("sun_dir", sun_direction(tod))
		m.set_shader_parameter("sun_color", Color(1.0, 0.62, 0.3))
		m.set_shader_parameter("sun_size", 0.035)
		m.set_shader_parameter("sun_energy", 16.0)
		m.set_shader_parameter("halo", 1.3)
		m.set_shader_parameter("stars", 0.0)
		m.set_shader_parameter("clouds", 0.75)
		m.set_shader_parameter("cloud_color", Color(0.42, 0.24, 0.34))
	else:
		m.set_shader_parameter("sun_dir", sun_direction(tod))
	return m

## Ay/güneşin gökteki yönü (sahneden ışığa doğru). Başlangıç düzlüğünden (-Z yönü) görünür.
static func sun_direction(tod: int) -> Vector3:
	if tod == TOD_DUSK:
		return Vector3(-0.42, 0.075, -0.9).normalized()
	return Vector3(0.34, 0.3, -0.89).normalized()

## Islak asfalt ışık yansıması malzemesi (light_streak.gdshader)
static func streak_material(color: Color, wet: float, length_scale := 1.0, width := 1.1, intensity := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/light_streak.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("wet", wet)
	m.set_shader_parameter("length_scale", length_scale)
	m.set_shader_parameter("width", width)
	m.set_shader_parameter("intensity", intensity)
	return m

static func streak_mesh() -> QuadMesh:
	if _streak_mesh == null:
		_streak_mesh = QuadMesh.new()
		_streak_mesh.size = Vector2(1, 1)
		# Köşeleri gölgelendirici dünya uzayında yeniden kurar: görünürlük kutusunu büyük tut
		_streak_mesh.custom_aabb = AABB(Vector3(-60, -12, -60), Vector3(120, 24, 120))
	return _streak_mesh

## Far hüzmesi: dar ucu farda, geniş ucu ileride; kapaksız koni
static func beam_mesh() -> CylinderMesh:
	if _beam_mesh == null:
		_beam_mesh = CylinderMesh.new()
		_beam_mesh.top_radius = 0.07
		_beam_mesh.bottom_radius = 2.3
		_beam_mesh.height = 15.0
		_beam_mesh.radial_segments = 14
		_beam_mesh.rings = 1
		_beam_mesh.cap_top = false
		_beam_mesh.cap_bottom = false
	return _beam_mesh

static func beam_material() -> ShaderMaterial:
	if _beam_mat == null:
		_beam_mat = ShaderMaterial.new()
		_beam_mat.shader = load("res://shaders/light_beam.gdshader")
		_beam_mat.set_shader_parameter("intensity", 0.16)
	return _beam_mat

## Bir aracın farlarına hüzme, far/stop lambalarına ıslak yol yansıması ekler (root: araç gövde kökü, ölçeklenmiş)
static func add_car_lights(car: Node3D, root: Node3D, wet: float, beams: bool) -> void:
	if beams:
		for sx: float in [-0.6, 0.6]:
			var b := MeshInstance3D.new()
			b.mesh = beam_mesh()
			b.material_override = beam_material()
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Silindirin +Y ucu (dar) fara, gövde boyunca öne (+Z) uzanır; hafif aşağı bakar
			b.rotation = Vector3(deg_to_rad(-90.0 + 3.5), 0, 0)
			b.position = Vector3(sx, 0.46, 2.2) + Vector3(0, -sin(deg_to_rad(3.5)) * 7.5, cos(deg_to_rad(3.5)) * 7.5)
			root.add_child(b)
	var head := streak_material(Color(0.8, 0.88, 1.0), wet, 3.5, 0.75, 0.55)
	var tail := streak_material(Color(1.0, 0.06, 0.05), wet, 4.5, 0.7, 0.85)
	for p: Array in [[Vector3(0.6, 0.47, 2.25), head], [Vector3(-0.6, 0.47, 2.25), head], [Vector3(0.68, 0.6, -2.3), tail], [Vector3(-0.68, 0.6, -2.3), tail]]:
		var s := MeshInstance3D.new()
		s.mesh = streak_mesh()
		s.material_override = p[1]
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.position = p[0]
		root.add_child(s)


## 8.6: garaj ve araç resimleri için stüdyo yansıması (karanlık oda, tavanda ve yanlarda ışık kutuları)
static var _studyo: Sky
static var _studyo_doku: ImageTexture
## Vernikte görünen garaj: tavanda iki uzun ışık, duvardaki dik ışık çizgileri ve ufuk çizgisi, yumuşak kenarlı
static func studyo_doku() -> ImageTexture:
	if _studyo_doku != null:
		return _studyo_doku
	# 8.10: aralar daha koyu, ışıklar daha dar ve parlak: kaputta sütlü gri leke yerine boydan boya ince ışık çizgileri akar
	var im := Image.create(1024, 512, false, Image.FORMAT_RGBAH)
	im.fill(Color(0.008, 0.012, 0.022))
	im.fill_rect(Rect2i(0, 262, 1024, 250), Color(0.006, 0.008, 0.013))
	for i in 70:  # duvarın alt yarısında ufka doğru hafif mavi aydınlık
		im.fill_rect(Rect2i(0, 190 + i, 1024, 1), Color(0.030, 0.062, 0.125) * pow(i / 70.0, 2.0) * 1.5)
	for k: Array in [[40, 66, 360, 20, 17.0], [548, 66, 360, 20, 16.0], [150, 30, 720, 9, 9.0], [0, 246, 1024, 8, 3.4], [0, 257, 1024, 18, 0.12]]:
		for i in k[3]:
			var g := sin(PI * (i + 0.5) / k[3])
			im.fill_rect(Rect2i(k[0], k[1] + i, k[2], 1), Color(0.92, 1.0, 1.10) * (k[4] * minf(1.0, g * 1.5)))
	for n in 8:
		var x := 52 + n * 128
		for j in 120:
			var g2 := 2.0 * pow(j / 120.0, 1.7)
			im.fill_rect(Rect2i(x, 136 + j, 6, 1), Color(0.72, 0.90, 1.15) * g2)
	im.generate_mipmaps()
	_studyo_doku = ImageTexture.create_from_image(im)
	return _studyo_doku

static func studyo_gok() -> Sky:
	if _studyo != null:
		return _studyo
	# 8.9: keskin kenarlı uzun ışık kutuları (tavanda iki uzun şerit, yanlarda dik paneller) ve ufukta ince çizgi: vernikte
	# araç boyunca akan parlak yansıma; aralar koyu kalır ki boya düz ve mat görünmesin
	var im := Image.create(1024, 512, false, Image.FORMAT_RGBF)
	im.fill(Color(0.020, 0.024, 0.034))
	im.fill_rect(Rect2i(0, 292, 1024, 220), Color(0.010, 0.011, 0.014))
	for k: Array in [[40, 66, 350, 26, 17.0], [548, 66, 350, 26, 15.0], [150, 24, 720, 14, 11.0], [424, 128, 44, 142, 7.5], [930, 128, 52, 150, 8.5],
			[180, 172, 190, 13, 6.5], [640, 180, 190, 12, 5.5], [0, 268, 1024, 5, 2.6], [20, 150, 26, 110, 5.0], [500, 200, 90, 8, 5.0]]:
		im.fill_rect(Rect2i(k[0], k[1], k[2], k[3]), Color(k[4] * 0.97, k[4] * 1.0, k[4] * 1.06))
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = ImageTexture.create_from_image(im)
	_studyo = Sky.new()
	_studyo.sky_material = pm
	_studyo.radiance_size = Sky.RADIANCE_SIZE_256
	return _studyo
