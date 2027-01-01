class_name RaceCar
extends VehicleBody3D
## Oyuncu ve yapay zekâ için ortak araç: VehicleBody3D fiziği + arcade yardımları (yanal tutuş, downforce,
## hıza göre direksiyon), nitro, drift, yarış ilerleme takibi ve otomatik kurtarma.

signal lap_completed(car: RaceCar, lap_time: float)
signal finished(car: RaceCar)
## Manuel vites değişimi (perfect: devir kırmızı bölgeye yakınken yukarı vites)
signal gear_shifted(up: bool, perfect: bool)

const WHEEL_RADIUS := 0.35
const TOP_SPEED := 72.0      # m/s ≈ 260 km/h
const NITRO_TOP := 84.0      # m/s ≈ 300 km/h
const ENGINE_FORCE := 6800.0
const NITRO_FORCE := 3800.0
const BRAKE_FORCE := 32.0
const BRAKE_ASSIST_G := 0.55
var _brake_assist := 0.0
const GEAR_SPEEDS := [0.0, 14.0, 25.0, 36.0, 48.0, 61.0, 999.0]
## 4.0 gerçekçi aktarma (sahip 2026-12-12: "gaza basar basmaz 300 yapıyor, yavaş yavaş hızlansın"):
## itiş = min(lastik tutuşu, motor gücü / hız) × tork eğrisi; vites geçişinde kısa güç kesintisi;
## direnç = hava (k·v², k son hızdan hesaplanır) + yuvarlanma. Varsayılan alan sönümü kapalı.
const GEAR_FRACS := [0.0, 0.24, 0.39, 0.53, 0.67, 0.83]
const CRR := 0.014
const SHIFT_TIME := 0.24

@export var is_ai := false
@export var driver_name := "SEN"
@export var paint := Color("#d4141f")
@export var ai_skill := 0.92
## 7.6 (sahip 2026-12-16: "rakip oyuncular çok yavaş"): rakip yarışçı oyuncuyu referans alır; geride kalınca hızlanır,
## çok önde kaçınca hafifçe yavaşlar (lastik bant). ai_rubber = güç (zorluğa göre), ai_boost = motor gücü çarpanı.
var rubber_ref: Node3D = null
var ai_rubber := 1.0
var ai_boost := 1.0
signal sprint_completed(car: RaceCar)
var sprint_checkpoint := 0
# First crossing time per 2.05 m route sample, with a distinct slot per lap.
# At most 39 kB per car in a five-lap race, never allocated in free roam.
var coast_times := PackedFloat32Array()
@export var lane := 0.0

var track: Track
## 3. aşama: "racer" (yarışçı), "traffic" (sivil trafik), "police" (polis)
var role := "racer"
var chase_target: RaceCar
var _siren_t := 0.0
var _siren_lights: Array[OmniLight3D] = []
var _siren_mats: Array[StandardMaterial3D] = []
## Katalog aracı (garaj) ve son değerler
var car_spec: Dictionary = {}
var car_style: Dictionary = {}
var top_speed := TOP_SPEED
var nitro_top := NITRO_TOP
var engine_force_max := ENGINE_FORCE
var nitro_force := NITRO_FORCE
var aero := 1.0
var power_w := 250000.0
var drag_k := 0.4
var a_grip := 8.6
var nitro_mult := 1.5
var gear_speeds: Array = GEAR_SPEEDS.duplicate()
var _shift_t := 0.0
var _last_gear := 1
var nitro_tank := 1.0
var grip_mult := 1.0
var steer_mult := 1.0
# Girdi (-1..1)
var in_throttle := 0.0
var in_brake := 0.0
var brake_mult := 1.0
var susp_mult := 1.0
var in_steer := 0.0
var in_nitro := false
var in_handbrake := false
var autopilot := false
## SHIFT (2.0.0): manuel vites (yalnız oyuncu), draft (önündeki aracın rüzgâr tüneli 0..1), temas türleri
var manual := false
var gear_sel := 1
var draft := 0.0
var _yer_golge: MeshInstance3D
var hava_koridoru := false  # 8.8: öndeki aracın arkasında nitro dolar
var wall_time := 0.0
var car_touch_time := 0.0
var wall_contacts := 0
var _limiter := false
var frozen := true

var speed := 0.0
var forward_speed := 0.0
var lateral_speed := 0.0
var rpm := 900.0
var gear := 1
var nitro := 1.0
var nitro_active := false
var drifting := false
var drift_amount := 0.0
# 6.1.0: sürdürülen drift (DRİFT ile başlar, gaz + direksiyonla açı korunur) ve gövde ağırlık aktarımı (yalpa/baş vurma)
var drift_hold := false
# Engine torque is split across the driven wheels. Spec overrides let future cars opt in.
var awd := false
var road_grip := 1.0
const KAY_TABAN := [0.055, 0.12, 0.16]
const KAY_FREN := [0.24, 0.46, 0.54]
const KAY_EL := [0.46, 0.56, 0.62]
const KAY_YANAL := 24.0
const REDUCED_STABILITY := 0.34
var _legacy_mode := false

func classic_dry_assist() -> bool:
	return track != null and not track.is_alpine() and not track.is_coast() and GameState.drift_assist and track.grip_at(track_idx, GameState.race_weather()) == Track.DRY

func stability_gain() -> float:
	return 1.0 if GameState.drift_assist else REDUCED_STABILITY
var _shell: MeshInstance3D
var _ice_echo: MeshInstance3D
var rear_load := 0.0
var slip_angle := 0.0
var _steer_memory := 0.0
var _transfer := 0.0
var _flick := 0.0
var _held_time := 0.0
var kay_mod := 0  # 1 combined slip / weight transfer, 2 handbrake
var kay_yon := 1.0      # +1 sağ viraj, -1 sol viraj
var kay_hedef := 0.0    # istenen kayma açısı (rad)
var kay_w := 0.0        # kayma denetiminin ağırlığı 0..1
var kay_aci := 0.0      # ölçülen kayma açısı, viraj yönünde (rad)
var _kay_bit := 0.0
var _kay_om := 0.0      # istenen çizgi dönüşü (rad/s)
var _kay_r := 0.0       # istenen gövde dönüşü (rad/s)
var _kay_dis := 0.0     # kayarken yolun dışına taşma payı 0..1
var _kay_icer := 0.0    # kayarken virajın içini kesme payı 0..1
var _hiz_yonu := Vector3.ZERO
var _hiz_om := 0.0      # gidiş yönünün ölçülen dönüşü (rad/s, + = sağa)
## Geliştirici denemesi: otomatik sürücü oyuncu fiziğiyle sürer / hazır girdiler uygulanır
var sanal_oyuncu := false
var sinav := false
var _vis: Node3D
var _prev_vel := Vector3.ZERO
var _acc_s := Vector3.ZERO
var steer_angle := 0.0

var track_idx := -1
var lap := 0
var halfway := false
var lap_start := 0.0
var last_lap := 0.0
var best_lap := 0.0
var race_time := 0.0
var finish_time := 0.0
var is_finished := false
var wrong_way_time := 0.0
var _upside_time := 0.0
var _stuck_time := 0.0
var _lost_time := 0.0
var _ai_lane_target := 0.0
var _ai_avoid := 0.0

var wheels: Array[VehicleWheel3D] = []
var visual: Dictionary = {}
var flames: Array[CPUParticles3D] = []
## 2. aşama efektleri: bariyere sürtünme kıvılcımı, lastik izi, çarpma şiddeti (kamera/ekran için)
var sparks: CPUParticles3D
var skid: SkidMarks
var impact := 0.0
var _scrape_pos := Vector3.ZERO
var _scrape_time := 0.0
var _skid_dist := 0.0
var smoke: Array[CPUParticles3D] = []
var spray: Array[CPUParticles3D] = []
## 3.0 görsel hasar: çarpma noktalarında göçük/çizik (boya gölgelendiricisinde), 0..1 toplam hasar
var damage := 0.0
var _dents := PackedColorArray()
var _dent_next := 0
var _dent_cool := 0.0
var _pending_dent := Vector3.ZERO
var _pending_dent_w := 0.0
var _scrape_acc := 0.0

func setup(p_track: Track, color: Color, ai: bool, name_text: String, spec: Dictionary = {}, stats: Dictionary = {}, style: Dictionary = {}) -> void:
	track = p_track
	if track != null and track.is_coast() and GameState.mode == GameState.MODE_RACE:
		coast_times.resize((clampi(GameState.race_laps(),1,5)+2)*track.count())
	paint = color
	is_ai = ai
	driver_name = name_text
	car_spec = spec
	var model := str(spec.get("id", ""))
	awd = bool(spec.get("awd", model in ["aerion", "norvexe"] or CarCatalog.category(model) in ["SUV", "OFF-ROAD"]))
	car_style = style
	if not stats.is_empty():
		top_speed = stats["top"]
		nitro_top = stats["top"] * (NITRO_TOP / TOP_SPEED)
		engine_force_max = stats["power"]
		nitro_force = NITRO_FORCE * stats["nitro"]
		grip_mult = stats["grip"]
		steer_mult = stats["steer"]
		mass = stats["mass"]
		aero = stats.get("aero", 1.0)
		nitro_tank = stats.get("tank", 1.0)
		power_w = stats.get("kw", 250.0) * 1000.0
		brake_mult = stats.get("brake", 1.0)
		susp_mult = stats.get("susp", 1.0)
		nitro_mult = clampf(1.0 + 0.5 * stats["nitro"], 1.4, 1.65)
		nitro_top = top_speed * pow(nitro_mult, 1.0 / 3.0)

