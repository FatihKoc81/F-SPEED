class_name RoomLink
extends RefCounted
## Dedicated TLS WebSocket relay; no anonymous public MQTT topic or manual LAN/IP.
const LIMIT := 3072
const RETRY_WINDOW := 18000
var socket := WebSocketPeer.new()
var online := false
var problem := ""
var room := ""
var peer := ""
var hosting := false
var resume := ""
var endpoint := ""
var started := 0
var outage_since := 0
var retry_at := 0
var sent_hello := false
var closing := false
var reconnecting := false
signal message(data: Dictionary)

func connect_room(code: String, uid: String, host: bool) -> void:
	room = code
	peer = uid
	hosting = host
	endpoint = str(ProjectSettings.get_setting("network/fspeed/relay_url",""))
	var test_url := OS.get_environment("FSPEED_RELAY_URL")
	if test_url.begins_with("ws://127.0.0.1:") or test_url.begins_with("wss://"):
		endpoint = test_url
	if not endpoint.begins_with("wss://") and not endpoint.begins_with("ws://127.0.0.1:"):
		problem = "İnternet yarış sunucusu henüz yapılandırılmadı."
		return
	_connect()

func _connect() -> void:
	socket = WebSocketPeer.new()
	socket.inbound_buffer_size = 65536
	socket.outbound_buffer_size = 16384
	online = false
	sent_hello = false
	started = Time.get_ticks_msec()
	var e := socket.connect_to_url(endpoint)
	if e != OK:
		_disconnect()

func _disconnect() -> void:
	online = false
	if closing:
		return
	var now := Time.get_ticks_msec()
	if outage_since == 0:
		outage_since = now
	if resume.is_empty():
		problem = "İnternet yarış sunucusuna bağlanılamadı."
		return
	reconnecting = true
	retry_at = now + 700
	sent_hello = false

func send(data: Dictionary) -> void:
	if not online or socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	var payload := JSON.stringify(data)
	if payload.to_utf8_buffer().size() <= LIMIT and socket.get_current_outbound_buffered_amount() < 8192:
		socket.send_text(payload)

func poll() -> void:
	if closing or not problem.is_empty():
		return
	var now := Time.get_ticks_msec()
	if reconnecting and now-outage_since>RETRY_WINDOW:
		problem = "Yeniden bağlanma süresi doldu."
		return
	if retry_at>0:
		if now<retry_at:
			return
		retry_at=0
		_connect()
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_CLOSED:
		_disconnect()
		return
	if not online and now-started>7000:
		socket.close()
		_disconnect()
		return
	if state != WebSocketPeer.STATE_OPEN:
		return
	if not sent_hello:
		sent_hello=true
		socket.send_text(JSON.stringify({"control":"hello","room":room,"peer":peer,"host":hosting,"resume":resume}))
	for i in mini(socket.get_available_packet_count(),32):
		var packet := socket.get_packet()
		if packet.size()>LIMIT:
			continue
		var obj = JSON.parse_string(packet.get_string_from_utf8())
		if not obj is Dictionary:
			continue
		if obj.get("control")=="error":
			problem=str(obj.get("reason","Odaya erişilemedi.")).left(160)
			return
		if obj.get("control")=="ready":
			var key := str(obj.get("resume",""))
			if key.length()!=64:
				problem="Sunucu kimliği doğrulanamadı."
				return
			resume=key
			online=true
			reconnecting=false
			outage_since=0
		elif online and obj.get("p","")!=peer:
			message.emit(obj)

func shutdown() -> void:
	closing = true
	if online:
		send({"control":"leave"})
		socket.poll()
	socket.close()
	online=false
