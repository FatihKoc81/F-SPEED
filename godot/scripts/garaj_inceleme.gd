class_name GarajInceleme
extends Control
## 8.8: 360° araç incelemesi (düşünce F-SPEED Chroma 9.6.0'dan): tam ekran araç, parmakla çevirme, iki parmakla yakınlaştırma,
## hazır açılar, üç stüdyo ışığı ve boya. Garajın kendi sahnesini ve kamerasını kullanır; ayrı sahne kurmaz.
const ACILAR := [["ÖN ÇAPRAZ", -0.72, 0.13], ["YAN", -PI * 0.5, 0.05], ["ARKA ÇAPRAZ", -2.42, 0.13], ["ARKA", PI, 0.08], ["TEPEDEN", -0.95, 0.52], ["ÖN", 0.0, 0.06]]
const ISIKLAR := ["STÜDYO", "BUZ", "GÜN BATIMI"]
var ui  # ana menü (main_menu.gd)
var panel: Control  # garajın normal arayüzü (inceleme açıkken gizli)
var acik := false
var aci := 0
var isik := 0
var yaw := 0.0
var yuk := 0.13
var zum := 1.0
var _hedef_yaw := 0.0
var _parmak := {}
var _ad: Label
var _isik_dg: Button
var _zum_dg: Button
var _aci_dg: Button
var _geri: Button
var _fov := 34.0

func kur(menu, garaj_panel: Control) -> void:
	ui = menu
	panel = garaj_panel
	_fov = ui._cam.fov
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	gui_input.connect(_dokun)
	_ad = ui._label("", 44, Color.WHITE, 900, true)
	_ad.position = Vector2(64, 34)
	_ad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ad)
	_geri = ui._g_btn("‹   GARAJ", 28, Vector2(230, 80), Color(1.0, 0.38, 0.27))
	_geri.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_geri.offset_left = -290
	_geri.offset_right = -60
	_geri.offset_top = 30
	_geri.offset_bottom = 110
	_geri.pressed.connect(func(): goster(false))
	add_child(_geri)
	var s := HBoxContainer.new()
	s.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	s.grow_horizontal = Control.GROW_DIRECTION_BOTH
	s.grow_vertical = Control.GROW_DIRECTION_BEGIN
	s.add_theme_constant_override("separation", 18)
	s.offset_top = -124
	s.offset_bottom = -36
	s.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(s)
	var gri := Color(0.62, 0.70, 0.78)
	var sol: Button = ui._g_btn("‹", 50, Vector2(112, 88), gri)
	_aci_dg = ui._g_btn("AÇI", 25, Vector2(250, 88), Color(0.55, 0.82, 1.0))
	_isik_dg = ui._g_btn(ISIKLAR[0], 25, Vector2(220, 88), Color(1.0, 0.80, 0.55))
	var boya: Button = ui._g_btn("BOYA", 25, Vector2(160, 88), Color(1.0, 0.40, 0.28))
	var jant: Button = ui._g_btn("JANT", 25, Vector2(160, 88), Color(0.80, 0.84, 0.92))
	_zum_dg = ui._g_btn("1×", 25, Vector2(124, 88), Color(0.55, 0.82, 1.0))
	var sag: Button = ui._g_btn("›", 50, Vector2(112, 88), gri)
	sol.pressed.connect(func(): ui._view(-1); _yerlestir())
	sag.pressed.connect(func(): ui._view(1); _yerlestir())
	_aci_dg.pressed.connect(_aci_degis)
	_isik_dg.pressed.connect(func(): isik = (isik + 1) % ISIKLAR.size(); isik_uygula())
	boya.pressed.connect(func(): ui._style("paint"))
	jant.pressed.connect(func(): ui._style("rim"))
	_zum_dg.pressed.connect(func(): _yakinlas(1.35 if zum < 1.24 else (1.8 if zum < 1.65 else 1.0)))
	for b: Button in [sol, _aci_dg, _isik_dg, boya, jant, _zum_dg, sag]:
		s.add_child(b)

