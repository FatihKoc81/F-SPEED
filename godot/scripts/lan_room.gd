class_name LanRoom
extends RefCounted
## Yakındaki cihazlar, aynı özel IPv4 ağında doğrudan oynar.
## 8 rastgele karakter + 5 karakter yerel adres. İnternete oda duyurusu yapılmaz.
const CHARS := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
const PORT := 34891
const UNKNOWN := -1
const TEST := 33554431
var socket := ENetMultiplayerPeer.new()
var host := false
var live := false
var issue := ""
var address := ""
var start := 0

static func _test_loop() -> bool:
	return OS.has_feature("editor") and OS.get_environment("FSPEED_TEST_LAN")=="1"

static func _number(ip: String) -> int:
	if not ip.is_valid_ip_address() or ip.contains(":"):
		return UNKNOWN
	var oct := ip.split(".")
	if oct.size() != 4:
		return UNKNOWN
	var a := int(oct[0])
	var b := int(oct[1])
	var cd := 256*int(oct[2]) + int(oct[3])
	if a==10:
		return (b<<16) + cd
	if a==192 and b==168:
		return 16777216+cd
	if a==172 and b>=16 and b<32:
		return 16842752+((b-16)<<16)+cd
	return UNKNOWN

static func _encode(number: int) -> String:
	var s := ""
	for i in 5:
		s=CHARS[number&31]+s
		number=number>>5
	return s

static func local_suffix() -> String:
	if _test_loop():
		return _encode(TEST)
	var other := UNKNOWN
	for net in IP.get_local_interfaces():
		var name := str(net.get("name","")).to_lower()
		if name.begins_with("tun") or name.begins_with("rmnet") or name.begins_with("pdp_ip"):
			continue
		for ip in net.get("addresses",[]):
			var n := _number(str(ip))
			if n<0:
				continue
			if name.begins_with("wl") or name.begins_with("wif") or name=="en0":
				return _encode(n)
			if other<0:
				other=n
	return _encode(other) if other>=0 else ""

static func unpack_address(code:String) -> String:
	if code.length()!=13:
		return ""
	var n := 0
	for c in code.right(5):
		var i := CHARS.find(c)
		if i<0:
			return ""
		n=(n<<5)+i
	if n==TEST and _test_loop():
		return "127.0.0.1"
	var tail := "%d.%d"%[(n>>8)&255,n&255]
	if n<16777216:
		return "10.%d."%(n>>16)+tail
	if n<16842752:
		return "192.168."+tail
	if n<17891328:
		return "172.%d."%(((n-16842752)>>16)+16)+tail
	return ""

func open(code:String, hosting:bool) -> void:
	host=hosting
	address=unpack_address(code)
	if address.is_empty():
		issue="Wi-Fi oda kodu geçersiz."
		return
	start=Time.get_ticks_msec()
	var err := OK
	if hosting:
		socket.set_bind_ip(address)
		err=socket.create_server(PORT,3,1)
	else:
		err=socket.create_client(address,PORT,1)
	if err!=OK:
		issue="Wi-Fi bağlantısı açılamadı. Ağı kontrol et."
		return
	live=true

func connected() -> bool:
	return live and socket.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED

func poll() -> void:
	if not live:
		return
	socket.poll()
	if socket.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED or (not connected() and Time.get_ticks_msec()-start>10500):
		issue="Odaya ulaşılamadı. Aynı Wi-Fi ağına bağlanın."

func send(packet: PackedByteArray) -> void:
	if not connected():
		return
	socket.set_target_peer(0 if host else 1)
	socket.transfer_mode=MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	socket.put_packet(packet)

func close() -> void:
	if live:
		socket.close()
	live=false