func _ready() -> void:
	if car_spec.is_empty():
		mass = 1180.0
	_legacy_mode = classic_dry_assist()
	var body: Dictionary = car_spec.get("body", {})
	var L: float = body.get("L", 1.0)
	var W: float = body.get("W", 1.0)
	var H: float = maxf(body.get("H", 1.0), 0.95)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.34, 0.0)
	# Yüksek hızda ani direksiyon/süspansiyon değişimlerinin aracı takla attırmasını önle.
	angular_damp = 3.0
	# 4.0: sönüm yerine gerçek direnç (hava + yuvarlanma); hava katsayısı, güç bu hızda dirence eşit olacak şekilde
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	power_w *= 0.86  # aktarma kaybı (tekerdeki güç)
	drag_k = maxf(0.05, (power_w * 1.03 / top_speed - CRR * mass * 9.81) / (top_speed * top_speed))
	# Kalkış tutuşu: sokak lastiği ~0,65 g, güçlü dört çekerler ~0,9-1,1 g
	a_grip = 9.81 * clampf(0.62 * grip_mult + 0.5 * (power_w / 0.86 / mass / 1000.0 - 0.15), 0.6, 1.12)
	for i in range(1, 6):
		gear_speeds[i] = top_speed * GEAR_FRACS[i]
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	can_sleep = false
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.06  # 8.6: 0.35'te yan yana sürtünen iki araç birbirini 200'den 60 km/s'ye düşürüyordu
	physics_material_override.bounce = 0.05
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9 * W, 0.62 * H, float(body.get("bl", 4.45 * L)))
	shape.shape = box
	shape.position = Vector3(0, 0.42, 0)
	add_child(shape)
	var cab_shape := CollisionShape3D.new()
	var cab := BoxShape3D.new()
	cab.size = Vector3(1.4, 0.4, 2.0)
	cab_shape.shape = cab
	cab_shape.position = Vector3(0, 0.92, -0.4)
	add_child(cab_shape)
	var vis := Node3D.new()
	vis.name = "Visual"
	vis.position.y = -CarVisual.VISUAL_DROP
	add_child(vis)
	_vis = vis
	var vstyle := car_style.duplicate()
	if is_ai:
		vstyle["lod"] = true  # 4.4: rakip/trafik/polis araçları uzakta düşük ayrıntı
	visual = CarVisual.build(vis, paint, not is_ai, body, vstyle)
	var rim_col: Color = car_style.get("rim", Color(0.12, 0.12, 0.13) if paint.get_luminance() > 0.5 else Color(0.78, 0.8, 0.84))
	for spec in CarCatalog.wheel_specs(body):  # 7.8: 6x6 araçlarda üçüncü (çekişli) aks
		var front_axle: bool = spec[1] > 0.0
		var w := VehicleWheel3D.new()
		w.position = Vector3(spec[0] * W, 0.35, spec[1])
		w.wheel_radius = CarCatalog.wheel_r(body)
		w.wheel_rest_length = 0.17
		w.suspension_travel = 0.20
		# Süspansiyon yükseltmesi küçük ve kademeli etki eder; ani yay sertliği artışı spin oluşturmaz.
		w.suspension_stiffness = 32.0 * clampf(susp_mult, 1.0, 1.08)
		w.suspension_max_force = maxf(18000.0, mass * 14.0)  # 8.6: ağır araçta yay dibe vurmasın
		w.damping_compression = 2.6
		w.damping_relaxation = 3.2
		w.wheel_friction_slip = 4.2 * grip_mult
		# Düşük roll influence gövdenin virajda yatmasını ve takla riskini azaltır.
		w.wheel_roll_influence = 0.08
		w.use_as_steering = front_axle
		w.use_as_traction = (awd and not _legacy_mode) or not front_axle
		add_child(w)
		if car_style.has("coast_catalog"):
			CarVisual.catalog_race_wheel(w, w.wheel_radius, spec[0] > 0, rim_col, body)
		elif car_style.has("coast_body"):
			CarVisual.coast_wheel(w, w.wheel_radius, spec[0] > 0, int(body.get("rim", 0)), rim_col)
		else:
			CarVisual.build_wheel(w, CarCatalog.wheel_r(body), spec[0] > 0, rim_col, int(body.get("rim", 0)), body)
		wheels.append(w)
	_yer_golge = CarVisual.temas_golgesi(self, body, 0.03)  # 8.8
	_yer_golge.visibility_range_end = 110.0
	if track != null and track.is_alpine() and not GameState.low_gpu and GameState.quality >= (2 if is_ai else 1):
		_shell = vis.find_child("BodyLow" if is_ai else "Body",true,false) as MeshInstance3D
		if _shell and _shell.mesh:
			# Reuse one body mesh under the ice. No extra world camera or render target.
			var tint := StandardMaterial3D.new()
			tint.albedo_color = paint.lerp(Color(.035,.079,.13),.5)
			tint.roughness = .85
			tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_ice_echo = MeshInstance3D.new()
			_ice_echo.name = "LakeReflection"
			_ice_echo.mesh = _shell.mesh
			_ice_echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_ice_echo.visibility_range_end = 36.
			_ice_echo.material_override = tint
			_ice_echo.visible = false
			add_child(_ice_echo)
			_ice_echo.top_level = true
	_build_fx()
	var rain := GameState.race_weather() == GameState.WEATHER_RAIN
	if visual.get("paint") is ShaderMaterial:
		visual["paint"].set_shader_parameter("wet", 1.0 if rain else 0.0)
		if visual.get("glass") is ShaderMaterial:
			visual["glass"].set_shader_parameter("wet", 1.0 if rain else 0.0)
	var gunduz := GameState.race_tod() == GameState.TOD_DAY
	if gunduz:
		for l in vis.find_children("*", "Light3D", true, false):  # gündüz far/neon ışığı yok
			l.visible = false
	if GameState.quality >= 1 and not GameState.low_gpu and not gunduz:
		if not car_style.has("coast_body") and not car_style.has("coast_catalog"):
			FX.add_car_lights(self, vis, 1.0 if rain else 0.3, true)
	if role == "police":
		_build_siren(H)
	_ai_lane_target = lane

func _build_fx() -> void:
	var exhausts: Array = visual.get("exhausts", [])
	for p in exhausts:
		var f := CPUParticles3D.new()
		f.emitting = false
		f.amount = 18
		f.lifetime = 0.16
		f.local_coords = car_style.has("coast_body") or car_style.has("coast_catalog")
		if f.local_coords:
			f.lifetime = .095
			f.amount = 9
		f.direction = Vector3(0, 0, -1)
		f.spread = 6.0
		f.initial_velocity_min = 9.0
		f.initial_velocity_max = 13.0
		f.gravity = Vector3.ZERO
		f.scale_amount_min = 0.5
		f.scale_amount_max = 0.9
		var qm := QuadMesh.new()
		qm.size = Vector2(0.3, 0.3)
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fm.vertex_color_use_as_albedo = true
		fm.albedo_color = Color(1, 1, 1)
		fm.albedo_texture = FX.soft_texture()
		qm.material = fm
		f.mesh = qm
		var g := Gradient.new()
		g.set_color(0, Color(0.85, 0.92, 1.0, 1.0))
		g.set_color(1, Color(0.15, 0.2, 1.0, 0.0))
		g.add_point(0.35, Color(0.3, 0.55, 1.0, 0.9))
		f.color_ramp = g
		f.position = p + Vector3(0, -CarVisual.VISUAL_DROP, 0)
		add_child(f)
		flames.append(f)
	for sx: float in [0.95, -0.95]:
		var s := CPUParticles3D.new()
		s.emitting = false
		s.amount = 40
		s.lifetime = 1.4
		s.local_coords = false
		s.direction = Vector3(0, 1, 0)
		s.spread = 40.0
		s.initial_velocity_min = 0.6
		s.initial_velocity_max = 1.8
		s.gravity = Vector3(0, 0.6, 0)
		s.damping_min = 0.5
		s.damping_max = 1.0
		# 8.4.2: duman küçüldü ve kenarı yumuşadı (sahip: "arka tekerler büyük görünüyor, arabadan bile büyük")
		s.scale_amount_min = 0.8
		s.scale_amount_max = 1.4
		var curve := Curve.new()
		curve.add_point(Vector2(0, 0.45))
		curve.add_point(Vector2(1, 1.35))
		s.scale_amount_curve = curve
		var qm := QuadMesh.new()
		qm.size = Vector2(1.1, 1.1)
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.vertex_color_use_as_albedo = true
		sm.albedo_texture = FX.mist_texture()
		sm.albedo_color = [Color(0.16, 0.17, 0.21), Color(0.95, 0.80, 0.68), Color.WHITE][GameState.race_tod()]  # 8.8: duman gecede parlamasın
		qm.material = sm
		s.mesh = qm
		if GameState.quality >= 2:
			s.amount = 70
		var g := Gradient.new()
		g.set_color(0, Color(0.8, 0.82, 0.88, 0.0))
		g.set_color(1, Color(0.55, 0.57, 0.65, 0.0))
		g.add_point(0.15, Color(0.8, 0.82, 0.88, 0.32))
		g.add_point(0.5, Color(0.72, 0.74, 0.8, 0.18))
		s.color_ramp = g
		if track.is_alpine() or GameState.race_weather() == GameState.WEATHER_SNOW:
			s.amount = (9 if is_ai else 30) + 8 * mini(GameState.quality, 3)
			s.lifetime = 0.66
			s.direction = Vector3(sx * 0.45, 0.38, -1.0)
			s.initial_velocity_min = 2.2
			s.initial_velocity_max = 7.5
			s.gravity = Vector3.DOWN * 3.2
			s.scale_amount_min = 0.50
			s.scale_amount_max = 1.55
			sm.albedo_color = Color(0.84, 0.93, 1.0) if GameState.race_tod() != GameState.TOD_NIGHT else Color(0.34,0.46,0.62)
			var powder_ramp := Gradient.new()
			powder_ramp.set_color(0, Color(0.92,0.97,1.0,0.0))
			powder_ramp.set_color(1, Color(0.92,0.97,1.0,0.0))
			powder_ramp.add_point(0.16, Color(0.91,0.97,1.0,0.70))
			powder_ramp.add_point(0.52, Color(0.83,0.91,0.98,0.40))
			s.color_ramp = powder_ramp
		s.position = Vector3(sx * _rear_x(), 0.15, _rear_z())
		add_child(s)
		smoke.append(s)
	# Yağmurda arka tekerleklerden su sisi (yarışçılar)
	if GameState.race_weather() == GameState.WEATHER_RAIN and GameState.quality >= 1 and role != "traffic" and not GameState.low_gpu:
		for sx: float in [0.9, -0.9]:
			var sp := CPUParticles3D.new()
			sp.emitting = false
			sp.amount = 26 if GameState.quality >= 2 else 14
			sp.lifetime = 0.75
			sp.local_coords = false
			sp.direction = Vector3(0, 0.35, -1)
			sp.spread = 16.0
			sp.initial_velocity_min = 2.0
			sp.initial_velocity_max = 5.5
			sp.gravity = Vector3(0, -2.0, 0)
			# 8.4.2: su sisi ince ve alçak: küçük, yumuşak kenarlı, az görünür lekeler (önce 1,2 m kareler 4,5 m'ye
			# büyüyüp arka tekerin yanında dev gri daire gibi duruyordu)
			sp.scale_amount_min = 0.6
			sp.scale_amount_max = 1.1
			var sc := Curve.new()
			sc.add_point(Vector2(0, 0.5))
			sc.add_point(Vector2(1, 1.5))
			sp.scale_amount_curve = sc
			var sq := QuadMesh.new()
			sq.size = Vector2(0.6, 0.6)
			var spm := StandardMaterial3D.new()
			spm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			spm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			spm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			spm.vertex_color_use_as_albedo = true
			spm.albedo_texture = FX.mist_texture()
			sq.material = spm
			sp.mesh = sq
			var sg2 := Gradient.new()
			sg2.set_color(0, Color(0.78, 0.82, 0.9, 0.0))
			sg2.set_color(1, Color(0.7, 0.74, 0.82, 0.0))
			sg2.add_point(0.15, Color(0.78, 0.82, 0.9, 0.16))
			sp.color_ramp = sg2
			sp.position = Vector3(signf(sx) * _rear_x(), 0.12, _rear_z() - 0.45)
			add_child(sp)
			spray.append(sp)
	if GameState.quality > 0:
		sparks = CPUParticles3D.new()
		sparks.emitting = false
		sparks.amount = 60 if GameState.quality >= 2 else 30
		sparks.lifetime = 0.45
		sparks.local_coords = false
		sparks.direction = Vector3(0, 1, 0)
		sparks.spread = 70.0
		sparks.initial_velocity_min = 4.0
		sparks.initial_velocity_max = 11.0
		sparks.gravity = Vector3(0, -14, 0)
		sparks.scale_amount_min = 0.5
		sparks.scale_amount_max = 1.0
		var sq := QuadMesh.new()
		sq.size = Vector2(0.045, 0.045)
		var spm := StandardMaterial3D.new()
		spm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		spm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		spm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		spm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		spm.vertex_color_use_as_albedo = true
		# 8.6: beyaz çubuk yerine küçük yuvarlak kor taneleri
		var kg := Gradient.new()
		kg.set_color(0, Color(1, 1, 1, 1))
		kg.set_color(1, Color(1, 1, 1, 0))
		var kt := GradientTexture2D.new()
		kt.width = 32
		kt.height = 32
		kt.gradient = kg
		kt.fill = GradientTexture2D.FILL_RADIAL
		kt.fill_from = Vector2(0.5, 0.5)
		kt.fill_to = Vector2(0.5, 0.0)
		spm.albedo_texture = kt
		sq.material = spm
		sparks.mesh = sq
		var sg := Gradient.new()
		sg.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
		sg.set_color(1, Color(1.0, 0.35, 0.05, 0.0))
		sparks.color_ramp = sg
		add_child(sparks)

