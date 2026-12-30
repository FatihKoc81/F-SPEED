class_name RoomLink
extends RefCounted
## MQTT 3.1.1 üzerinden geçici oda. QoS 0, kalıcı mesaj yok. Sunucudan gelen hiçbir içerik kod olarak işlenmez.
const ENDPOINT := "wss://broker.emqx.io:8084/mqtt"
const LIMIT := 3072
var socket := WebSocketPeer.new()
var lan: LanRoom
var online := false
var problem := ""
var topic := ""
var peer := ""
var secret := PackedByteArray()
var pending := PackedByteArray()
var made_contact := false
var next_ping := 0
var crypto := Crypto.new()
## 8.9: internet kısa süre kesilirse oda kapanmaz, 18 sn boyunca yeniden bağlanılır (GPT'nin 8.8.2 denemesindeki fikir)
const YENIDEN := 18000
var started := 0
var yeniden := false
var _kopus := 0
var _dene := 0
var _url := ENDPOINT
signal message(data: Dictionary)

func connect_room(code: String, uid: String, host: bool) -> void:
	peer = uid
	secret = ("fs8-key-" + code).to_utf8_buffer()
	if code.length()==13:
		lan=LanRoom.new()
		lan.open(code,host)
		return
	topic = "fspeed/v8/" + ("fs8-room-" + code).sha256_text().substr(0, 24)
	var custom := OS.get_environment("FSPEED_BROKER")
	if custom.begins_with("wss://") or custom.begins_with("ws://127.0.0.1:"):
		_url = custom
	if not _baglan():
		problem = "Sunucuya bağlantı açılamadı."

func _baglan() -> bool:
	socket = WebSocketPeer.new()
	socket.supported_protocols = PackedStringArray(["mqtt"])
	socket.inbound_buffer_size = 65536
	socket.outbound_buffer_size = 16384
	started = Time.get_ticks_msec()
	made_contact = false
	online = false
	pending.clear()
	return socket.connect_to_url(_url) == OK

## Bağlantı koptu: daha önce odadaysak kısa aralıklarla yeniden dener, süre dolunca vazgeçer
func _koptu(neden: String) -> void:
	var now := Time.get_ticks_msec()
	if _kopus == 0:
		if not online:
			problem = neden
			return
		_kopus = now
	online = false
	if now - _kopus > YENIDEN:
		problem = neden
		return
	yeniden = true
	_dene = now + 900

func _str(s: String) -> PackedByteArray:
	var b := s.to_utf8_buffer()
	var out := PackedByteArray([b.size() >> 8, b.size() & 255])
	out.append_array(b)
	return out

func _send(tag: int, body: PackedByteArray) -> void:
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	var n := body.size()
	var msg := PackedByteArray([tag])
	while n > 127:
		msg.append((n & 127) | 128)
		n = n >> 7
	msg.append(n)
	msg.append_array(body)
	if socket.get_current_outbound_buffered_amount() < 8192:
		socket.put_packet(msg)

func send(data: Dictionary) -> void:
	if not online:
		return
	var body := _str(topic)
	var payload := JSON.stringify(data).to_utf8_buffer()
	if payload.size() > LIMIT - 100:
		return
	var packet := crypto.hmac_digest(HashingContext.HASH_SHA256, secret, payload)
	packet.append_array(payload)
	if lan!=null:
		lan.send(packet)
		return
	body.append_array(packet)
	_send(48, body)

func _verified(packet: PackedByteArray) -> Dictionary:
	if packet.size()<=32 or packet.size()>LIMIT:
		return {}
	var payload := packet.slice(32)
	if not crypto.constant_time_compare(crypto.hmac_digest(HashingContext.HASH_SHA256,secret,payload), packet.slice(0,32)):
		return {}
	var obj = JSON.parse_string(payload.get_string_from_utf8())
	if obj is Dictionary and obj.get("p","") != peer:
		return obj
	return {}

func poll() -> void:
	if lan!=null:
		lan.poll()
		problem=lan.issue
		online=lan.connected()
		if not online:
			return
		for i in mini(lan.socket.get_available_packet_count(),32):
			var packet := lan.socket.get_packet()
			var obj := _verified(packet)
			if obj.is_empty():
				continue
			if lan.host:
				lan.send(packet)
			message.emit(obj)
			if not lan.live:
				return
		return
	var now := Time.get_ticks_msec()
	if _dene > 0:
		if now < _dene:
			return
		_dene = 0
		if not _baglan():
			_koptu("Bağlantı kesildi. İnterneti kontrol edip yeniden dene.")
			return
	socket.poll()
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_koptu("Bağlantı kesildi. İnterneti kontrol edip yeniden dene.")
		return
	if not online and now - started > (6000 if yeniden else 13000):
		socket.close()
		_koptu("Sunucu yanıt vermedi. Biraz sonra yeniden dene.")
		return
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	if not made_contact:
		made_contact = true
		var b := _str("MQTT")
		b.append_array(PackedByteArray([4, 2, 0, 30]))
		b.append_array(_str("fs8-" + peer))
		_send(16, b)
		next_ping = now + 12000
	if online and now >= next_ping:
		_send(192, PackedByteArray())
		next_ping = now + 12000
	for k in mini(socket.get_available_packet_count(), 32):
		pending.append_array(socket.get_packet())
		if pending.size() > 32768:
			problem = "Beklenmeyen ağ paketi."
			return
		while pending.size() >= 2:
			var i := 1
			var length := 0
			var bits := 0
			while true:
				if i >= pending.size():
					return
				var x := pending[i]
				i += 1
				length |= (x & 127) << bits
				if x < 128:
					break
				bits += 7
				if bits > 21:
					problem = "Ağ paketi okunamadı."
					return
			if length > LIMIT:
				problem = "Oda verisi çok büyük."
				return
			if length + i > pending.size():
				break
			var tag := pending[0]
			var body := pending.slice(i, i + length)
			pending = pending.slice(i + length)
			_handle(tag, body)
			if socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
				return

func _handle(tag: int, b: PackedByteArray) -> void:
	if tag == 32 and not online:
		if b.size() != 2 or b[1] != 0:
			problem = "Bağlantı reddedildi."
			return
		var sub := PackedByteArray([0, 1])
		sub.append_array(_str(topic))
		sub.append(0)
		_send(130, sub)
	elif tag == 144:
		online = b.size() == 3 and b[0] == 0 and b[1] == 1 and b[2] == 0
		if not online:
			problem = "Odaya erişilemedi."
		else:
			yeniden = false
			_kopus = 0
	elif tag == 48 and online:
		var prefix := _str(topic)
		var p := prefix.size()
		if b.size() <= p + 32 or b.slice(0, p) != prefix:
			return
		var obj := _verified(b.slice(p))
		if not obj.is_empty():
			message.emit(obj)

func shutdown() -> void:
	if lan!=null:
		lan.close()
		online=false
		return
	if online:
		_send(224, PackedByteArray())
		socket.poll()
	socket.close()
	online = false
