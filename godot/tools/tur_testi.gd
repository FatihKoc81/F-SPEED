extends SceneTree
## Geliştirici aracı: yarışı görüntüsüz sürer; tur süresi, yoldan çıkma ve takılmayı yazar.
## PIST=5,6 SURE=180 ARABA=stormline godot --headless --fixed-fps 60 --path godot --script res://tools/tur_testi.gd

func _initialize() -> void:
	call_deferred("_run")

func _env(n: String, d: String) -> String:
	var v := OS.get_environment(n)
	return v if v != "" else d

func _run() -> void:
	load("res://scripts/title_screen.gd").shown = true
	var gs := root.get_node("GameState")
	gs.set_process(false)
	gs.quality = 0
	for ps in _env("PIST", "5").split(","):
		for ar in _env("ARABA", "stormline").split(","):
			gs.track_id = int(ps)
			gs.career_event = -1
			gs.car_id = ar
			var race: Node = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
			race.set("skip_intro", true)
			root.add_child(race)
			current_scene = race
			await process_frame
			var p = race.get("player")
			p.autopilot = true
			p.sanal_oyuncu = _env("SANAL", "0") == "1"  # 8.7: otomatik sürücü oyuncu fiziğiyle (arkadan kayış) sürer
			var enkay := 0.0
			var kaysn := 0.0
			var asiri := false
			var iz := 0
			var cim := {}
			var hiz := {}
			var tak := {}
			var yat := {}
			var onceki := {}
			var saniye := {}
			var arac: Array = race.find_children("*", "VehicleBody3D", true, false)
			for i in int(float(_env("SURE", "150")) * 60.0):
				await process_frame
				# Ani hız kaybı: nerede, neye değiyor
				for c in arac:
					var o: float = float(onceki.get(c, 0.0))
					if o - c.speed > 5.0:
						var kim := ""
						for t in c.get_colliding_bodies():
							kim += str(t.name) + "/" + (str(t.get_parent().name) if t.get_parent() else "") + " "
						print("  DURDU %s t=%.1f idx=%d %.0f>%.0f km/s yan=%.1f yuk=%.2f y=%.1f degen=[%s] poz=%s" % [c.name, i / 60.0, c.track_idx, o * 3.6, c.speed * 3.6, p.track.lateral_offset(c.global_position, maxi(c.track_idx, 0)), (c.global_position - p.track.points[maxi(c.track_idx, 0)]).y, c.global_position.y, kim, str(c.global_position.round())])
					onceki[c] = c.speed
					# Tam gazda hız kaybı: 1 sn'de bir neden
					if i % 60 == 0:
						var e: float = float(saniye.get(c, 0.0))
						if i > 900 and c.in_throttle > 0.9 and c.in_brake < 0.05 and e > 15.0 and c.speed < e - 0.9:
							var kim3 := ""
							for t in c.get_colliding_bodies():
								kim3 += str(t.name) + " "
							var tek := ""
							for w in c.wheels:
								tek += "%d/%.2f " % [int(w.is_in_contact()), w.get_skidinfo()]
							print("  KAYIP %s t=%d idx=%d %.0f>%.0f km/s motor=%.0f fren=%.1f teker=%s yan=%.1f yanhiz=%.1f don=%.2f yuk=%.2f burun=%.2f yatma=%.2f hedef=%.0f nitro=%s degen=[%s]" % [c.name, i / 60, c.track_idx, e * 3.6, c.speed * 3.6, c.engine_force, c.brake, tek, p.track.lateral_offset(c.global_position, maxi(c.track_idx, 0)), c.lateral_speed, c.angular_velocity.y, (c.global_position - p.track.points[maxi(c.track_idx, 0)]).y, c.global_transform.basis.z.y, c.global_transform.basis.x.y, p.track.target_speed[maxi(c.track_idx, 0)] * 3.6, str(c.get("nitro_active")), kim3])
						saniye[c] = c.speed
					# Yavaş kalan araç: 2 sn'de bir neden
					if i > 600 and i % 120 == 0 and c.speed < 11.0 and not c.is_finished:
						var kim2 := ""
						for t in c.get_colliding_bodies():
							kim2 += str(t.name) + " "
						print("  YAVAŞ %s t=%d idx=%d %.0f km/s gaz=%.1f fren=%.1f dir=%.2f yan=%.1f yuk=%.2f yatma=%.2f dik=%.2f hedef=%.0f degen=[%s]" % [c.name, i / 60, c.track_idx, c.speed * 3.6, c.in_throttle, c.in_brake, c.steer_angle, p.track.lateral_offset(c.global_position, maxi(c.track_idx, 0)), (c.global_position - p.track.points[maxi(c.track_idx, 0)]).y, c.global_transform.basis.x.y, c.global_transform.basis.y.y, p.track.target_speed[maxi(c.track_idx, 0)] * 3.6, kim2])
				enkay = maxf(enkay, rad_to_deg(absf(p.kay_aci)))
				if _env("KAYDIR", "0") == "1":  # virajlarda DRİFT tuşuna basan sürücü; film için kayış anlarını yazar
					if p.kay_mod == 0 and absf(p.in_steer) > 0.22 and p.speed > 18.0:
						p.kay_yon = signf(p.in_steer)
						p.kay_mod = 2
					if i % 30 == 0 and rad_to_deg(p.kay_aci) > 12.0:
						print("KAYAN pist=%s %s t=%.1f aci=%.0f hiz=%.0f" % [p.track.layout["id"], ar, i / 60.0, rad_to_deg(p.kay_aci), p.speed * 3.6])
				var kd := absf(p.kay_aci) > deg_to_rad(34.0)
				if kd and (not asiri or i % 10 == 0) and iz < 60:  # 8.7: aşırı açı: neden açıldı
					iz += 1
					var kim4 := ""
					for t in p.get_colliding_bodies():
						kim4 += str(t.name) + " "
					print("  ACI t=%.2f idx=%d hiz=%.0f aci=%.0f hedef=%.0f w=%.2f mod=%d duvar=%.2f arac=%.2f dir=%.2f gaz=%.1f fren=%.1f cim=%.1f yan=%.1f don=%.2f degen=[%s]" % [i / 60.0, p.track_idx, p.speed * 3.6, rad_to_deg(p.kay_aci), rad_to_deg(p.kay_hedef), p.kay_w, p.kay_mod, p.wall_time, p.car_touch_time, p.in_steer, p.in_throttle, p.in_brake, p.cimde, p.track.lateral_offset(p.global_position, maxi(p.track_idx, 0)), p.angular_velocity.y, kim4])
				asiri = kd
				if absf(p.kay_aci) > 0.13:
					kaysn += 1.0 / 60.0
				if i % 6:
					continue
				for c in arac:
					var ad := str(c.name)
					if absf(p.track.lateral_offset(c.global_position, maxi(c.track_idx, 0))) > p.track.road_w * 0.5 - 0.6:
						cim[ad] = float(cim.get(ad, 0.0)) + 0.1
					if c.speed < 2.0 and i > 600 and not c.is_finished:
						tak[ad] = float(tak.get(ad, 0.0)) + 0.1
					yat[ad] = maxf(float(yat.get(ad, 0.0)), rad_to_deg(absf(asin(clampf(c.global_transform.basis.x.y, -1.0, 1.0)))))
					hiz[ad] = maxf(float(hiz.get(ad, 0.0)), c.speed * 3.6)
				if i % 300 == 0 and OS.get_environment("AYRINTI") != "":
					print("  t=%d idx=%d hiz=%.0f hedef=%.0f gaz=%.1f fren=%.1f vites=%s y=%.1f yan=%.1f" % [i / 60, p.track_idx, p.speed * 3.6, p.track.target_speed[p.track_idx] * 3.6, p.in_throttle, p.in_brake, str(p.get("gear")), p.global_position.y, p.track.lateral_offset(p.global_position, p.track_idx)])
			for c in arac:
				var ad := str(c.name)
				print("TUR pist=%s %s %s ilerleme=%.0f m tur=%.2f çimde=%.1f sn takıldı=%.1f sn en yüksek=%.0f km/s yatma=%.0f°" % [p.track.layout["id"], ar if c == p else "", ad, float(c.progress()) * 2.0, float(gs.track_bests.get(p.track.layout["id"], [0.0, 0.0])[0]), cim.get(ad, 0.0), tak.get(ad, 0.0), hiz.get(ad, 0.0), yat.get(ad, 0.0)])
			print("KAYMA pist=%s %s en büyük=%.0f° kayarak=%.1f sn" % [p.track.layout["id"], ar, enkay, kaysn])
			race.queue_free()
			await process_frame
			await process_frame
	quit()