## Polis tepe lambası: kırmızı/mavi yanıp sönen çubuk (ışıklar kalite ayarına göre)
func _build_siren(h: float) -> void:
	var bar := Node3D.new()
	bar.position = Vector3(0, 1.2 * h + 0.06, -0.35)
	add_child(bar)
	for k in 2:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled = true
		m.albedo_color = Color(1, 0.1, 0.1) if k == 0 else Color(0.15, 0.35, 1.0)
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 6.0
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.42, 0.1, 0.2)
		mi.mesh = bm
		mi.material_override = m
		mi.position = Vector3(0.24 if k == 0 else -0.24, 0, 0)
		bar.add_child(mi)
		_siren_mats.append(m)
		if GameState.quality >= 1:
			var l := OmniLight3D.new()
			l.light_color = m.albedo_color
			l.omni_range = 9.0
			l.shadow_enabled = false
			l.position = mi.position + Vector3(0, 0.3, 0)
			bar.add_child(l)
			_siren_lights.append(l)

func _update_siren(delta: float) -> void:
	_siren_t += delta
	var phase := int(_siren_t * 7.0) % 4
	var red_on := phase == 0 or phase == 1
	for k in _siren_mats.size():
		var on := red_on if k == 0 else not red_on
		_siren_mats[k].emission_energy_multiplier = 9.0 if on else 0.4
		if k < _siren_lights.size():
			_siren_lights[k].light_energy = 3.5 if on else 0.0

## Gövdenin dokunduğu yerler: yana bakan temaslar (bariyer, başka araç) sürtünme sayılır.
var _on_hiz := Vector3.ZERO  # temastan önceki hız
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	_bariyer_kay(state)
	_temas_spin(state)
	_on_hiz = state.linear_velocity
	for i in state.get_contact_count():
		var n := state.get_contact_local_normal(i)
		if absf(n.y) < 0.6 and speed > 6.0:
			_scrape_pos = state.get_contact_collider_position(i)
			_scrape_time = 0.12
			if state.get_contact_collider_object(i) is RaceCar:
				car_touch_time = 0.3
			else:
				wall_time = 0.3
				wall_contacts += 1
			var imp := clampf(state.get_contact_impulse(i).length() / (mass * 6.0), 0.0, 1.0)
			impact = maxf(impact, imp)
			# Görsel hasar: sert çarpmada göçük, uzun sürtünmede çizik (işlem _physics_process'te)
			if imp > 0.12 and _dent_cool <= 0.0:
				_pending_dent = state.get_contact_local_position(i)
				_pending_dent_w = clampf(imp * 1.3, 0.25, 1.0)
			elif speed > 14.0 and _scrape_acc > 0.6 and _dent_cool <= 0.0:
				_pending_dent = state.get_contact_local_position(i)
				_pending_dent_w = 0.22
				_scrape_acc = 0.0
			return

## 8.7: kayarken arkadan çarpan rakip aracı döndürüp spine sokmaz: burnu gidiş yönünden uzaklaştıran dönme kesilir
func _temas_spin(state: PhysicsDirectBodyState3D) -> void:
	if car_touch_time <= 0.0 or not _oyuncu():
		return
	var v := Vector3(state.linear_velocity.x, 0.0, state.linear_velocity.z)
	var b := state.transform.basis
	var z := Vector3(b.z.x, 0.0, b.z.z)
	if v.length() < 6.0 or z.length() < 0.5 or z.dot(v) < 0.0:
		return
	var kac := z.normalized().signed_angle_to(v.normalized(), Vector3.UP)  # burnu gidiş yönüne getirecek dönüş
	var w := state.angular_velocity.dot(b.y)
	var y := clampf(w, -1.8, 1.8)
	if absf(kac) > 0.12 and signf(y) != signf(kac):
		y = signf(y) * minf(absf(y), 0.7 * (1.0 - clampf((absf(kac) - 0.12) / 0.38, 0.0, 1.0)))
	state.angular_velocity += b.y * (y - w)

## 8.7: bariyere yandan değen araç durmaz, bariyer boyunca kayıp gider (rakip oyunlardaki gibi); dik vuruşta normal çarpışma.
func _bariyer_kay(state: PhysicsDirectBodyState3D) -> void:
	var v0 := Vector3(_on_hiz.x, 0.0, _on_hiz.z)
	var h0 := v0.length()
	if h0 < 9.0:
		return
	for i in state.get_contact_count():
		var n := state.get_contact_local_normal(i)
		if absf(n.y) > 0.6 or not (state.get_contact_collider_object(i) is StaticBody3D):
			continue
		n = Vector3(n.x, 0.0, n.z).normalized()
		if n.dot(v0) > 0.0:
			n = -n
		var dik := -n.dot(v0) / h0
		if dik > 0.72 or dik < 0.01:
			return
		var tan := (v0 + n * h0 * dik).normalized()
		var hiz := h0 * (1.0 - 0.45 * dik * dik) * sqrt(maxf(1.0 - dik * dik, 0.0))
		var v1 := state.linear_velocity
		if Vector2(v1.x, v1.z).length() < hiz:
			var y := v1.y
			v1 = tan * hiz + n * clampf(h0 * dik * 0.18, 0.4, 2.5)
			v1.y = clampf(y, -3.0, 1.0)
			state.linear_velocity = v1
		# burun bariyer yönüne döner, araç savrulmaz
		var b := state.transform.basis
		var ac := Vector3(b.z.x, 0.0, b.z.z).normalized().signed_angle_to(tan, Vector3.UP)
		state.angular_velocity = Vector3(state.angular_velocity.x * 0.4, clampf(ac * 3.0, -2.2, 2.2), state.angular_velocity.z * 0.4)
		return

## Çarpma noktasına (dünya konumu) göçük ekler; yakında göçük varsa onu derinleştirir. 8 göçük halkası.
func _add_dent(world_pos: Vector3, strength: float) -> void:
	var root := get_node_or_null("Visual") as Node3D
	var paint = visual.get("paint")
	if root == null or not (paint is ShaderMaterial):
		return
	if _dents.is_empty():
		_dents.resize(8)
	var lp := root.to_local(world_pos)
	damage = minf(damage + strength * 0.06, 1.0)
	for i in _dents.size():
		var d := _dents[i]
		if d.a > 0.0 and Vector3(d.r, d.g, d.b).distance_to(lp) < 0.45:
			d.a = minf(d.a + strength * 0.5, 1.0)
			_dents[i] = d
			paint.set_shader_parameter("dents", _dents)
			if visual.get("glass") is ShaderMaterial:
				visual["glass"].set_shader_parameter("dents", _dents)
			return
	_dents[_dent_next] = Color(lp.x, lp.y, lp.z, strength)
	_dent_next = (_dent_next + 1) % _dents.size()
	paint.set_shader_parameter("dents", _dents)
	if visual.get("glass") is ShaderMaterial:
		visual["glass"].set_shader_parameter("dents", _dents)

func gear_name() -> String:
	if forward_speed < -0.5 and (not manual or in_brake > 0.1 or in_handbrake):
		return "R"
	if speed < 0.5 and in_throttle <= 0.0:
		return "N"
	return str(gear)

func is_manual() -> bool:
	return manual and not is_ai and not autopilot

## Vitesin üst hızı (m/s); 6. vites nitro tepe hızına kadar
func gear_top(g: int) -> float:
	return gear_speeds[g] if g < 6 else nitro_top

func rpm_frac() -> float:
	return clampf(absf(forward_speed) / gear_top(gear), 0.0, 1.05)

func shift_up() -> void:
	if not is_manual() or gear_sel >= 6:
		return
	var f := rpm_frac()
	gear_sel += 1
	gear_shifted.emit(true, f > 0.86 and f < 1.0 and in_throttle > 0.5)

func shift_down() -> void:
	if not is_manual() or gear_sel <= 1:
		return
	# Aşırı devir koruması: düşük vitese inince devir sınırı aşılmasın
	if absf(forward_speed) > gear_top(gear_sel - 1) * 1.04:
		return
	gear_sel -= 1
	gear_shifted.emit(false, false)

## Draft (rüzgâr tüneli): önde 2-32 m, aynı şeritte, hızlı giden araç varsa 0..1
func _update_draft(delta: float) -> void:
	var d := 0.0
	if role == "racer" and speed > 18.0:
		var b := global_transform.basis
		for o in ai_neighbors:
			if o == self or not is_instance_valid(o):
				continue
			var rel: Vector3 = o.global_position - global_position
			var ahead := rel.dot(b.z)
			if ahead < 2.0 or ahead > 32.0:
				continue
			var side := absf(rel.dot(b.x))
			if side > 2.2 or o.linear_velocity.dot(b.z) < 12.0:
				continue
			d = maxf(d, clampf(1.15 - ahead / 32.0, 0.0, 1.0) * (1.0 - side / 2.4))
	draft = move_toward(draft, d, delta * 2.5)

func kmh() -> float:
	return absf(forward_speed) * 3.6

func progress() -> float:
	if track == null:
		return 0.0
	return float(lap * track.count() + (track_idx if track_idx >= 0 else 0))

