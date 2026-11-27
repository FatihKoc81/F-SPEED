class_name Speedometer
extends Control
## Yarım daire hız göstergesi: hız yayı, devir, vites, nitro yayı.

var car: RaceCar

func _ready() -> void:
	custom_minimum_size = Vector2(360, 300)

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
	var f := clampf(kmh / 320.0, 0.0, 1.0)
	var col := Color(1.0, 0.34, 0.12).lerp(Color(1.0, 0.1, 0.25), clampf((kmh - 220.0) / 80.0, 0.0, 1.0))
	if f > 0.002:
		draw_arc(c, r, a0, lerpf(a0, a1, f), 96, col, 16, true)
	# Tik işaretleri
	for k in 17:
		var t := float(k) / 16.0
		var a := lerpf(a0, a1, t)
		var dir := Vector2(cos(a), sin(a))
		var major := k % 2 == 0
		draw_line(c + dir * (r - 30), c + dir * (r - (44 if major else 37)), Color(1, 1, 1, 0.7 if major else 0.35), 3 if major else 2, true)
	# Devir (iç yay)
	var rp := clampf((car.rpm - 800.0) / 6800.0, 0.0, 1.0)
	draw_arc(c, r - 58, a0, a1, 64, Color(1, 1, 1, 0.08), 6, true)
	draw_arc(c, r - 58, a0, lerpf(a0, a1, rp), 64, Color(0.43, 0.91, 1.0, 0.9) if rp < 0.86 else Color(1, 0.2, 0.2), 6, true)
	# Nitro (alt yay)
	var na0 := deg_to_rad(60)
	var na1 := deg_to_rad(120)
	draw_arc(c, r + 8, na1, na0, 32, Color(1, 1, 1, 0.12), 9, true)
	draw_arc(c, r + 8, na1, lerpf(na1, na0, car.nitro), 32, Color(0.3, 0.75, 1.0) if not car.nitro_active else Color(1.0, 0.8, 0.3), 9, true)
	var big := GameState.ui_font(900, true)
	var small := GameState.ui_font(700)
	var txt := "%d" % int(round(kmh))
	var ts := big.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 92)
	draw_string(big, c + Vector2(-ts.x * 0.5, 24), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 92, Color.WHITE)
	var u := "KM/SA"
	var us := small.get_string_size(u, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	draw_string(small, c + Vector2(-us.x * 0.5, 58), u, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.7, 0.76, 0.85))
	var g := car.gear_name()
	draw_string(big, c + Vector2(-16, -r * 0.42), g, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(1.0, 0.4, 0.15))
	draw_string(small, c + Vector2(-34, r + 52), "NİTRO", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.6, 0.8, 1.0))
