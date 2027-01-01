class_name Speedometer
extends Control
## Yarım daire hız göstergesi: hız yayı, devir, vites, nitro yayı.

var car: RaceCar

func _ready() -> void:
	custom_minimum_size = Vector2(280, 230)

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	if car == null:
		return
	var c := Vector2(size.x * 0.5, size.y * 0.62)
	var r := minf(size.x, size.y * 1.4) * 0.44
	var a0 := deg_to_rad(150)
	var a1 := deg_to_rad(390)
	draw_circle(c, r + 22, Color(0.02, 0.03, 0.06, 0.62))
	draw_arc(c, r, a0, a1, 96, Color(1, 1, 1, 0.12), 16, true)
	var kmh := car.kmh()
	# Ölçek: normal araçlarda 320, X sınıfında 520 km/s
	var vmax := 320.0 if car.nitro_top * 3.6 < 400.0 else 520.0
	var f := clampf(kmh / vmax, 0.0, 1.0)
	var col := Color(1.0, 0.34, 0.12).lerp(Color(1.0, 0.1, 0.25), clampf((kmh - vmax * 0.69) / (vmax * 0.25), 0.0, 1.0))
	if f > 0.002:
		draw_arc(c, r, a0, lerpf(a0, a1, f), 96, col, 16, true)
	# Tik işaretleri
	for k in 17:
		var t := float(k) / 16.0
		var a := lerpf(a0, a1, t)
		var dir := Vector2(cos(a), sin(a))
		var major := k % 2 == 0
		draw_line(c + dir * (r * 0.8), c + dir * (r * (0.7 if major else 0.75)), Color(1, 1, 1, 0.7 if major else 0.35), 3 if major else 2, true)
	# Devir (iç yay)
	var rp := clampf((car.rpm - 800.0) / 6800.0, 0.0, 1.0)
	draw_arc(c, r * 0.6, a0, a1, 64, Color(1, 1, 1, 0.08), 6, true)
	draw_arc(c, r * 0.6, a0, lerpf(a0, a1, rp), 64, Color(0.43, 0.91, 1.0, 0.9) if rp < 0.86 else Color(1, 0.2, 0.2), 6, true)
	# Nitro (alt yay)
	var na0 := deg_to_rad(60)
	var na1 := deg_to_rad(120)
	draw_arc(c, r + 8, na1, na0, 32, Color(1, 1, 1, 0.12), 9, true)
	draw_arc(c, r + 8, na1, lerpf(na1, na0, car.nitro), 32, Color(0.3, 0.75, 1.0) if not car.nitro_active else Color(1.0, 0.8, 0.3), 9, true)
	# Vites ışıkları (Shift tarzı): devir yükseldikçe yeşil → sarı → kırmızı, sınırda yanıp söner
	var rf := car.rpm_frac() if car.is_manual() else rp
	var leds := 7
	for k in leds:
		var on := rf > 0.6 + 0.05 * k
		var lc := Color(0.2, 1.0, 0.4) if k < 3 else (Color(1.0, 0.85, 0.2) if k < 5 else Color(1.0, 0.2, 0.2))
		if rf > 0.95:
			lc = Color(1.0, 0.2, 0.2) if int(Time.get_ticks_msec() / 70) % 2 == 0 else Color(0.3, 0.05, 0.05)
		var pos := c + Vector2((k - (leds - 1) * 0.5) * r * 0.2, -r - 34)
		draw_circle(pos, r * 0.06, lc if on or rf > 0.95 else Color(1, 1, 1, 0.1))
	var big := GameState.ui_font(900, true)
	var small := GameState.ui_font(700)
	var txt := "%d" % int(round(kmh))
	var bs := int(r * 0.62)
	var ts := big.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, bs)
	draw_string(big, c + Vector2(-ts.x * 0.5, bs * 0.26), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, bs, Color.WHITE)
	var u := "KM/SA"
	var ss := int(r * 0.15)
	var us := small.get_string_size(u, HORIZONTAL_ALIGNMENT_LEFT, -1, ss)
	draw_string(small, c + Vector2(-us.x * 0.5, r * 0.4), u, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, Color(0.7, 0.76, 0.85))
	var g := car.gear_name()
	if car.track != null and (car.track.is_coast() or car.track.is_alpine()):
		draw_circle(c + Vector2(0,-r*0.6), r*0.213, Color(0.03,0.05,0.08,0.94))
		draw_string(big,c + Vector2(-r*0.25,-r*0.49),g,HORIZONTAL_ALIGNMENT_CENTER,r*0.5,int(r*0.325),Color(1,0.56,0.28))
		return
	draw_string(big, c + Vector2(-r * 0.1, -r * 0.5), g, HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.3), Color(1.0, 0.4, 0.15))
	draw_string(small, c + Vector2(-r * 0.24, r + r * 0.36), "NİTRO", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.13), Color(0.6, 0.8, 1.0))