func _physics_process(delta: float) -> void:
	if track == null:
		return
	var vel := linear_velocity
	var b := global_transform.basis
	speed = vel.length()
	forward_speed = vel.dot(b.z)
	lateral_speed = vel.dot(b.x)
	_update_progress(delta)
	road_grip = track.grip_at(track_idx, GameState.race_weather())
	var legacy := classic_dry_assist()
	if legacy != _legacy_mode:
		_clear_slide()
		_hiz_yonu = Vector3.ZERO
		for w in wheels:
			w.use_as_traction = (awd and not legacy) or not w.use_as_steering
			w.brake = 0.0
		_legacy_mode = legacy
	_update_draft(delta)
	wall_time = maxf(0.0, wall_time - delta)
	car_touch_time = maxf(0.0, car_touch_time - delta)
	_dent_cool = maxf(0.0, _dent_cool - delta)
	_scrape_acc = _scrape_acc + delta if _scrape_time > 0.0 else 0.0
	if _pending_dent_w > 0.0:
		_add_dent(_pending_dent, _pending_dent_w)
		_pending_dent_w = 0.0
		_dent_cool = 0.3
	if role == "police":
		_update_siren(delta)
	if (is_ai or autopilot) and not sinav:
		_ai_drive(delta)
	if frozen:
		engine_force = 0.0
		brake = BRAKE_FORCE
		steering = 0.0
		_update_audio_state(delta)
		return
	# Direksiyon: hızla azalan açı, yumuşak geçiş
	var max_steer := lerpf(0.50, 0.075, clampf(speed / 55.0, 0.0, 1.0)) * steer_mult
	if legacy:
		_legacy_kayma_durumu(delta)
		slip_angle = atan2(lateral_speed, maxf(forward_speed, 0.1)) if forward_speed > 0.0 else 0.0
	else:
		_kayma_durumu(delta)
	# 5.0.1: oyuncuda direksiyon açısı lastiğin taşıyabileceği yanal ivmeyle sınırlı (~2,4 g, arcade); tam kırınca araç
	# tutuşunun ötesine dönüp spin atmaz, hafif kayarak döner
	var oyuncu := _oyuncu()
	if oyuncu:
		max_steer = minf(max_steer, atan(26.0 * grip_mult * 2.7 / maxf(speed * speed, 1.0)) + 0.035)
	var cizgi_steer := max_steer
	if in_handbrake:
		# 6.1.0: yüksek hızda el freninde tam açı aracı anında döndürüyordu; açı hızla azalır
		max_steer = maxf(max_steer, lerpf(0.42, 0.13, clampf((speed - 12.0) / 26.0, 0.0, 1.0)) if oyuncu else 0.42)
	# Oyuncu: hafif eğri (küçük çevirmede az) ve hassasiyet ayarı; sürüş yardımı (sahip 2026-11-29: "yolda tutamıyorum")
	var s_in := signf(in_steer) * pow(absf(in_steer), 1.6) * GameState.steer_scale()
	if not oyuncu:
		s_in = in_steer
	elif not sinav and not sanal_oyuncu:
		s_in = _driving_assist(s_in)
	var target := -s_in * max_steer
	if kay_w > 0.0:
		target = lerpf(target, _legacy_kayma_direksiyon(s_in, cizgi_steer) if legacy else _kayma_direksiyon(s_in, cizgi_steer), kay_w)
	# 3.9.2 (sahip: "çok hızlı yön değiştiriyor"): oyuncuda direksiyon daha yavaş döner
	var rate_in := 1.7 if oyuncu else 3.0
	var rate_out := 3.2 if oyuncu else 5.0
	if kay_w > 0.2:
		rate_in = 7.0
		rate_out = 7.0
	steer_angle = move_toward(steer_angle, target, delta * (rate_in if absf(target) > absf(steer_angle) else rate_out))
	steering = steer_angle
	var sw = visual.get("steering_wheel")
	if sw:
		sw.rotation.y = clampf(steer_angle * 6.0, -2.6, 2.6)
	# Nitro
	# 6.2.0 (sahip: "gazı bırakıp nitroya bassak da nitro çalışsın"): nitro tek başına tam gaz sayılır (fren basılı değilken)
	if in_nitro and nitro > 0.02 and in_brake <= 0.1 and not is_finished and forward_speed > -1.0:
		in_throttle = maxf(in_throttle, 1.0)
	nitro_active = in_nitro and nitro > 0.02 and in_throttle > 0.1 and not is_finished
	if nitro_active:
		hava_koridoru = false
		nitro = maxf(0.0, nitro - delta * 0.28 / nitro_tank)
	else:
		var cekim := 0.0
		if role == "racer" and forward_speed > 18.0 and wall_time <= 0.0 and car_touch_time <= 0.0 and in_brake < 0.1 and not in_handbrake:
			cekim = smoothstep(0.18, 0.75, draft) * 0.09
		hava_koridoru = cekim > 0.03 and nitro < 0.99
		nitro = minf(1.0, nitro + delta * (0.035 + drift_amount * 0.22 + cekim))
	# Motor / fren / geri vites
	# 4.0: güç sınırlı itiş. Düşük hızda lastik tutuşu, sonra güç/hız; vitesin başında tork düşük, ortasında tam.
	var v := maxf(forward_speed, 0.0)
	var p_eff := power_w * (nitro_mult if nitro_active else 1.0) * (ai_boost if is_ai else 1.0)
	var cur_g := gear_sel if is_manual() else gear
	if cur_g != _last_gear:
		if cur_g > _last_gear and v > 3.0:
			_shift_t = SHIFT_TIME
		_last_gear = cur_g
	_shift_t = maxf(0.0, _shift_t - delta)
	var g_lo: float = gear_speeds[cur_g - 1]
	var g_hi: float = gear_top(cur_g)
	var band := clampf((v - g_lo) / maxf(g_hi - g_lo, 1.0), 0.0, 1.0)
	var tq := lerpf(0.78, 1.0, smoothstep(0.0, 0.5, band)) if cur_g > 1 else 1.0
	var power := minf(mass * a_grip * road_grip, p_eff * tq / maxf(v, 2.5))
	if _shift_t > 0.0:
		power *= 0.15
	# Tek tekerleğe uygulanır: VehicleBody3D her çekiş tekerine engine_force'u ayrı uygular
	var n_trac := 0
	for w in wheels:
		if w.use_as_traction:
			n_trac += 1
	power /= maxf(n_trac, 1)
	_limiter = false
	if is_manual():
		# Manuel: devir sınırında motor kesilir, düşük devirde güç düşer, yüksek devirde küçük bonus
		var lo_f: float = gear_speeds[gear_sel - 1] / gear_top(gear_sel)
		var rf := rpm_frac()
		if rf >= 0.995:
			power = 0.0
			_limiter = true
		elif rf < lo_f * 0.6:
			power *= lerpf(0.4, 1.0, rf / maxf(lo_f * 0.6, 0.01))
		elif rf > 0.7:
			power *= 1.06
	var ef := 0.0
	var br := 0.0
	# 5.5.0 (sahip: "L1 normal fren, L2 el freni; araç durunca bu iki tuştan birine basmaya devam edince geri gitsin"):
	# durmuşken (≤1.5 m/s) fren YA DA el freni basılı = geri vites + gaz
	var rev_in := maxf(in_brake, 1.0 if in_handbrake else 0.0)
	var reversing := rev_in > 0.1 and forward_speed <= 1.5 and in_throttle <= 0.05
	_brake_assist = 0.0
	if in_brake > 0.1 and forward_speed > 1.5:
		br = BRAKE_FORCE * brake_mult * in_brake
		_brake_assist = in_brake * brake_mult
	elif reversing:
		# ~4.5 m/s², en fazla ~50 km/s
		ef = -mass * 4.5 * road_grip / (2.0 if legacy else maxf(n_trac, 1.0)) * maxf(rev_in, 0.6) if forward_speed > -14.0 else 0.0
	if in_throttle > 0.05:
		ef = power * in_throttle
		if forward_speed < -1.0:
			br = BRAKE_FORCE * 0.6
	elif in_brake <= 0.1 and not reversing:
		br = 1.2 # motor freni
	var player_drive := oyuncu
	if legacy:
		if in_handbrake and not reversing:
			# yavaşken el freni aracı tam durdurur (sonra basılı tutunca geri gider)
			br = maxf(br, (3.0 if drift_hold else 8.0) if forward_speed > 8.0 else 22.0)
		if kay_w > 0.0 and speed > 3.0:
			# Kayan arka teker gücü yere veremiyor; itiş gidiş yönünde sürer, fren tekeri kilitlemez
			if ef > 0.0 and _grounded():
				apply_central_force(vel / speed * ef * n_trac * 0.92 * kay_w)
				ef *= 1.0 - kay_w
			br *= 1.0 - 0.8 * kay_w
		engine_force = ef
		brake = br
		# Arka tutuş: DRİFT tuşunda (yavaşken) düşer; kayma denetimi sürerken lastik kayar, çizgiyi ve açıyı _kayma_kuvvet tutar
		var rear_slip := (1.55 if in_handbrake and kay_mod == 0 else lerpf(3.9, 0.9, kay_w)) * grip_mult
		for w in wheels:
			if w.use_as_traction:
				w.wheel_friction_slip = lerpf(w.wheel_friction_slip, rear_slip, clampf(delta * 14.0, 0.0, 1.0))
			elif oyuncu:
				w.wheel_friction_slip = lerpf(4.2, 1.6, kay_w) * grip_mult
		_yuzey(delta)
		drift_amount = clampf((absf(lateral_speed) - 3.0) / 8.0, 0.0, 1.0) if speed > 9.0 else 0.0
		drifting = drift_amount > 0.15 and (not oyuncu or absf(kay_aci) > 0.13)
	else:
		# At speed the handbrake acts only on the rear axle. Retain both reverse bindings.
		var rear_brake := 0.0
		if in_handbrake and not reversing:
			if forward_speed > 8.0:
				rear_brake = 16.0
			else:
				br = maxf(br, 22.0)
		engine_force = ef
		brake = br * road_grip
		var load_shift := _transfer * 0.14
		var front := 4.2 * grip_mult * road_grip * (1.0 + load_shift)
		var rear := 3.9 * grip_mult * road_grip * (1.0 - load_shift)
		if oyuncu:
			# Traction circle: longitudinal slip consumes rear lateral force first.
			front *= lerpf(1.0, 0.65, kay_w)
			var sliding := 0.13 if in_handbrake else 0.205
			if not GameState.drift_assist:
				sliding = 0.23 if in_handbrake else lerpf(0.91, 0.38 if not awd else 0.52, in_throttle)
			rear *= lerpf(1.0, sliding, kay_w)
		elif in_handbrake:
			rear *= 0.4
		for w in wheels:
			var steer := w.use_as_steering
			var target_grip := front if steer else rear
			w.wheel_friction_slip = move_toward(w.wheel_friction_slip, target_grip, delta * (21.0 if target_grip < w.wheel_friction_slip else 10.0))
			if not steer:
				w.brake = maxf(brake, rear_brake * road_grip)
		_yuzey(delta)
		# Only measured sideslip can score. No bonuses for reversing, collisions or spinning.
		var angle := absf(slip_angle)
		drifting = forward_speed > 8.0 and angle >= deg_to_rad(8.0) and angle < deg_to_rad(68.0) and _grounded() and wall_time <= 0.0 and car_touch_time <= 0.0 and cimde < 0.5
		drift_amount = smoothstep(0.055, 0.60, angle) if forward_speed > 5.0 else 0.0
	_takla_koruma(delta)
	# Arcade yardımları
	var on_ground := _grounded()
	if on_ground:
		# Şasi yalpasını ayrıca sönümle; direksiyon bırakılınca araç düz çizgide sakinleşir.
		var roll_rate := angular_velocity.dot(b.z)
		apply_torque(-b.z * roll_rate * mass * 1.4)
		var assist := (2.6 if not player_drive else 2.6 + 0.8 * GameState.assist) if not in_handbrake else 0.55
		assist *= (1.0 - kay_w) * road_grip * (stability_gain() if player_drive else 1.0)
		apply_central_force(-b.x * lateral_speed * mass * assist * clampf(speed / 12.0, 0.2, 1.0) * 0.5)
		apply_central_force(-b.y * speed * speed * 2.2)
		# 8.0 (sahip: "frene basıyorsun, araba çok yavaş yavaşlıyor"): ABS'li güçlü fren. Lastik kilitlemeden
		# gidiş yönünün tersine ek ~0,55 g; tekerlek freniyle toplam ~1,1 g (100-0 ≈ 36 m). Yavaşta yumuşar.
		if _brake_assist > 0.0 and forward_speed > 1.5:
			var hv := Vector3(vel.x, 0.0, vel.z)
			if hv.length() > 0.5:
				apply_central_force(-hv.normalized() * mass * 9.81 * BRAKE_ASSIST_G * road_grip * _brake_assist * clampf(forward_speed / 6.0, 0.3, 1.0))
		# Virajda dönüşü destekleyen hafif yaw momenti
		var yaw := -s_in * clampf(speed / 25.0, 0.0, 1.0) * mass * (1.6 if in_handbrake else (0.3 if oyuncu else 0.9)) * (1.0 - kay_w)
		apply_torque(b.y * yaw * signf(forward_speed + 0.01))
		if kay_w > 0.0:
			if legacy:
				_legacy_kayma_kuvvet(b, vel)
			else:
				_kayma_kuvvet(b, vel)
		# gazlı virajda dönme hızı ~2 rad/s ile sınırlı (kontra yapmadan da toparlanır)
		if player_drive and not in_handbrake and kay_w < 0.2 and in_throttle > 0.3:
			var yr := absf(angular_velocity.dot(b.y))
			if yr > 1.7:
				apply_torque(-b.y * angular_velocity.dot(b.y) * mass * 3.0 * stability_gain() * clampf((yr - 1.7) / 0.8, 0.0, 1.0))
		# 5.0.1 (sahip: "virajda spin atıyor, arkadan biraz kaysın ama aşırı değil"): oyuncu el freni çekmeden
		# ~22°'yi aşan kaymada araç kendini toplar: dönme sönümlenir, arka yanal kayma bastırılır (yardım kapalıyken de)
		var tut := (1.0 - kay_w) * road_grip * (1.0 if car_touch_time > 0.0 else stability_gain())
		if player_drive and not in_handbrake and tut > 0.0 and forward_speed > 3.0:
			var sa := atan2(absf(lateral_speed), maxf(absf(forward_speed), 1.0))
			# 8.4 (sahip 2026-12-19: "virajda az bir şey basıyorsun spin atıyor"): spin koruması ~6°'de başlar, ~11°'de tam
			# (8.0.1'de 9°/17°) ve daha güçlü; duvar/kaldırım sürtünmesinden sonra da toplar
			# 8.4.1 (sahip: "ıslak zeminde spin atıyor yine"): rakip arabalar çarpınca da araba yan kaymaz; ~5°'de başlar,
			# ~9°'de tam; araç temasında yan kayma ayrıca bastırılır
			var catch_k := clampf((sa - 0.08) / 0.08, 0.0, 1.0)
			if catch_k > 0.0:
				var touch_k := 1.6 if car_touch_time > 0.0 else 1.0
				apply_torque(-b.y * angular_velocity.dot(b.y) * mass * 8.0 * catch_k * tut)
				apply_central_force(-b.x * lateral_speed * mass * 3.5 * catch_k * touch_k * tut)
			# 8.4: dönme hızı, direksiyonun o hızda verebileceği dönüşü (tekerlek açısı ve aks mesafesi) aşamaz; gazla ya da
			# tümsek/kaldırımla gelen fazla dönme hemen kesilir. Islak ya da kuru fark etmez. El freni/drift bunun dışında.
			var yr_now := angular_velocity.dot(b.y)
			var yr_max := absf(forward_speed) * tan(absf(steering)) / _wheelbase() * 1.15 + 0.25
			var yr_ex := absf(yr_now) - yr_max
			if yr_ex > 0.0:
				apply_torque(-b.y * signf(yr_now) * mass * 9.0 * minf(yr_ex, 2.0) * tut)
		# Oyuncu: savrulmayı önleyen dönme sönümü (drift/el freni hariç)
		if player_drive and not in_handbrake and GameState.assist > 0:
			apply_torque(-b.y * angular_velocity.dot(b.y) * mass * 0.55 * GameState.assist * clampf(speed / 20.0, 0.0, 1.0) * tut)
	elif player_drive and not in_handbrake and speed > 3.0:
		# 8.4.1: havadayken (tümsek, kaldırım, araç çarpması) dönme sönümlenir; araç yere yan inip spin atmaz
		apply_torque(-b.y * angular_velocity.dot(b.y) * mass * 3.0)
	# Hava direnci (draft'ta %30 az) + yuvarlanma direnci
	var resist := drag_k * speed * speed * (1.0 - 0.3 * draft)
	if on_ground and speed > 0.3:
		resist += CRR * mass * 9.81
	if speed > 0.05:
		apply_central_force(-vel / speed * resist)
	_update_body_motion(delta)
	if _ice_echo:
		_ice_echo.visible = road_grip == Track.ICE and _vis.visible
		if _ice_echo.visible:
			var reflection := Transform3D(Basis.from_scale(Vector3(1,-1,1)), Vector3.DOWN*.04)
			_ice_echo.global_transform = reflection * _shell.global_transform
	_update_audio_state(delta)
	_recover(delta)

