class_name CarCatalog
extends RefCounted
## Özgün araç kataloğu ve garaj parçaları. Hiçbiri gerçek marka/model değildir; ultra lüks süper/hiper otomobil
## sınıfından ilham alan F-SPEED tasarımlarıdır (sahip 2026-12-13: "lüks otomobil yenileme", 10 araç; 5.0: +performans sedanı, +lüks SUV = 12).
##
## stats: top (m/s, nitrosuz son hız), power (motor kuvveti), grip (lastik tutuşu çarpanı), steer (direksiyon çarpanı),
##        nitro (nitro kuvveti çarpanı), mass (kg), kw (motor gücü, ivmeyi belirler), aero (hava direnci çarpanı),
##        tank (nitro deposu çarpanı).
## body (CarBody): L/W/H ölçek, cab (kabin ileri-geri kayması), cab_h (kabin yüksekliği), cab_len, nose, tail, wing (0/1/2).
## Kimlik (her araca özgü): head (far: 0 LED bıçak, 1 dörtlü projektör, 2 Y pençe, 3 oval, 4 ince lüks, 5 tam genişlik bant),
##        rear (stop: 0 tam bant, 1 ayrık blok, 2 C/Y, 3 yuvarlak çift, 4 ince lüks), grille (0 yok, 1 dik krom ızgara,
##        2 orta at nalı), rim (jant: 0 çift kol, 1 örgü, 2 türbin, 3 çok kollu, 4 yarış tek somun, 5 aero disk),
##        ex (egzoz: 0 orta çift, 1 dörtlü yan, 2 yüksek orta, 3 yok/elektrik, 4 orta dörtlü), fins (difüzör kanatçığı),
##        fin (köpek balığı yüzgeci), scoop (tavan hava alığı), vents (kaput panjurları), splitter (ön ayırıcı derinliği),
##        eng (motor sesi: cyl silindir, 0 = elektrik; pitch; growl).

