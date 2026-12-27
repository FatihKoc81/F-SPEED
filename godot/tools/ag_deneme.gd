extends Node
## Geliştirici aracı: yalnız sanal telefon denemesinde otomatik yüklenir (garaj86.yml [emu]); güvenli bağlantı telefonda kuruluyor mu?

func _ready() -> void:
	for tur in 4:
		for hedef in [["github", "https://api.github.com/repos/FatihKoc81/F-SPEED/releases?per_page=1"], ["google", "https://www.google.com/generate_204"]]:
			await _http(tur, hedef[0], hedef[1])
		await _ws(tur, "wss://broker.emqx.io:8084/mqtt")
		await get_tree().create_timer(8.0).timeout

func _http(tur: int, ad: String, url: String) -> void:
	var h := HTTPRequest.new()
	h.timeout = 40.0
	add_child(h)
	var t := Time.get_ticks_msec()
	h.request(url, ["User-Agent: F-SPEED"])
	var r: Array = await h.request_completed
	print("AGDENEME tur=%d %s sonuc=%d kod=%d bayt=%d sure=%d" % [tur, ad, r[0], r[1], (r[3] as PackedByteArray).size(), Time.get_ticks_msec() - t])
	h.queue_free()

func _ws(tur: int, url: String) -> void:
	var w := WebSocketPeer.new()
	w.supported_protocols = PackedStringArray(["mqtt"])
	var t := Time.get_ticks_msec()
	var e := w.connect_to_url(url)
	while Time.get_ticks_msec() - t < 30000 and w.get_ready_state() == WebSocketPeer.STATE_CONNECTING:
		w.poll()
		await get_tree().process_frame
	print("AGDENEME tur=%d oda hata=%d durum=%d kapanis=%d sure=%d" % [tur, e, w.get_ready_state(), w.get_close_code(), Time.get_ticks_msec() - t])
	w.close()
