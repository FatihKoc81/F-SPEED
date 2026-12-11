class_name CarCatalog
extends RefCounted
## Özgün araç kataloğu ve garaj parçaları (sahip 2026-11-29: "araçlar falan", 1. aşama: arabalar + garaj).
## Hiçbiri gerçek marka/model değildir. Gövde, CarVisual'ın temel coupe kesitlerinin ölçeklenmiş ve şekillendirilmiş hâlidir.
##
## stats: top (m/s, nitrosuz son hız), power (motor kuvveti), grip (lastik tutuşu çarpanı), steer (direksiyon çarpanı),
##        nitro (nitro kuvveti çarpanı), mass (kg), kw (4.0: motor gücü, kW — ivmeyi belirler). body: L/W/H ölçek, cab (kabin ileri-geri kayması, m), cab_h (kabin yüksekliği),
##        nose (burun basıklığı), tail (kuyruk kalkıklığı), expo (gövde köşeliliği: yüksek = kutu), wing (varsayılan kanat 0/1/2).

const CARS := [
	{"id": "kivilcim", "name": "KIVILCIM S", "class": "D", "price": 0,
		"desc": "Küçük, hafif hot-hatch / şehir coupe'si tarzı. Çevik, başlangıç aracı.",
		"stats": {"kw": 150.0, "top": 64.0, "power": 6000.0, "grip": 1.05, "steer": 1.05, "nitro": 0.9, "mass": 1080.0},
		"body": {"L": 0.94, "W": 0.96, "H": 1.04, "cab": 0.05, "cab_h": 1.08, "nose": 0.02, "tail": 0.0, "expo": 3.0, "wing": 0}},
	{"id": "ruzgar", "name": "RÜZGAR GT", "class": "C", "price": 18000,
		"desc": "Uzun kaputlu Avrupa gran turismo tarzı. Dengeli, düzlükte rahat.",
		"stats": {"kw": 220.0, "top": 70.0, "power": 6700.0, "grip": 1.0, "steer": 1.0, "nitro": 1.0, "mass": 1220.0},
		"body": {"L": 1.04, "W": 1.0, "H": 1.0, "cab": -0.1, "cab_h": 1.0, "nose": 0.05, "tail": 0.02, "expo": 3.2, "wing": 1}},
	{"id": "toz", "name": "TOZ RALLİ", "class": "C", "price": 30000,
		"desc": "Dört çeker ralli hatchback'i tarzı. Islakta ve sert virajda çok sağlam.",
		"stats": {"kw": 235.0, "top": 68.0, "power": 7000.0, "grip": 1.17, "steer": 1.14, "nitro": 1.0, "mass": 1230.0},
		"body": {"L": 0.96, "W": 1.02, "H": 1.1, "cab": 0.0, "cab_h": 1.12, "nose": 0.0, "tail": 0.02, "expo": 3.4, "wing": 2}},
	{"id": "boga", "name": "BOĞA V8", "class": "C", "price": 26000,
		"desc": "Amerikan muscle car tarzı: V8 gücü, güçlü ivme, virajda ağır.",
		"stats": {"kw": 330.0, "top": 72.0, "power": 8000.0, "grip": 0.9, "steer": 0.88, "nitro": 1.1, "mass": 1450.0},
		"body": {"L": 1.08, "W": 1.06, "H": 1.12, "cab": -0.35, "cab_h": 0.95, "nose": -0.04, "tail": 0.05, "expo": 4.2, "wing": 0}},
	{"id": "golge", "name": "GÖLGE R", "class": "B", "price": 42000,
		"desc": "90'lar Japon spor coupe / tuner tarzı. Drift ve viraj ustası.",
		"stats": {"kw": 260.0, "top": 73.0, "power": 7100.0, "grip": 1.12, "steer": 1.12, "nitro": 1.15, "mass": 1240.0},
		"body": {"L": 1.0, "W": 1.0, "H": 0.98, "cab": 0.0, "cab_h": 1.04, "nose": 0.04, "tail": 0.06, "expo": 3.6, "wing": 2}},
	{"id": "yildirim", "name": "YILDIRIM D", "class": "B", "price": 52000,
		"desc": "Arkadan itişli drift coupe'si tarzı. Kolay kayar, nitro dolumu hızlı.",
		"stats": {"kw": 280.0, "top": 74.0, "power": 7700.0, "grip": 0.96, "steer": 1.24, "nitro": 1.25, "mass": 1210.0},
		"body": {"L": 1.0, "W": 1.04, "H": 0.95, "cab": -0.05, "cab_h": 0.98, "nose": 0.06, "tail": 0.07, "expo": 3.3, "wing": 2}},
	{"id": "sahin", "name": "ŞAHİN RS", "class": "B", "price": 65000,
		"desc": "İtalyan usulü orta motorlu süper otomobil tarzı. Keskin ve hızlı.",
		"stats": {"kw": 400.0, "top": 78.0, "power": 7800.0, "grip": 1.1, "steer": 1.05, "nitro": 1.1, "mass": 1300.0},
		"body": {"L": 1.02, "W": 1.04, "H": 0.9, "cab": 0.25, "cab_h": 0.89, "nose": 0.1, "tail": 0.04, "expo": 2.9, "wing": 1}},
	# 3.9.1 (sahip: "BMW M5, Mustang falan olsun" — gerçek marka/model yok; tarz olarak özgün süper sedan)
	{"id": "akinci", "name": "AKINCI 4S", "class": "A", "price": 95000,
		"desc": "Alman usulü dört kapılı süper sedan tarzı. Aile arabası gibi görünür, süper otomobil gibi gider.",
		"stats": {"kw": 460.0, "top": 82.0, "power": 9200.0, "grip": 1.08, "steer": 0.95, "nitro": 1.1, "mass": 1720.0},
		"body": {"L": 1.14, "W": 1.04, "H": 1.08, "cab": 0.08, "cab_h": 1.04, "cab_len": 1.16, "nose": 0.0, "tail": -0.02, "expo": 3.7, "wing": 0, "doors": 4}},
	{"id": "kasirga", "name": "KASIRGA X", "class": "A", "price": 110000,
		"desc": "Kama burunlu hiper otomobil tarzı. Pistin en hızlılarından.",
		"stats": {"kw": 480.0, "top": 84.0, "power": 8600.0, "grip": 1.12, "steer": 1.0, "nitro": 1.2, "mass": 1350.0},
		"body": {"L": 1.08, "W": 1.08, "H": 0.84, "cab": 0.35, "cab_h": 0.81, "nose": 0.16, "tail": 0.08, "expo": 2.7, "wing": 2}},
	{"id": "titan", "name": "TİTAN GT", "class": "A", "price": 140000,
		"desc": "Ön motorlu, dört çeker süper GT tarzı. Ağır ama ivmesi ve tutuşu müthiş.",
		"stats": {"kw": 520.0, "top": 86.0, "power": 9300.0, "grip": 1.16, "steer": 0.98, "nitro": 1.15, "mass": 1560.0},
		"body": {"L": 1.1, "W": 1.08, "H": 0.92, "cab": -0.2, "cab_h": 0.92, "nose": 0.08, "tail": 0.05, "expo": 3.0, "wing": 1}},
	{"id": "efsane", "name": "EFSANE ZERO", "class": "S", "price": 180000,
		"desc": "Elektrikli hiper otomobil tarzı. Anında tork, olağanüstü tutuş.",
		"stats": {"kw": 600.0, "top": 88.0, "power": 9400.0, "grip": 1.2, "steer": 1.05, "nitro": 1.25, "mass": 1400.0},
		"body": {"L": 1.1, "W": 1.1, "H": 0.82, "cab": 0.3, "cab_h": 0.78, "nose": 0.18, "tail": 0.1, "expo": 2.5, "wing": 1}},
	# 3.8: X sınıfı (sahip: "hız 500'e kadar mümkün olsun"); aero = hava direnci çarpanı, tank = nitro deposu çarpanı, nitro son hızı ≈ top × 1,17
	{"id": "mermi", "name": "MERMİ HX", "class": "X", "price": 260000,
		"desc": "Uzun kuyruklu hız rekoru hiper otomobili tarzı. Düzlükte 450 km/s üstü.",
		"stats": {"kw": 900.0, "top": 112.0, "power": 19000.0, "grip": 1.22, "steer": 0.95, "nitro": 2.3, "mass": 1380.0, "aero": 0.45, "tank": 2.0},
		"body": {"L": 1.16, "W": 1.1, "H": 0.8, "cab": 0.25, "cab_h": 0.75, "nose": 0.1, "tail": 0.06, "expo": 2.4, "wing": 1}},
	{"id": "simsek", "name": "ŞİMŞEK X9", "class": "X", "price": 360000,
		"desc": "Çift elektrik motorlu rekor aracı tarzı. Nitroyla 500 km/s.",
		"stats": {"kw": 1100.0, "top": 120.0, "power": 22000.0, "grip": 1.26, "steer": 0.98, "nitro": 2.6, "mass": 1340.0, "aero": 0.4, "tank": 2.2},
		"body": {"L": 1.14, "W": 1.12, "H": 0.8, "cab": 0.3, "cab_h": 0.73, "nose": 0.1, "tail": 0.1, "expo": 2.3, "wing": 2}},
]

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
	return s

## Garaj çubukları için 0..1 puanlar
static func ratings(s: Dictionary) -> Dictionary:
	return {
		"HIZ": clampf((s["top"] - 58.0) / 66.0, 0.05, 1.0),
		"İVME": clampf((s.get("kw", 250.0) / s["mass"] - 0.1) / 0.68, 0.05, 1.0),
		"YOL TUTUŞ": clampf((s["grip"] * 0.6 + s["steer"] * 0.4 - 0.85) / 0.45, 0.05, 1.0),
		"NİTRO": clampf((s["nitro"] - 0.8) / 1.8, 0.05, 1.0),
	}

## Rakipler için rastgele araç (oyuncunun sınıfına yakın)
static func rival_car(player_index: int, rng: RandomNumberGenerator) -> Dictionary:
	var lo := maxi(0, player_index - 1)
	var hi := mini(CARS.size() - 1, player_index + 1)
	return CARS[rng.randi_range(lo, hi)]