## Fizikte oyuncu sayılan araç (deneme sürücüsü de oyuncu fiziğiyle sürebilir)
func _oyuncu() -> bool:
	return sanal_oyuncu or sinav or not (is_ai or autopilot)

# Estimate demand in tire coordinates. A short steering transient and unloading
# under braking survive a few ticks, so changing pedals can break the rear loose.
func _kayma_durumu(delta: float) -> void:
	slip_angle = atan2(lateral_speed, maxf(forward_speed, 0.1)) if forward_speed > 0.0 else 0.0
	var hy := Vector3(linear_velocity.x, 0.0, linear_velocity.z).normalized()
	if hy != Vector3.ZERO and _hiz_yonu != Vector3.ZERO:
		_hiz_om = lerpf(_hiz_om, clampf(hy.cross(_hiz_yonu).y / maxf(delta, 0.001), -4.0, 4.0), 0.35)
	else:
		_hiz_om = 0.0
	_hiz_yonu = hy
	if not _oyuncu() or frozen or forward_speed < 5.0:
		if kay_mod != 0 or kay_w > 0.0 or _transfer > 0.0 or _flick > 0.0:
			_clear_slide()
		return
	var turn := absf(in_steer)
	var gas := 1.0 if in_nitro and nitro > 0.02 else clampf(in_throttle, 0.0, 1.0)
	var speed_factor := smoothstep(8.0, 24.0, forward_speed)
	_flick = maxf(move_toward(_flick, 0.0, delta * 1.55), smoothstep(0.48, 0.92, absf(in_steer - _steer_memory)) * turn)
	_steer_memory = lerpf(_steer_memory, in_steer, 1.0 - exp(-delta * 7.5))
	_transfer = maxf(in_brake, move_toward(_transfer, 0.0, delta * 1.85))
	var lateral := speed_factor * (0.88 * turn + 0.48 * _flick + 0.51 * _transfer * turn)
	var longitudinal := gas * gas * (0.50 if awd else 0.86) + 0.29 * _transfer
	var capacity := (0.85 + grip_mult * 0.15) * sqrt(road_grip)
	rear_load = Vector2(lateral, longitudinal).length() / capacity
	var contact := wall_time > 0.0 or car_touch_time > 0.0 or cimde >= 0.5 or not _grounded()
	var gain: float = [0.76, 1.0, 1.17][clampi(GameState.kayma, 0, 2)]
	var start := kay_w < 0.1 and absf(slip_angle) < 0.18 and rear_load > (1.01 / sqrt(gain)) and turn > 0.24 and speed > 13.0
	if kay_mod == 0 and not contact and forward_speed > 9.0 and (start or (in_handbrake and turn > 0.12)):
		kay_yon = signf(in_steer)
		kay_mod = 2 if in_handbrake else 1
		_held_time = 0.0
		_kay_bit = 0.0
	kay_aci = slip_angle * kay_yon
	var demand := 0.0
	if kay_mod != 0:
		_held_time += delta
		if in_handbrake:
			kay_mod = 2
		var inside := clampf(in_steer * kay_yon, 0.0, 1.0)
		var counter := clampf(-in_steer * kay_yon, 0.0, 1.0)
		var thrust := gas * (0.69 if awd else 1.0)
		var breakout := maxf(_transfer, _flick) * maxf(0.0, 1.0 - _held_time * 0.76)
		var powered := thrust * (0.28 + 0.20 * inside) + 0.14 * (1.0 - road_grip) * gas
		demand = maxf(0.58 * breakout, powered)
		if in_handbrake:
			demand = maxf(demand, 0.40 + 0.14 * inside + 0.10 * gas)
		demand *= gain * smoothstep(7.5, 16.0, speed)
		demand *= 1.0 - 0.88 * counter
		if turn < 0.09 and not in_handbrake:
			demand *= 0.18
		if GameState.drift_assist:
			_yol_payi()
			demand *= 1.0 - 0.32 * _kay_dis
		var releasing := (gas < 0.12 and breakout < 0.1) or turn < 0.09 or counter > 0.78 or speed < 9.0
		_kay_bit = _kay_bit + delta if releasing and not in_handbrake else 0.0
		if contact or _kay_bit > 0.30 or kay_aci < -0.16:
			kay_mod = 0
			demand = 0.0
	var rate := 1.42 if demand > kay_hedef else (1.6 if contact else 0.65 + road_grip * 0.47)
	kay_hedef = move_toward(kay_hedef, minf(demand, 0.74), delta * rate)
	var blend := smoothstep(0.008, 0.11, kay_hedef)
	kay_w = move_toward(kay_w, blend, delta * (8.0 if blend > kay_w else 4.2))
	drift_hold = kay_mod != 0

func _clear_slide() -> void:
	kay_mod = 0
	kay_hedef = 0.0
	kay_w = 0.0
	kay_aci = 0.0
	drift_hold = false
	_steer_memory = in_steer
	_transfer = 0.0
	_flick = 0.0
	_held_time = 0.0
	_kay_bit = 0.0
	_kay_dis = 0.0
	_kay_icer = 0.0

## Kayarken 0,7 sn sonra yolun neresinde olacağız: dış ya da iç kenara gidiyorsa kayma denetimi çizgiyi düzeltir
func _yol_payi() -> void:
	_kay_dis = 0.0
	_kay_icer = 0.0
	if track == null or sinav or track_idx < 0 or (kay_mod == 0 and kay_w < 0.05):
		return
	var ileri := global_position + linear_velocity * 0.7
	var la := -kay_yon * track.lateral_offset(ileri, track.nearest_index(ileri, track_idx, 40))
	var yari := track.half_width_at(track_idx)
	_kay_dis = smoothstep(yari - 2.6, yari + 0.8, la)
	_kay_icer = smoothstep(yari - 2.2, yari + 0.8, -la)

# Positive slip is outward on a right turn (+X is vehicle left).
# Preserve the driver's opposite lock instead of interpreting it as a new turn.
func _kayma_direksiyon(s_in: float, cizgi_steer: float) -> float:
	var v := maxf(speed, 6.0)
	var inner := clampf(s_in * kay_yon, 0.0, 1.0)
	var counter := clampf(-s_in * kay_yon, 0.0, 1.0)
	var limit := 19.5 * grip_mult * road_grip
	var lat := minf(v * v * tan(inner * cizgi_steer) / _wheelbase(), limit)
	if GameState.drift_assist:
		lat *= 1.0 + 0.14 * _kay_dis - 0.23 * _kay_icer
	_kay_om = (lat + limit * 0.22 * (1.0 - inner) * smoothstep(0.04, 0.28, kay_aci)) / v
	_kay_r = _kay_om + clampf((kay_hedef - kay_aci) * 4.4, -1.35, 1.1)
	var caster := kay_aci - _kay_r * _on_z() / v
	# With help off the driver owns the steering rack. Unlock opposite lock at speed.
	var manual := clampf(counter * 0.58 - inner * cizgi_steer, -0.62, 0.62)
	var assisted := clampf(caster + 0.13 * counter, -0.62, 0.62)
	return kay_yon * (assisted if GameState.drift_assist else manual)

func _kayma_kuvvet(b: Basis, vel: Vector3) -> void:
	var r := -angular_velocity.dot(b.y) * kay_yon
	var rate_error := _kay_r - r
	# Bounded yaw torque, no transform or velocity overrides. On ice available
	# lateral acceleration is much smaller, so the tail and the path can run wide.
	var moment := clampf(rate_error * 14.0, -13.0, 10.0) * sqrt(road_grip) if GameState.drift_assist else -1.4 * r
	apply_torque(-b.y * kay_yon * mass * moment * kay_w)
	if speed < 3.0:
		return
	var vn := vel / speed
	# The off mode still damps uncontrolled lateral/yaw motion; the driver owns countersteer.
	if GameState.drift_assist:
		var correction := (_kay_om - _hiz_om * kay_yon) * speed
		var limit := 9.0 * road_grip * grip_mult
		apply_central_force(vn.cross(b.y).normalized() * kay_yon * mass * clampf(correction * 1.4, -limit, limit) * kay_w)
	else:
		apply_central_force(-b.x * lateral_speed * mass * 0.26 * road_grip * kay_w)
	var scrub := clampf(absf(kay_aci) / 0.48, 0.0, 1.5)
	apply_central_force(-vn * mass * 3.6 * scrub * scrub * road_grip * kay_w)