func goster(on: bool) -> void:
	acik = on
	visible = on
	panel.visible = not on
	_parmak.clear()
	aci = 0
	yaw = ACILAR[0][1]
	_hedef_yaw = yaw
	yuk = ACILAR[0][2]
	if on:
		_aci_dg.text = ACILAR[aci][0]
		_yakinlas(1.0)
	else:
		zum = 1.0
		ui._cam.fov = _fov
		ui._place_camera()
		ui._drag_yaw = 0.0
	if GameState.pad_active:
		if on:
			_geri.grab_focus()
		else:
			ui._g_focus_card()
	else:
		get_viewport().gui_release_focus()

func _aci_degis() -> void:
	aci = (aci + 1) % ACILAR.size()
	_aci_dg.text = ACILAR[aci][0]
	_hedef_yaw = ACILAR[aci][1]
	yaw = wrapf(yaw, -PI, PI)
	yuk = ACILAR[aci][2]
	_yerlestir()

func _yakinlas(v: float) -> void:
	zum = clampf(v, 0.88, 2.4)
	_zum_dg.text = ("%.1f×" % zum).replace(".", ",")
	_yerlestir()

func _cevir(d: Vector2) -> void:
	yaw += d.x * 0.0055
	_hedef_yaw = yaw
	yuk = clampf(yuk + d.y * 0.0016, -0.02, 0.62)
	_yerlestir()

func _dokun(e: InputEvent) -> void:
	if not acik:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_parmak[e.index] = e.position
		else:
			_parmak.erase(e.index)
	elif e is InputEventScreenDrag:
		if _parmak.size() == 2 and _parmak.has(e.index):
			var p := _parmak.values()
			var once: float = p[0].distance_to(p[1])
			_parmak[e.index] = e.position
			p = _parmak.values()
			if once > 8.0:
				_yakinlas(zum * p[0].distance_to(p[1]) / once)
		else:
			_parmak[e.index] = e.position
			_cevir(e.relative)
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) and e.device != -1 and _parmak.is_empty():
		_cevir(e.relative)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_yakinlas(zum + (0.12 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -0.12))

## Menünün _process'i çağırır: aracın o anki dönüşü
func donus(delta: float) -> float:
	for d in Input.get_connected_joypads():
		var x := Input.get_joy_axis(d, JOY_AXIS_RIGHT_X)
		var y := Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)
		if absf(x) > 0.18 or absf(y) > 0.18:
			_cevir(Vector2(x * delta * 420.0 if absf(x) > 0.18 else 0.0, y * delta * 420.0 if absf(y) > 0.18 else 0.0))
	yaw = lerp_angle(yaw, _hedef_yaw, 1.0 - exp(-delta * 14.0))
	return yaw

func _yerlestir() -> void:
	if not acik:
		return
	var b: Dictionary = CarCatalog.by_id(ui._shown_car_id())["body"]
	var yk := maxf(float(b["H"]) - 1.05, 0.0)
	var oran := get_viewport().get_visible_rect().size.aspect()
	var uz := maxf(8.3 * float(b["L"]) * maxf(1.0, 2.05 / oran), 7.4 + yk * 7.0)
	var gov := 0.58 + yk * 0.75
	ui._cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_fov * 0.5)) / zum))
	var h: Vector3 = ui.CAR_POS + Vector3.UP * gov
	ui._cam.position = h + Vector3(0, sin(yuk), cos(yuk)) * uz
	ui._cam.look_at(h + Vector3.DOWN * 0.10, Vector3.UP)
	_ad.text = "%02d / %02d     %s" % [ui._view_idx + 1, CarCatalog.CARS.size(), CarCatalog.CARS[ui._view_idx]["name"]]

## Stüdyo ışığı: ana ışıklar, arka kontur ve ortam birlikte değişir
func isik_uygula() -> void:
	if _isik_dg:
		_isik_dg.text = ISIKLAR[isik]
	ui.studyo_isigi(isik)
