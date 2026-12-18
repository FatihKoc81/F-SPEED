extends SceneTree
## 7.9 otomatik akıcılık testi: sahte kare süreleriyle adaptive_tick'in çözünürlüğü düşürüp geri çıkardığını doğrular.
## Çalıştır: FSPEED_DYNRES=1 godot --headless --path . --script res://tools/dynres_test.gd
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var gs = root.get_node("GameState")
	var vp := root.get_viewport()
	gs.quality = 2
	gs.apply_quality(vp)
	var start: float = vp.scaling_3d_scale
	for i in 30 * 16:  # 16 sn, 30 fps
		gs.adaptive_tick(vp, 1.0 / 30.0)
	var low: float = vp.scaling_3d_scale
	for i in 60 * 60:  # 60 sn, 60 fps
		gs.adaptive_tick(vp, 1.0 / 60.0)
	var back: float = vp.scaling_3d_scale
	print("DYNRES start %.2f low %.2f back %.2f msaa %d" % [start, low, back, vp.msaa_3d])
	print("DYNRES OK" if low < start and absf(back - start) < 0.011 and vp.msaa_3d == gs._dyn_msaa else "DYNRES FAIL")
	quit()