# Legacy 512145b controller, for the original ten dry assisted tracks only.
func _legacy_kayma_durumu(delta: float) -> void:
	var hy := Vector3(linear_velocity.x, 0.0, linear_velocity.z).normalized() if speed > 3.0 else Vector3.ZERO
	if hy != Vector3.ZERO and _hiz_yonu != Vector3.ZERO:
		_hiz_om = lerpf(_hiz_om, clampf(hy.cross(_hiz_yonu).y / maxf(delta, 0.001), -4.0, 4.0), 0.35)
	else:
		_hiz_om = 0.0
	_hiz_yonu = hy
	if not _oyuncu() or frozen or forward_speed < 5.0:
		kay_mod = 0
		kay_hedef = 0.0
		kay_w = 0.0
		kay_aci = 0.0
		drift_hold = false
		return
	var t := clampi(GameState.kayma, 0, 2)
	var yer := _grounded()
	var carpti := wall_time > 0.0 or car_touch_time > 0.0
	if kay_mod < 2 and in_handbrake and absf(in_steer) > 0.25 and speed > 11.0 and yer:
		if kay_mod == 0:
			kay_yon = signf(in_steer)
		kay_mod = 2
		_kay_bit = 0.0
	elif kay_mod == 0 and in_brake > 0.2 and absf(in_steer) > 0.5 and speed > 18.0 and yer and not carpti and cimde < 0.4:
		if kay_hedef < 0.03 or signf(in_steer) == kay_yon:
			kay_yon = signf(in_steer)
			kay_mod = 1
			_kay_bit = 0.0
	if kay_mod == 0 and kay_hedef < 0.012 and kay_w < 0.1 and absf(in_steer) > 0.2:
		kay_yon = signf(in_steer)
	kay_aci = atan2(lateral_speed * kay_yon, maxf(absf(forward_speed), 1.0))
	var ic := clampf(in_steer * kay_yon, -1.0, 1.0)
	var h := 0.0
	if kay_mod > 0:
		var tut := 1.0 if maxf(in_throttle, in_brake) > 0.2 or in_handbrake or in_nitro else 0.6
		h = float((KAY_FREN if kay_mod == 1 else KAY_EL)[t]) * smoothstep(0.05, 0.85, ic) * tut * clampf((speed - 8.0) / 8.0, 0.0, 1.0)
		var bitiyor := (ic < 0.12 and not in_handbrake) or speed < 9.0 or cimde > 0.6 or carpti
		_kay_bit = _kay_bit + delta if bitiyor else 0.0
		if _kay_bit > 0.12:
			kay_mod = 0
	else:
		h = float(KAY_TABAN[t]) * smoothstep(0.3, 0.95, ic) * smoothstep(14.0, 32.0, speed) * lerpf(1.35, 1.0, in_throttle)
	if carpti or not yer or cimde > 0.4:
		h = 0.0
	_yol_payi()
	h *= 1.0 - 0.3 * _kay_dis
	var artis := 0.75 if kay_mod == 2 else (0.36 if kay_mod == 1 else 0.24)
	kay_hedef = move_toward(kay_hedef, h, delta * (artis if h > kay_hedef else (1.2 if ic < 0.0 or carpti else 0.62)))
	var wt := smoothstep(0.012, 0.05, maxf(kay_hedef, kay_aci if kay_w > 0.3 else 0.0))
	kay_w = move_toward(kay_w, wt, delta * 7.0)
	drift_hold = kay_mod > 0


func _legacy_kayma_direksiyon(s_in: float, cizgi_steer: float) -> float:
	var v := maxf(speed, 6.0)
	var yanal := minf(v * v * tan(absf(s_in) * cizgi_steer) / _wheelbase(), KAY_YANAL * grip_mult * (1.0 + 0.05 * clampf(kay_hedef / 0.4, 0.0, 1.0)))
	if s_in * kay_yon > 0.3:  # yol tutuşu: dışa taşarken çizgi sıkılaşır, içe keserken açılır
		yanal *= 1.0 + 0.38 * _kay_dis - 0.45 * _kay_icer
	_kay_om = yanal * signf(s_in * kay_yon) / v
	_kay_r = _kay_om + clampf((kay_hedef - kay_aci) * 6.0, -1.5, 1.0)
	return -kay_yon * clampf(_kay_r * _on_z() / v - kay_aci, -0.6, 0.6)


## Kaymada gövde dönüşü (açıyı hedefte tutar) ve çizgi kuvveti (araba virajı kayarak döner, dışa savrulmaz)
func _legacy_kayma_kuvvet(b: Basis, vel: Vector3) -> void:
	var r := -angular_velocity.dot(b.y) * kay_yon
	apply_torque(b.y * -kay_yon * mass * 1.9 * clampf(9.0 * (_kay_r - r), -10.0, 10.0) * kay_w)
	if speed < 3.0:
		return
	var vn := vel / speed
	var icine := vn.cross(b.y).normalized() * kay_yon
	var om := _hiz_om * kay_yon
	apply_central_force(icine * mass * clampf(_kay_om * speed * 0.35 + (_kay_om - om) * speed * 5.0, -30.0, 40.0) * kay_w)
	# Yan giden lastik hızı yer; gaz bunun bir bölümünü geri verir
	var k := clampf(kay_aci / 0.42, 0.0, 1.5)
	apply_central_force(-vn * mass * 4.5 * k * k * (1.0 - 0.5 * clampf(in_throttle, 0.0, 1.0)) * kay_w)


## 8.4.2: arka tekerleğin yan (x) ve boy (z) konumu; duman ve su sisi tam tekerlek arkasından çıksın
func _rear_x() -> float:
	var x := 0.0
	for w in wheels:
		x = maxf(x, absf(w.position.x))
	return x if x > 0.1 else 0.95

func _rear_z() -> float:
	var z := 0.0
	for w in wheels:
		z = minf(z, w.position.z)
	return z if z < -0.1 else -1.33

var _wb := 0.0
## Aks mesafesi (en öndeki ve en arkadaki tekerlek arası), 8.4 dönme hızı sınırı için
func _wheelbase() -> float:
	if _wb <= 0.0:
		var zmin := 1e9
		var zmax := -1e9
		for w in wheels:
			zmin = minf(zmin, w.position.z)
			zmax = maxf(zmax, w.position.z)
		_wb = maxf(zmax - zmin, 1.5)
	return _wb

func _on_z() -> float:
	var z := 0.5
	for w in wheels:
		z = maxf(z, w.position.z)
	return z

## 8.6: çarpma ya da bordürde iki teker üstüne kalkan araç yola geri oturur (yol eğimine göre), arkadan
## çarpılan araç havaya fırlamaz. Polis araçları kovalamacada eskisi gibi savrulabilir.
var _temas := 0.0
var _zemin_ayri := false
## 8.6: gövde kutusu üçgen yol ağının kenarlarına takılıp aracı bir anda durduruyordu (270 > 40 km/s). Gövde yola hiç
## çarpmaz; tekerlek ışınları yolu görür, süspansiyon dibe vurunca ya da araç ters dönünce taşımayı bu işlev yapar.
func _zemin_destek() -> void:
	if track == null or not track.is_world():
		return
	if not _zemin_ayri:
		_zemin_ayri = true
		var g := track.get_node_or_null("Ground")
		if g != null:
			add_collision_exception_with(g)
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.4, global_position + Vector3.DOWN * 2.5, collision_mask, [get_rid()])
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or h["collider"] is VehicleBody3D:
		return
	var n: Vector3 = h["normal"]
	if n.y < 0.0:
		n = -n
	if n.y < 0.5:
		return
	var b := global_transform.basis
	var dik := clampf(b.y.dot(n), -1.0, 1.0)
	var taban := lerpf(0.75, CarCatalog.wheel_r(car_spec.get("body", {})) - 0.33, clampf((dik - 0.2) / 0.6, 0.0, 1.0))
	var yer := (global_position - (h["position"] as Vector3)).dot(n)
	if yer >= taban:
		return
	var vn := linear_velocity.dot(n)
	apply_central_force(n * mass * (minf((taban - yer) * 260.0, 40.0) - minf(vn, 0.0) * 12.0))
	if yer < taban - 0.12:
		global_position += n * (taban - 0.12 - yer)
		if vn < 0.0:
			linear_velocity -= n * vn
	if dik < 0.4 and speed > 0.5:
		apply_central_force(-linear_velocity / speed * mass * 6.0)

func _takla_koruma(delta: float) -> void:
	_zemin_destek()
	if role == "police" or frozen:
		return
	var b := global_transform.basis.orthonormalized()
	var n := Vector3.UP
	var yuk := 0.0
	if track != null and track.is_world() and track_idx >= 0 and track_idx < track.count():
		n = track.tangents[track_idx].cross(track.rights[track_idx]).normalized()
		if n.y < 0.0:
			n = -n
		yuk = (global_position - track.points[track_idx]).dot(n)
	_temas = maxf(_temas - delta, 0.0)
	for c in get_colliding_bodies():
		if c is VehicleBody3D:
			_temas = 0.4
	if _temas > 0.0:
		var yukari := linear_velocity.dot(n)
		if yukari > 0.8:
			linear_velocity -= n * (yukari - 0.8) * 0.6
	if yuk > 0.5:
		apply_central_force(-n * mass * 12.0)
	if b.y.dot(n) < 0.2:
		return
	var egim := asin(clampf(b.x.dot(n), -1.0, 1.0))
	var fazla := absf(egim) - 0.07
	if fazla > 0.0:
		apply_torque(b.z * (-signf(egim) * minf(fazla, 0.6) * 90.0 - angular_velocity.dot(b.z) * 9.0) * mass)
	var burun := asin(clampf(b.z.dot(n), -1.0, 1.0))
	fazla = absf(burun) - 0.10
	if fazla > 0.0:
		apply_torque(b.x * (signf(burun) * minf(fazla, 0.6) * 300.0 - angular_velocity.dot(b.x) * 30.0) * mass)

## 8.6: çim/çakıl tutuşu düşürür ve yavaşlatır, bordür titretir (yalnız dunya pistleri). sarsinti: kamera ve kol için 0..1
var sarsinti := 0.0
var cimde := 0.0
func _yuzey(delta: float) -> void:
	if track == null or not track.is_world() or track_idx < 0 or sinav:
		return
	var cim := 0.0
	var bor := 0.0
	for w in wheels:
		var y := track.surface_at(track_idx, track.lateral_offset(w.global_position, track_idx))
		if y == 2:
			cim += 1.0
			w.wheel_friction_slip = minf(w.wheel_friction_slip, 2.1 * grip_mult * road_grip)
		else:
			if y == 1:
				bor += 1.0
			if _legacy_mode and not w.use_as_traction and kay_w <= 0.0:
				w.wheel_friction_slip = 4.2 * grip_mult

	cim /= maxf(wheels.size(), 1)
	bor /= maxf(wheels.size(), 1)
	# Bariyere sürten araç hız kaybeder (gövde sürtünmesi araçlar birbirine yapışmasın diye düşük)
	if wall_time > 0.15 and speed > 8.0:
		apply_central_force(-linear_velocity * mass * 0.10)
	cimde = cim
	if cim > 0.0 and speed > 9.0 and _grounded():
		apply_central_force(-linear_velocity * mass * 0.16 * cim)
	sarsinti = move_toward(sarsinti, clampf((cim * 0.9 + bor * 1.1) * clampf(speed / 30.0, 0.0, 1.0), 0.0, 1.0), delta * 6.0)