const CARS := [
	{"id": "falcon", "paint": 0, "name": "FALCON R", "class": "C", "price": 0,
		"desc": "Yüksek performanslı arkadan motorlu coupe. Dengeli, çevik, her pistte güvenilir.",
		"stats": {"kw": 320.0, "top": 76.0, "power": 7400.0, "grip": 1.08, "steer": 1.08, "nitro": 1.0, "mass": 1420.0},
		"body": {"model": "falcon", "L": 0.96, "W": 1.0, "H": 0.98, "cab": 0.02, "cab_h": 0.98, "nose": 0.05, "tail": 0.05, "wing": 1,
			"head": 3, "rear": 0, "grille": 0, "rim": 0, "ex": 0, "fins": 4, "splitter": 0.3,
			"eng": {"cyl": 6, "pitch": 1.1, "growl": 0.5}}},
	{"id": "eclipse", "paint": 3, "name": "ECLIPSE V8", "class": "B", "price": 45000,
		"desc": "Orta motorlu, çift turbo V8 süper otomobil. Modern, keskin ve çok güçlü.",
		"stats": {"kw": 470.0, "top": 83.0, "power": 8400.0, "grip": 1.1, "steer": 1.06, "nitro": 1.1, "mass": 1450.0},
		"body": {"model": "eclipse", "L": 0.99, "W": 1.05, "H": 0.9, "cab": 0.28, "cab_h": 0.87, "nose": 0.12, "tail": 0.06, "wing": 1,
			"head": 0, "rear": 1, "grille": 0, "rim": 2, "ex": 2, "fins": 5, "splitter": 0.4,
			"eng": {"cyl": 8, "pitch": 1.15, "growl": 0.7}}},
	{"id": "sovereign", "paint": 5, "name": "SOVEREIGN S", "class": "B", "price": 55000,
		"desc": "Dört kapılı performans sedanı. Uzun aks mesafesi, çift turbo V8, ailece pist günü.",
		"stats": {"kw": 460.0, "top": 82.0, "power": 8500.0, "grip": 1.04, "steer": 1.0, "nitro": 1.05, "mass": 1820.0},
		"body": {"model": "sovereign", "L": 1.0, "W": 1.03, "H": 1.06, "cab": -0.1, "cab_h": 1.04, "cab_len": 1.1, "nose": 0.0, "tail": 0.12, "wing": 1,
			"box": 0.45, "doors": 4, "head": 4, "rear": 1, "grille": 1, "rim": 3, "ex": 1, "fins": 3, "splitter": 0.2,
			"eng": {"cyl": 8, "pitch": 1.0, "growl": 0.65}}},
	{"id": "imperial", "paint": 8, "name": "IMPERIAL S", "class": "B", "price": 70000,
		"desc": "Uzun kaputlu, önden motorlu prestij spor otomobili. V12'nin asil sesi, rahat ve hızlı.",
		"stats": {"kw": 450.0, "top": 82.0, "power": 8600.0, "grip": 1.04, "steer": 0.98, "nitro": 1.05, "mass": 1690.0},
		"body": {"model": "imperial", "L": 1.0, "W": 1.04, "H": 0.97, "cab": -0.3, "cab_h": 0.95, "cab_len": 0.95, "nose": 0.06, "tail": 0.02, "wing": 0,
			"head": 1, "rear": 2, "grille": 2, "rim": 3, "ex": 1, "fins": 3, "splitter": 0.25,
			"eng": {"cyl": 12, "pitch": 0.95, "growl": 0.45}}},
	{"id": "summit", "paint": 10, "name": "SUMMIT X", "class": "A", "price": 85000,
		"desc": "Lüks performans SUV. Yüksek oturuş, büyük jantlar, ağır ama V8 ile şaşırtıcı hızlı.",
		"stats": {"kw": 520.0, "top": 80.0, "power": 9400.0, "grip": 0.98, "steer": 0.9, "nitro": 1.1, "mass": 2300.0},
		"body": {"model": "summit", "L": 1.02, "W": 1.08, "H": 1.16, "cab": -0.1, "cab_h": 1.55, "cab_len": 1.15, "nose": 0.0, "tail": 0.12, "wing": 0,
			"box": 1.0, "ws": 1.12, "doors": 4, "head": 5, "rear": 4, "grille": 1, "rim": 1, "ex": 1, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.8, "growl": 0.6}}},
	{"id": "noctis", "paint": 10, "name": "NOCTIS GT", "class": "A", "price": 100000,
		"desc": "Lüks grand tourer. Uzun fastback çatı, 2+2 kabin, kıtalar arası hız için V8.",
		"stats": {"kw": 530.0, "top": 86.0, "power": 9200.0, "grip": 1.08, "steer": 0.98, "nitro": 1.1, "mass": 1760.0},
		"body": {"model": "noctis", "L": 1.02, "W": 1.05, "H": 0.97, "cab": -0.16, "cab_h": 0.97, "cab_len": 1.08, "nose": 0.05, "tail": 0.03, "wing": 0,
			"head": 0, "rear": 0, "grille": 1, "rim": 1, "ex": 4, "fins": 3, "splitter": 0.2,
			"eng": {"cyl": 8, "pitch": 0.85, "growl": 0.85}}},
	{"id": "phantom", "paint": 5, "name": "PHANTOM GT", "class": "A", "price": 130000,
		"desc": "Elektrikli premium grand tourer. Sessiz, ağır, krom ızgaralı ve anında torklu.",
		"stats": {"kw": 480.0, "top": 80.0, "power": 9800.0, "grip": 1.0, "steer": 0.92, "nitro": 1.15, "mass": 2250.0},
		"body": {"model": "phantom", "L": 1.05, "W": 1.08, "H": 1.1, "cab": -0.32, "cab_h": 1.02, "cab_len": 1.12, "nose": -0.06, "tail": -0.02, "wing": 0,
			"head": 4, "rear": 4, "grille": 1, "rim": 3, "ex": 3, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 0, "pitch": 0.7, "growl": 0.0}}},
	{"id": "vortex", "paint": 4, "name": "VORTEX RS", "class": "S", "price": 165000,
		"desc": "Pist odaklı yarış otomobili. Kuğu boyunlu dev kanat, hafif gövde, en yüksek viraj tutuşu.",
		"stats": {"kw": 390.0, "top": 84.0, "power": 8200.0, "grip": 1.3, "steer": 1.16, "nitro": 1.0, "mass": 1440.0},
		"body": {"model": "vortex", "L": 0.96, "W": 1.04, "H": 0.97, "cab": 0.02, "cab_h": 0.97, "nose": 0.08, "tail": 0.06, "wing": 2,
			"head": 3, "rear": 0, "grille": 0, "rim": 4, "ex": 0, "fins": 6, "vents": true, "splitter": 0.5,
			"eng": {"cyl": 6, "pitch": 1.35, "growl": 0.35}}},
	{"id": "venom", "paint": 2, "name": "VENOM X", "class": "S", "price": 210000,
		"desc": "Agresif aerodinamik süper otomobil. Kama burun, Y farlar, çığlık atan V12.",
		"stats": {"kw": 740.0, "top": 94.0, "power": 11000.0, "grip": 1.18, "steer": 1.05, "nitro": 1.2, "mass": 1550.0},
		"body": {"model": "venom", "L": 1.0, "W": 1.1, "H": 0.86, "cab": 0.35, "cab_h": 0.81, "nose": 0.18, "tail": 0.1, "wing": 1,
			"head": 2, "rear": 2, "grille": 0, "rim": 2, "ex": 2, "fins": 5, "vents": true, "splitter": 0.45,
			"eng": {"cyl": 12, "pitch": 1.3, "growl": 0.55}}},
	{"id": "velocity", "paint": 6, "name": "VELOCITY Z", "class": "S", "price": 260000,
		"desc": "Aerodinamik yarış canavarı. Tavan hava alığı, köpek balığı yüzgeci, dev kanat.",
		"stats": {"kw": 900.0, "top": 100.0, "power": 13000.0, "grip": 1.26, "steer": 1.02, "nitro": 1.4, "mass": 1420.0, "aero": 0.65, "tank": 1.4},
		"body": {"model": "velocity", "L": 1.02, "W": 1.1, "H": 0.82, "cab": 0.28, "cab_h": 0.79, "nose": 0.16, "tail": 0.08, "wing": 2,
			"head": 0, "rear": 3, "grille": 0, "rim": 4, "ex": 2, "fins": 7, "fin": true, "scoop": true, "vents": true, "splitter": 0.55,
			"eng": {"cyl": 8, "pitch": 1.55, "growl": 0.4}}},
	{"id": "aurelion", "paint": 1, "name": "AURELION V12", "class": "X", "price": 330000,
		"desc": "Ultra lüks hiper otomobil. At nalı ızgara, dörtlü farlar, düzlükte 450 km/s üstü.",
		"stats": {"kw": 1100.0, "top": 115.0, "power": 20000.0, "grip": 1.22, "steer": 0.96, "nitro": 2.3, "mass": 1950.0, "aero": 0.45, "tank": 2.0},
		"body": {"model": "aurelion", "L": 1.03, "W": 1.12, "H": 0.9, "cab": 0.1, "cab_h": 0.86, "nose": 0.08, "tail": 0.06, "wing": 1,
			"head": 1, "rear": 0, "grille": 2, "rim": 3, "ex": 4, "fins": 5, "splitter": 0.35,
			"eng": {"cyl": 16, "pitch": 0.9, "growl": 0.75}}},
	{"id": "titanium", "paint": 7, "name": "TITANIUM ONE", "class": "X", "price": 400000,
		"desc": "Geleceğin elektrikli hiper otomobili. Tam genişlik ışık bandı, aero jantlar, nitroyla 500 km/s.",
		"stats": {"kw": 1250.0, "top": 122.0, "power": 23000.0, "grip": 1.28, "steer": 1.0, "nitro": 2.6, "mass": 1380.0, "aero": 0.4, "tank": 2.2},
		"body": {"model": "titanium", "L": 1.04, "W": 1.12, "H": 0.8, "cab": 0.32, "cab_h": 0.74, "nose": 0.2, "tail": 0.1, "wing": 2,
			"head": 5, "rear": 0, "grille": 0, "rim": 5, "ex": 3, "fins": 6, "fin": true, "splitter": 0.5,
			"eng": {"cyl": 0, "pitch": 1.2, "growl": 0.0}}},
]

