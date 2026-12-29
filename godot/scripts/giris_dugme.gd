class_name GirisDugme
extends Button
## 8.9: açılış resmindeki eğik düğmenin gerçek düğmesi. Resimdeki düğmenin tam üstünde durur; dokunulunca ya da kolla
## seçilince düğmenin kendisi büyüyüp parlar (aynı resimden kesilir), basınca ışığı patlar. Dokunma alanı eğik biçimin kendisidir.
var kose := PackedVector2Array()  # resim pikselinde dört köşe (sol üst, sağ üst, sağ alt, sol alt)
var resim: Texture2D
var renk := Color(0.25, 0.65, 1.0)
var ana := false  # OYNA: kenarı boştayken de nefes alır
var _ac := 0.0
var _bas := 0.0
var _t := 0.0

func kur(k: Array, r: Texture2D, c: Color, a: bool) -> void:
	for p: Vector2 in k:
		kose.append(p)
	resim = r
	renk = c
	ana = a
	var x0 := minf(kose[0].x, kose[3].x)
	var x1 := maxf(kose[1].x, kose[2].x)
	position = Vector2(x0, kose[0].y)
	size = Vector2(x1 - x0, kose[2].y - kose[0].y)
	focus_mode = Control.FOCUS_ALL
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	button_down.connect(func(): _bas = 1.0)

func _has_point(p: Vector2) -> bool:
	# kenarda 10 piksellik pay: parmak ince eğik boşluğa denk gelse de düğme tutar
	if p.y < -14.0 or p.y > size.y + 14.0:
		return false
	var k := clampf(p.y / size.y, 0.0, 1.0)
	var o := position
	return p.x > lerpf(kose[0].x, kose[3].x, k) - o.x - 10.0 and p.x < lerpf(kose[1].x, kose[2].x, k) - o.x + 10.0

func _process(d: float) -> void:
	if not is_visible_in_tree():
		return
	_t += d
	var hedef := 1.0 if (has_focus() and GameState.pad_active) or button_pressed or (is_hovered() and not GameState.pad_active and not DisplayServer.is_touchscreen_available()) else 0.0
	_ac = move_toward(_ac, hedef, d * 7.0)
	_bas = move_toward(_bas, 0.0, d * 3.2)
	z_index = 1 if _ac > 0.0 or _bas > 0.0 else 0
	queue_redraw()

func _draw() -> void:
	var y := smoothstep(0.0, 1.0, _ac)
	var orta := (kose[0] + kose[2]) * 0.5
	if y > 0.001 or _bas > 0.001:
		# düğmenin kendisi, dışındaki ışıkla birlikte biraz büyür ve aydınlanır
		var b := 1.0 + 0.055 * y
		var pay := 13.0
		var dis := [Vector2(-pay * 0.4, -pay), Vector2(pay * 1.6, -pay), Vector2(pay * 0.4, pay), Vector2(-pay * 1.6, pay)]
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		var ts := resim.get_size()
		var olcek := Vector2(ts.x / get_parent().size.x, ts.y / get_parent().size.y)
		for i in 4:
			var q: Vector2 = kose[i] + dis[i]
			pts.append(orta + (q - orta) * b - position)
			uv.append(q * olcek / ts)
		var isik := 1.0 + 0.22 * y + 0.75 * _bas
		draw_colored_polygon(pts, Color(isik, isik, isik, clampf(y * 3.0 + _bas, 0.0, 1.0)), uv, resim)
		_cizgi(orta, b, 0.55 * y + 0.45 * _bas, 9.0, 0.35)
		_cizgi(orta, b, y, 3.0, 1.0)
	elif ana:
		var n := 0.5 + 0.5 * sin(_t * 2.6)
		_cizgi(orta, 1.0, 0.10 + 0.22 * n, 10.0, 0.45)
		_cizgi(orta, 1.0, 0.20 + 0.35 * n, 3.0, 0.9)

func _cizgi(orta: Vector2, b: float, a: float, en: float, k: float) -> void:
	var pts := PackedVector2Array()
	for i in 5:
		pts.append(orta + (kose[i % 4] - orta) * b - position)
	draw_polyline(pts, Color(lerpf(renk.r, 1.0, 0.35), lerpf(renk.g, 1.0, 0.35), lerpf(renk.b, 1.0, 0.35), a * k), en, true)