## Gövde ağırlık aktarımı: gazda burun kalkar, frende dalar, virajda gövde dışa yatar (yalnız görsel)
func _update_body_motion(delta: float) -> void:
	if _vis == null:
		return
	var vel := linear_velocity
	var acc := (vel - _prev_vel) / maxf(delta, 0.001)
	_prev_vel = vel
	if acc.length() > 60.0:
		acc = acc.normalized() * 60.0  # çarpışma sıçramaları
	_acc_s = _acc_s.lerp(acc, clampf(delta * 5.0, 0.0, 1.0))
	var b := global_transform.basis
	var a_long := _acc_s.dot(b.z)
	var a_lat := _acc_s.dot(b.x)
	var on := 1.0 if _grounded() else 0.0
	_yer_golge.visible = on > 0.0
	if on > 0.0 and wheels.size() >= 4:
		_yer_golge.position.y = (wheels[0].position.y + wheels[1].position.y + wheels[2].position.y + wheels[3].position.y) * 0.25 - wheels[0].wheel_radius + 0.03
	var pitch := clampf(-a_long * 0.0060, -0.050, 0.060) * on
	var roll := clampf(a_lat * 0.0085, -0.075, 0.075) * on
	_vis.rotation.x = lerpf(_vis.rotation.x, pitch, clampf(delta * 8.0, 0.0, 1.0))
	_vis.rotation.z = lerpf(_vis.rotation.z, roll + randf_range(-0.012, 0.012) * sarsinti, clampf(delta * 8.0, 0.0, 1.0))
	if not _oyuncu():
		# 8.7: rakiplerin arkası da hızlı virajda hafifçe açılır (yalnız görüntü)
		_vis.rotation.y = lerpf(_vis.rotation.y, clampf(a_lat * 0.0042, -0.11, 0.11) * on * smoothstep(16.0, 34.0, speed), clampf(delta * 3.0, 0.0, 1.0))
	_vis.position.y = -CarVisual.VISUAL_DROP + randf_range(-0.018, 0.018) * sarsinti + randf_range(-0.0025, 0.0025) * clampf(speed / 60.0, 0.0, 1.0) * on

func _grounded() -> bool:
	for w in wheels:
		if w.is_in_contact():
			return true
	return false

func _update_audio_state(delta: float) -> void:
	var s := absf(forward_speed)
	# Otomatik vites, histerezisli (vites geçişindeki kısa güç kesintisi vitesi geri düşürmesin)
	var g := clampi(gear, 1, 6)
	while g < 6 and s > gear_speeds[g]:
		g += 1
	while g > 1 and s < gear_speeds[g - 1] * 0.86:
		g -= 1
	gear = g
	var lo: float = gear_speeds[gear - 1]
	var hi: float = gear_speeds[gear] if gear < 6 else nitro_top
	var f := clampf((s - lo) / maxf(hi - lo, 1.0), 0.0, 1.0)
	var target_rpm := 1500.0 + f * 5800.0 if s > 1.0 else 900.0 + in_throttle * 5200.0
	if is_manual():
		gear = gear_sel
		target_rpm = 1000.0 + clampf(s / gear_top(gear), 0.0, 1.0) * 6300.0 if s > 1.0 else 900.0 + in_throttle * 5200.0
		if _limiter:
			target_rpm = 7300.0 - randf() * 500.0
	if frozen:
		target_rpm = 900.0 + in_throttle * 5600.0
	rpm = lerpf(rpm, target_rpm, clampf(delta * 9.0, 0.0, 1.0))
	for fl in flames:
		fl.emitting = nitro_active
	var powder := road_grip == Track.SNOW and speed > 9.0
	if powder and is_ai:
		var camera := get_viewport().get_camera_3d()
		powder = camera != null and global_position.distance_squared_to(camera.global_position) < (1156.0 if GameState.quality == 0 else 2500.0)
	var smoking := (drifting or powder) and road_grip != Track.ICE and road_grip != Track.WET
	for sm in smoke:
		sm.emitting = smoking and _grounded()
	for sp in spray:
		sp.emitting = speed > 14.0 and _grounded()
	# Kıvılcım: sürtünme sürerken temas noktasında
	_scrape_time = maxf(0.0, _scrape_time - delta)
	impact = maxf(0.0, impact - delta * 2.0)
	if sparks:
		sparks.emitting = _scrape_time > 0.0
		if sparks.emitting:
			sparks.global_position = _scrape_pos
	# Lastik izi: drift, el freni ya da sert fren; ~0,35 m'de bir
	if skid and _grounded():
		var marking := powder or drifting or (in_handbrake and speed > 5.0) or (in_brake > 0.6 and forward_speed > 14.0)
		if marking:
			_skid_dist += speed * delta
			if _skid_dist > (1.3 if powder else 0.7):
				var iz_boy := _skid_dist
				_skid_dist = 0.0
				var up := global_transform.basis.y
				for w in wheels:
					if not w.use_as_steering and w.is_in_contact():
						skid.add_mark(w.get_contact_point() if w.has_method("get_contact_point") else w.global_position - up * w.wheel_radius, linear_velocity, up, iz_boy)
		else:
			_skid_dist = 0.6
	var tail = visual.get("tail")
	if tail is StandardMaterial3D:
		tail.emission_energy_multiplier = 4.6 if (in_brake > 0.1 or frozen) else 1.3
	var bp = visual.get("paint")
	if bp is ShaderMaterial:
		bp.set_shader_parameter("brake", 1.0 if (in_brake > 0.1 or frozen) else 0.0)
	var rear: OmniLight3D = visual.get("lights", {}).get("rear")
	if rear:
		rear.light_energy = 1.6 if in_brake > 0.1 else 0.35

func _update_progress(delta: float) -> void:
	var prev := track_idx
	track_idx = track.nearest_index(global_position, track_idx, 30)
	var n := track.count()
	if track.sprint_end >= 0:
		_sprint_progress(prev, n)
	elif prev >= 0:
		if prev > n * 0.75 and track_idx < n * 0.25:
			if halfway or lap == 0:
				_cross_line()
		elif prev < n * 0.25 and track_idx > n * 0.75:
			pass # ters yönde çizgiyi geçti; sayılmaz
		if track_idx > n * 0.4 and track_idx < n * 0.6:
			halfway = true
	if not frozen and not is_finished:
		race_time += delta
		if not coast_times.is_empty() and track_idx >= 0:
			var point := lap * n + track_idx
			if point < coast_times.size() and coast_times[point] == 0.0:
				coast_times[point] = race_time
				# A fast car can cross more than one sample between physics ticks.
				var step := posmod(track_idx - prev,n)
				if step > 1 and step <= 4 and point >= step:
					for i in range(1,step):
						if coast_times[point-i] == 0.0:
							coast_times[point-i] = race_time - delta*i/step
	# Ters yön algısı
	if speed > 6.0 and linear_velocity.dot(track.tangents[track_idx]) < -4.0:
		wrong_way_time += delta
	else:
		wrong_way_time = 0.0

# Gate 0 is the start gantry. All four subsequent gates must be passed
# in order, in the forward direction. Finishing never emits a lap record.
func _sprint_progress(prev: int, n: int) -> void:
	if frozen or is_finished or prev < 0:
		return
	if prev > n * 0.75 and track_idx < n * 0.25:
		lap = 1
		sprint_checkpoint = 1
	elif prev < n * 0.25 and track_idx > n * 0.75:
		lap = 0
		sprint_checkpoint = 0
	elif sprint_checkpoint > 0 and prev < track_idx:
		var gate := roundi(track.sprint_end * sprint_checkpoint / 4.0)
		if prev < gate and track_idx >= gate:
			sprint_checkpoint += 1
			if sprint_checkpoint == 5:
				mark_finished()
				sprint_completed.emit(self)

func _cross_line() -> void:
	var had_lap := lap > 0
	var lt := race_time - lap_start
	lap += 1
	lap_start = race_time
	halfway = false
	if had_lap:
		last_lap = lt
		if best_lap <= 0.0 or lt < best_lap:
			best_lap = lt
		lap_completed.emit(self, lt)

func mark_finished() -> void:
	if is_finished:
		return
	is_finished = true
	finish_time = race_time
	finished.emit(self)

func reset_to_track() -> void:
	_clear_slide()
	_hiz_yonu = Vector3.ZERO
	var idx := track_idx if track_idx >= 0 else 0
	var limit := minf(5.0, track.half_width_at(idx)-1.2) if track.is_coast() else 5.0
	var t := track.transform_at(idx, clampf(track.lateral_offset(global_position, idx), -limit, limit), 0.6)
	global_transform = t
	linear_velocity = track.tangents[idx] * 8.0
	angular_velocity = Vector3.ZERO
	steer_angle = 0.0
	_upside_time = 0.0
	_stuck_time = 0.0
	_lost_time = 0.0

func _recover(delta: float) -> void:
	if sinav:
		return
	if global_transform.basis.y.dot(Vector3.UP) < 0.35:
		_upside_time += delta
	else:
		_upside_time = 0.0
	# 8.6: birbirine yol veren yapay zekâ araçları kilitlenmesin; gaz basmasa da durup kalan yeniden yola konur
	if not frozen and speed < 1.2 and (in_throttle > 0.5 or ((is_ai or autopilot) and not is_finished and role != "police")):
		_stuck_time += delta
	else:
		_stuck_time = 0.0
	var lat := absf(track.lateral_offset(global_position, track_idx))
	var duvar := track.wall_at(track_idx, track.lateral_offset(global_position, track_idx))
	var off_track := lat > duvar + 3.0
	# 6.0 (sahip: "yola geri dönemiyorsa yolda yeniden belirsin"): bariyerin dışında, yan yatmış ya da yol dışında
	# hareketsiz kalan araç kısa sürede yola geri konur (gaz basılmasa da)
	var tilted := global_transform.basis.y.dot(Vector3.UP) < 0.8
	var bad := (lat > duvar + 0.3) or (tilted and speed < 4.0) or (lat > track.half_width_at(track_idx) + 1.0 and speed < 2.0 and in_throttle < 0.1 and in_brake < 0.1 and not in_handbrake)
	if bad and not frozen and not is_finished:
		_lost_time += delta
	else:
		_lost_time = 0.0
	if _upside_time > 1.4 or _stuck_time > (2.5 if is_ai else 4.0) or off_track or global_position.y < track.points[maxi(track_idx, 0)].y - 5.0 or _lost_time > 2.0:
		reset_to_track()

# ---------------------------------------------------------------- yapay zekâ

var ai_neighbors: Array = []

## Araç içi kamera: sürücü göz hizası (yerel koordinat, gövde ölçeğine göre)
func cockpit_eye() -> Vector3:
	if visual.has("eye") and visual["eye"] != Vector3.ZERO:
		return visual["eye"] - Vector3(0, CarVisual.VISUAL_DROP, 0)
	var body: Dictionary = car_spec.get("body", {})
	var cab: float = body.get("cab", 0.0)
	var top: float = CarVisual._section_at(CarVisual.cabin_sections(body), -0.4 + cab)[2]
	return Vector3(0.38 * body.get("W", 1.0), (top - 0.2) * maxf(body.get("H", 1.0), 0.95) - CarVisual.VISUAL_DROP, (-0.42 + cab) * body.get("L", 1.0))