## 5.0: tekerlek yarıçapı (SUV'de büyük; fizik ve görsel aynı değeri kullanır)
static func wheel_r(body: Dictionary) -> float:
	return 0.35 * float(body.get("ws", 1.0))

## 5.0: garaj için 0-100 km/s süresi (güç sınırlı ivme + lastik tutuşu sınırı + hava direnci, 0,01 s adımlarla)
static func zero_to_100(st: Dictionary) -> float:
	var m := float(st.get("mass", 1500.0))
	var p := float(st.get("kw", 300.0)) * 1000.0 * 0.86
	var a_grip := 9.81 * float(st.get("grip", 1.0)) * 0.92
	var top := float(st.get("top", 80.0))
	var k := p / pow(top, 3.0)
	var v := 0.0
	var t := 0.0
	while v < 27.78 and t < 30.0:
		var a := minf(a_grip, p / (m * maxf(v, 1.0))) - k * v * v / m
		v += a * 0.01
		t += 0.01
	return t + 0.25

## 5.0: 100 km/s'ten durma mesafesi (m)
static func brake_100(st: Dictionary) -> float:
	return 27.78 * 27.78 / (2.0 * 9.81 * float(st.get("grip", 1.0)) * 1.12 * (0.85 + 0.15 * float(st.get("brake", 1.0))))

