extends SceneTree
## Geliştirici aracı: yarışın açılma süresini ve kare süresini ölçer; iki sürümü aynı makinede kıyaslamak için.
## PIST=0,5 KALITE=0,2 xvfb-run godot --rendering-driver vulkan --rendering-method mobile --path godot --script res://tools/yukle_testi.gd

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	load("res://scripts/title_screen.gd").shown = true
	var gs := root.get_node("GameState")
	gs.set_process(false)
	DisplayServer.window_set_size(Vector2i(960, 432))
	for k in OS.get_environment("KALITE").split(","):
		for ps in OS.get_environment("PIST").split(","):
			gs.quality = int(k)
			gs.track_id = int(ps)
			gs.career_event = -1
			gs.car_id = "stormline"
			var t0 := Time.get_ticks_msec()
			var race: Node = (load("res://scenes/Race.tscn") as PackedScene).instantiate()
			race.set("skip_intro", true)
			root.add_child(race)
			current_scene = race
			var t1 := Time.get_ticks_msec()
			for i in 3:
				await process_frame
			var t2 := Time.get_ticks_msec()
			race.get("player").autopilot = true
			RenderingServer.render_loop_enabled = false
			for i in 500:
				await process_frame
			RenderingServer.render_loop_enabled = true
			for i in 6:
				await process_frame
			var a := Time.get_ticks_usec()
			for i in 24:
				await process_frame
			print("YUKLE surum=%s kalite=%s pist=%s kurulum=%d ms ilk3kare=%d ms kare=%.0f ms cizim=%d ucgen=%d bellek=%.0f MB" % [gs.VERSION_NAME, k, ps, t1 - t0, t2 - t1, (Time.get_ticks_usec() - a) / 24000.0,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6])
			race.queue_free()
			await process_frame
			await process_frame
	quit()
