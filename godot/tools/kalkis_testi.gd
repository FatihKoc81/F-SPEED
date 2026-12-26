extends SceneTree
## Geliştirici aracı: kalkış zamanlaması. Gaza ışığa göre farklı anlarda basılır; 1,5 sn sonraki hız ve nitro yazılır.
## godot --headless --fixed-fps 60 --path godot --script res://tools/kalkis_testi.gd

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	load("res://scripts/title_screen.gd").shown = true
	var gs := root.get_node("GameState")
	gs.set_process(false)
	gs.quality = 0
	for an: float in [-2.0, -0.6, -0.25, -0.1, 0.1, 0.25, 0.5]:
		gs.track_id = 5
		gs.career_event = -1
		gs.car_id = "stormline"
		var race: Node = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
		race.set("skip_intro", true)
		root.add_child(race)
		current_scene = race
		await process_frame
		var p = race.get("player")
		var basi := false
		var t := -1.0
		var bas := 0.0
		for i in 900:
			await physics_frame
			var kalan: float = race.get("_timer") - race.COUNTDOWN if race.get("state") != "racing" else maxf(t, 0.0)
			if not basi and kalan >= an and (race.get("state") == "countdown" or t >= 0.0):
				Input.action_press("throttle")
				basi = true
			if race.get("state") == "racing":
				t = maxf(t, 0.0) + 1.0 / 60.0
				if t >= 1.5:
					break
		print("KALKIS gaz=%+.2f sn durum=%s güç=%.1f nitro=%.2f 1,5 sn sonra hız=%.0f km/s" % [an, race.get("state"), race.get("_kalkis_guc"), p.nitro, p.speed * 3.6])
		Input.action_release("throttle")
		race.queue_free()
		await process_frame
		await process_frame
	quit()