## 4.4: eski kayıtlardaki araç kimlikleri → yeni filo (sahip olunan araç ve parça seviyeleri taşınır)
const LEGACY := {"kivilcim": "falcon", "ruzgar": "noctis", "toz": "vortex", "boga": "eclipse", "golge": "vortex",
	"yildirim": "eclipse", "sahin": "venom", "akinci": "imperial", "kasirga": "velocity", "titan": "phantom",
	"efsane": "titanium", "mermi": "aurelion", "simsek": "titanium"}

const RIMS := [
	{"name": "GÜMÜŞ", "color": Color(0.78, 0.8, 0.84)},
	{"name": "SİYAH", "color": Color(0.08, 0.08, 0.09)},
	{"name": "ALTIN", "color": Color(0.95, 0.72, 0.25)},
	{"name": "BRONZ", "color": Color(0.55, 0.35, 0.18)},
	{"name": "KIRMIZI", "color": Color(0.85, 0.08, 0.1)},
]
const WINGS := ["YOK", "KÜÇÜK", "BÜYÜK"]
## 3.3: kaplamalar ve kaplama renkleri (car_paint.gdshader livery)
const LIVERIES := ["YOK", "ÇİFT ŞERİT", "YAN ŞERİT", "İKİ RENK", "ALEV", "KARBON KAPUT"]
const LIVERY_COLORS := [
	{"name": "BEYAZ", "color": Color(0.92, 0.93, 0.95)},
	{"name": "SİYAH", "color": Color(0.03, 0.035, 0.04)},
	{"name": "ALTIN", "color": Color(0.95, 0.7, 0.2)},
	{"name": "KIRMIZI", "color": Color(0.85, 0.06, 0.08)},
	{"name": "MAVİ", "color": Color(0.1, 0.35, 0.95)},
	{"name": "NEON YEŞİL", "color": Color(0.3, 1.0, 0.2)},
	{"name": "TURUNCU", "color": Color(1.0, 0.45, 0.05)},
]
const NEONS := [
	{"name": "YOK", "color": Color(0, 0, 0, 0)},
	{"name": "MAVİ", "color": Color(0.2, 0.6, 1.0)},
	{"name": "MOR", "color": Color(0.7, 0.25, 1.0)},
	{"name": "YEŞİL", "color": Color(0.2, 1.0, 0.45)},
	{"name": "KIRMIZI", "color": Color(1.0, 0.15, 0.15)},
	{"name": "TURUNCU", "color": Color(1.0, 0.5, 0.1)},
]
## Performans parçaları: seviye 0..3. Fiyat = temel × (seviye+1).
const UPGRADES := {
	"motor": {"name": "MOTOR", "price": 6000},
	"nitro": {"name": "NİTRO", "price": 4000},
	"lastik": {"name": "LASTİK", "price": 5000},
	"fren": {"name": "FREN", "price": 3500},
	"suspansiyon": {"name": "SÜSPANSİYON", "price": 4500},
}
const MAX_LEVEL := 3

