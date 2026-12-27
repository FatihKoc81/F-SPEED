class_name GarajSeridi
extends RefCounted
## 8.8: garajdaki araç kartları şeridi (F-SPEED Chroma 9.6.0'dan): parmakla akıcı kaydırma, bırakınca süzülme, kısa dokunuşla seçme.
## Olay düğmeden önce yakalanır; kaydırırken yanlışlıkla araç seçilmez.
var ui  # ana menü (main_menu.gd)
var _kim := -1
var _bas := Vector2.ZERO
var _son := Vector2.ZERO
var _basta := 0
var _kart := -1
var _oynadi := false
var _hiz := 0.0
var _an := 0
var _suzul: Tween

func birak() -> void:
	_kim = -1
	_kart = -1
	_hiz = 0.0
	if _suzul and _suzul.is_valid():
		_suzul.kill()

func _bul(p: Vector2) -> int:
	for k in ui._g_cards.size():
		if (ui._g_cards[k][0] as Control).get_global_rect().has_point(p):
			return k
	return -1

func _git(x: float, akarak: bool) -> void:
	var s: ScrollContainer = ui._g_scroll
	var c := s.get_h_scroll_bar()
	var h := clampi(roundi(x), 0, maxi(0, roundi(c.max_value - c.page)))
	if akarak and h != s.scroll_horizontal:
		_suzul = s.create_tween()
		_suzul.tween_property(s, "scroll_horizontal", h, 0.23).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		s.scroll_horizontal = h

func olay(e: InputEvent) -> bool:
	var s: ScrollContainer = ui._g_scroll
	if s == null or not s.is_visible_in_tree() or (ui._clist and ui._clist.visible):
		if _kim != -1:
			birak()
		return false
	if e is InputEventJoypadButton or e is InputEventKey:
		birak()
		return false
	var dokunma := e is InputEventScreenTouch or e is InputEventScreenDrag
	if not dokunma and not (e is InputEventMouseButton or e is InputEventMouseMotion):
		return false
	var p: Vector2 = s.get_canvas_transform().affine_inverse() * e.position
	var icinde := s.get_global_rect().has_point(p)
	var simdi := Time.get_ticks_msec()
	var kim: int = e.index if dokunma else -2
	if not dokunma and e.device == InputEvent.DEVICE_ID_EMULATION:
		return icinde or _kim >= 0
	if e is InputEventMouseButton and e.button_index != MOUSE_BUTTON_LEFT:
		if icinde and e.pressed:
			birak()
			_git(s.scroll_horizontal + (250 if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT] else -250), true)
		return icinde
	var tus := e is InputEventScreenTouch or e is InputEventMouseButton
	if tus and e.pressed:
		if not icinde:
			return false
		if _kim != -1 and _kim != kim:
			return true
		birak()
		_kim = kim
		_bas = p
		_son = p
		_an = simdi
		_basta = s.scroll_horizontal
		_kart = _bul(p)
		_oynadi = false
		return true
	if _kim != kim:
		return icinde and dokunma
	var dx := _bas.x - p.x
	if absf(dx) >= 12.0:
		_oynadi = true
	if _oynadi:
		var adim := _son.x - p.x
		if absf(adim) > 0.5:
			_hiz = clampf(lerpf(_hiz, adim * 1000.0 / maxf(12.0, float(simdi - _an)), 0.62), -3600.0, 3600.0)
			_an = simdi
		_git(_basta + dx, false)
	_son = p
	if tus:
		_kim = -1
		if e.canceled:
			return true
		if _oynadi:
			_git(s.scroll_horizontal + (_hiz * 0.145 if simdi - _an < 94 else 0.0), true)
		elif icinde and _bas.distance_to(p) < 16.0 and _kart >= 0 and _bul(p) == _kart:
			var k := _kart
			_kart = -1
			ui._g_pick(k)
			s.ensure_control_visible(ui._g_cards[k][0])
	return true