## Hood camera is ahead of windscreen and above the actual generated deck (body scale included).
var _hood_anchor := Vector3.ZERO
func hood_eye() -> Vector3:
	if _hood_anchor != Vector3.ZERO:
		return _hood_anchor
	if bool(visual.get("model", false)):
		# 8.9.0: GLB gövdeli (eski) araçlar için ayrı kaput noktası
		_hood_anchor = _model_hood_eye()
		return _hood_anchor
	var b: Dictionary = car_spec.get("body", {})
	var cb := CarBody.new(b)
	var z := cb.zb + 0.12
	_hood_anchor = Vector3(0, cb.top_at(z, 0.0).x * cb.hs + 0.36 - CarVisual.VISUAL_DROP, z * cb.L)
	return _hood_anchor

## GLB gövdeli (eski) araçlar: sabit kaput noktası, ön camın önünde (görüntüyle denendi)
func _model_hood_eye() -> Vector3:
	var b: Dictionary = car_spec.get("body", {})
	var h: float = float(b.get("H", 1.0))
	if h >= 1.1:  # arazi/SUV: uzun kaput, yüksek gövde
		return Vector3(0, 1.12 * minf(h, 1.6) - CarVisual.VISUAL_DROP, 1.15 * float(b.get("L", 1.0)))
	# alçak spor gövdeler: ön camın önünde, kaputun ~0,3 m üstü
	return Vector3(0, 1.05 - CarVisual.VISUAL_DROP, 1.15 * float(b.get("L", 1.0)))

## Yolun bu anda istediği dönüş (-1..1, + = sağ); jiroskop yönünü otomatik bulmak için
func road_steer() -> float:
	if track_idx < 0:
		return 0.0
	var ti := track.widx(track_idx + int((8.0 + speed * 0.45) / Track.SPACING))
	var to := track.points[ti] + track.rights[ti] * clampf(track.lateral_offset(global_position, track_idx), -5.0, 5.0) - global_position
	var b := global_transform.basis
	return clampf(-atan2(to.dot(b.x), to.dot(b.z)) * 2.2, -1.0, 1.0)

## Sürüş yardımı (oyuncu): parmak/telefon az çevrildiğinde araç yolun gidişine göre kendini hizalar, duvara yaklaşınca
## içeri döner. Oyuncunun girdisi büyüdükçe yardım azalır (tam çevirmede tamamen oyuncu). GameState.assist 0 kapalı, 1 orta, 2 yüksek.
## Dönüş: s_in cinsinden (AI ile aynı işaret, + = sağa).
func _driving_assist(s_in: float) -> float:
	var level := GameState.assist
	if level <= 0 or track_idx < 0 or speed < 4.0 or in_handbrake or drift_hold:
		return s_in
	var look := int((8.0 + speed * 0.45) / Track.SPACING)
	var ti := track.widx(track_idx + look)
	# Oyuncunun şeridini koru; yol kenarına 1,2 m'den fazla yaklaşma
	var lat := clampf(track.lateral_offset(global_position, track_idx), -5.0, 5.0)
	var target := track.points[ti] + track.rights[ti] * lat
	var to := target - global_position
	var b := global_transform.basis
	var ang := atan2(to.dot(b.x), to.dot(b.z))
	var auto := clampf(-ang * 2.2, -1.0, 1.0)
	var k := 0.45 if level == 1 else 0.8
	var free := 1.0 - clampf(absf(s_in) * 1.6, 0.0, 1.0)
	var out := s_in + auto * k * free
	# Duvar koruması: yolun kenarındayken dışarı doğru çevirme kısılır
	var cur_lat := track.lateral_offset(global_position, track_idx)
	if absf(cur_lat) > 5.4 and signf(out) == signf(-cur_lat) * -1.0:
		out *= 0.4
	return clampf(out, -1.0, 1.0)

func _ai_drive(delta: float) -> void:
	var n := track.count()
	if track_idx < 0:
		return
	var look := int((9.0 + speed * 0.55) / Track.SPACING)
	if track.is_world():
		look = int((8.0 + speed * 0.34) / Track.SPACING)  # uzağa bakınca virajı içerden kesip çime taşıyordu
	var ti := track.widx(track_idx + look)
	# Önündeki araçtan kaçınmak için şerit değiştir
	_ai_avoid = move_toward(_ai_avoid, 0.0, delta * 1.5)
	for other in ai_neighbors:
		if other == self or not is_instance_valid(other):
			continue
		var rel: Vector3 = other.global_position - global_position
		var ahead := rel.dot(global_transform.basis.z)
		var side := rel.dot(global_transform.basis.x)
		var onu := 14.0 if not track.is_world() else clampf(12.0 + (speed - other.speed) * 1.6, 12.0, 34.0)
		# 8.6: basis.x sola bakar; solundaki araçtan sağa kaçılır (eskiden araca doğru kırıyordu)
		if ahead > 0.0 and ahead < onu and absf(side) < 2.6 and speed > other.speed - 2.0:
			_ai_avoid = clampf(_ai_avoid + (1.0 if side > 0.0 else -1.0) * delta * 6.0, -4.5, 4.5)
		elif track.is_world() and absf(ahead) <= 5.6 and absf(side) < 2.9:
			# Yan yana: aralarında yer bırakır, birbirine yaslanıp yavaşlamaz
			_ai_avoid = clampf(_ai_avoid + (1.0 if side > 0.0 else -1.0) * delta * 5.0, -4.5, 4.5)
	var lat := clampf(_ai_lane_target + _ai_avoid, -5.6, 5.6)
	# Virajın iç tarafına doğru hafif çizgi
	var curve_dir := track.tangents[track_idx].cross(track.tangents[track.widx(track_idx + 20)]).y
	lat = clampf(lat + clampf(curve_dir * 18.0, -2.5, 2.5), -5.8, 5.8)
	if track.is_world():
		# 8.6: gündüz pistlerinde ideal çizgi izlenir (şerit payı kadar yanında), çime taşılmaz
		var kenar := track.half_width_at(ti) - 1.7
		var hold := 0.62 if track.layout["id"] == "gt_forest" and race_time < 5.5 else 0.28
		if track.is_coast():
			# Keep three lines until the first braking zone has opened up.
			hold = 1.0 - 0.48 * smoothstep(8.0, 18.0, race_time)
		lat = clampf(track.ideal[ti] * (1.0 - hold) + _ai_lane_target * hold + _ai_avoid, -kenar, kenar)
		var simdi := track.lateral_offset(global_position, track_idx)
		if absf(simdi) > kenar:
			lat -= signf(simdi) * (absf(simdi) - kenar) * 2.0
	if role == "traffic":
		lat = _ai_lane_target + _ai_avoid * 0.6
	var target := track.points[ti] + track.rights[ti] * lat
	# Polis: yakındaki kaçağa doğrudan yönelir (önünü kesmek için biraz ilerisine)
	var chasing := false
	if role == "police" and chase_target != null and is_instance_valid(chase_target):
		var dist := global_position.distance_to(chase_target.global_position)
		if dist < 90.0:
			chasing = true
			target = chase_target.global_position + chase_target.linear_velocity * clampf(dist / 60.0, 0.1, 0.8)
	var to := target - global_position
	var b := global_transform.basis
	var ang := atan2(to.dot(b.x), to.dot(b.z))
	in_steer = clampf(-ang * 2.4, -1.0, 1.0)
	# Hız hedefi
	var vmax := 999.0
	for k in range(0, 18, 3):
		vmax = minf(vmax, track.target_speed[track.widx(track_idx + k * 2)])
	vmax *= ai_skill
	if not track.is_alpine():
		vmax *= sqrt(road_grip)
	# 7.6: tutuşu yüksek araç virajı daha hızlı alır
	if role == "racer":
		vmax *= clampf(sqrt(grip_mult / 1.05), 0.94, 1.08)
	# 7.6: lastik bant — oyuncunun gerisindeyse virajda daha cesur, motor daha güçlü; çok öndeyse biraz yavaşlar
	ai_boost = 1.0
	var behind_m := 0.0
	if is_ai and role == "racer" and rubber_ref != null and is_instance_valid(rubber_ref) and rubber_ref.has_method("progress"):
		behind_m = (float(rubber_ref.call("progress")) - progress()) * Track.SPACING
		if behind_m > 10.0:
			var t := clampf((behind_m - 10.0) / 110.0, 0.0, 1.0) * ai_rubber
			vmax *= 1.0 + 0.09 * t
			ai_boost = 1.0 + 0.25 * t
		elif behind_m < -45.0:
			var t2 := clampf((-behind_m - 45.0) / 160.0, 0.0, 1.0)
			vmax *= 1.0 - 0.05 * t2
			ai_boost = 1.0 - 0.12 * t2
	var takip := false
	var coast := track.is_coast()
	var follow := 5.8 + (minf(speed,60.0)*.06 if coast else 0.)
	# 5.0: önündeki araç şeridi kapatıyorsa ve henüz yanından geçemiyorsa çarpmadan arkasında yavaşla
	if role != "police":
		for other in ai_neighbors:
			if other == self or not is_instance_valid(other):
				continue
			var rel2: Vector3 = other.global_position - global_position
			var ah := rel2.dot(global_transform.basis.z)
			if track.is_world():
				# 8.6: takip mesafesi araç boyundan uzun; hızla yaklaşırken erken keser, arkadan vurup fırlatmaz
				var kapanma := maxf(speed - other.speed, 0.0)
				if (speed > 16.0 or track.layout["id"] == "gt_forest" or coast) and ah > 2.0 and ah < (12.0 if coast else 9.0) + kapanma * 1.3 and absf(rel2.dot(global_transform.basis.x)) < (2.1 if coast else 1.9):
					vmax = minf(vmax, other.speed + (ah - follow) * 0.8)
					takip = true
				continue
			if ah > 2.0 and ah < 10.0 and absf(rel2.dot(global_transform.basis.x)) < 1.7:
				vmax = minf(vmax, other.speed + (ah - 4.0) * 0.8)
	if role == "traffic":
		vmax = minf(vmax * 0.55, 24.0)
	elif role == "police" and chase_target != null and is_instance_valid(chase_target):
		var d2 := global_position.distance_to(chase_target.global_position)
		if d2 > 25.0:
			vmax = maxf(vmax, chase_target.speed + 8.0) * (1.0 if d2 > 60.0 else 0.95)
		if chasing and d2 < 25.0:
			vmax = chase_target.speed + 5.0
	if speed < vmax - 1.5:
		in_throttle = 1.0
		in_brake = 0.0
	elif speed > vmax + (0.8 if takip else 3.0):
		in_throttle = 0.0
		in_brake = clampf((speed - vmax) / 8.0, 0.3, 1.0)
	else:
		in_throttle = 0.45
		in_brake = 0.0
	in_handbrake = false
	# 7.6: rakip nitroyu düzlükte ve viraj çıkışında kullanır (önü açıkken, hız hedefinin altındayken)
	var nitro_need := 0.3 if behind_m > 30.0 else 0.45
	in_nitro = is_ai and not takip and nitro > nitro_need and speed > 14.0 and vmax > speed + 5.0 and absf(in_steer) < 0.22
	if role == "traffic":
		in_nitro = false
	elif role == "police" and chase_target != null and is_instance_valid(chase_target):
		in_nitro = nitro > 0.2 and global_position.distance_to(chase_target.global_position) > 45.0 and absf(in_steer) < 0.3
	if wrong_way_time > 1.0:
		reset_to_track()