static func by_id(id: String) -> Dictionary:
	for c in CARS:
		if c["id"] == id:
			return c
	return CARS[0]

static func index_of(id: String) -> int:
	for i in CARS.size():
		if CARS[i]["id"] == id:
			return i
	return 0

## Parçalarla birlikte son değerler (seviye başına motor +%5 güç +%2 hız, nitro +%10, lastik +%4 tutuş)
static func final_stats(car: Dictionary, cfg: Dictionary) -> Dictionary:
	var s: Dictionary = car["stats"].duplicate()
	var m := int(cfg.get("motor", 0))
	var n := int(cfg.get("nitro", 0))
	var l := int(cfg.get("lastik", 0))
	s["power"] = s["power"] * (1.0 + 0.05 * m)
	s["kw"] = s.get("kw", 250.0) * (1.0 + 0.06 * m)
	s["top"] = s["top"] * (1.0 + 0.02 * m)
	s["nitro"] = s["nitro"] * (1.0 + 0.10 * n)
	s["grip"] = s["grip"] * (1.0 + 0.04 * l)
	# 5.2: fren (fren kuvveti) ve süspansiyon (yay sertliği + yol tutuşu, direksiyon tepkisi)
	var f := int(cfg.get("fren", 0))
	var sp := int(cfg.get("suspansiyon", 0))
	s["brake"] = float(s.get("brake", 1.0)) * (1.0 + 0.1 * f)
	s["susp"] = 1.0 + 0.12 * sp
	s["grip"] = s["grip"] * (1.0 + 0.015 * sp)
	s["steer"] = s["steer"] * (1.0 + 0.02 * sp)
	return s

## Garaj çubukları için 0..1 puanlar
static func ratings(s: Dictionary) -> Dictionary:
	return {
		"HIZ": clampf((s["top"] - 58.0) / 66.0, 0.05, 1.0),
		"İVME": clampf((s.get("kw", 250.0) / s["mass"] - 0.1) / 0.68, 0.05, 1.0),
		"YOL TUTUŞ": clampf((s["grip"] * 0.6 + s["steer"] * 0.4 - 0.85) / 0.45, 0.05, 1.0),
		"NİTRO": clampf((s["nitro"] - 0.8) / 1.8, 0.05, 1.0),
		"FREN": clampf((50.0 - brake_100(s)) / 22.0, 0.05, 1.0),
		"KONTROL": clampf((s["steer"] * 0.5 + s["grip"] * 0.3 + float(s.get("susp", 1.0)) * 0.2 - 0.85) / 0.45, 0.05, 1.0),
	}

## Rakipler için rastgele araç (oyuncunun sınıfına yakın)
static func rival_car(player_index: int, rng: RandomNumberGenerator) -> Dictionary:
	var lo := maxi(0, player_index - 1)
	var hi := mini(CARS.size() - 1, player_index + 1)
	return CARS[rng.randi_range(lo, hi)]
