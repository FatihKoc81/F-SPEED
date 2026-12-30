class_name CarCatalog
extends RefCounted
## Araç kataloğu (7.0, sahip 2026-12-16: "gerçek dünyadaki arabalara benzesin, en az 30 araba, farklı markalar"):
## 8.4'ten beri 15 araç: 4 gerçekçi hazır 3D model + sahibin resimlerinden 11 araç. Adlar ve markalar kurgusaldır;
## gerçek logo, amblem veya model adı kullanılmaz (marka hakları ve Play Store kuralları).
## Sınıflar: D (giriş) < C < B < A < S < X. İlk araç (MERIDIAN VX8) başlangıç aracıdır; tüm araçlar açıktır.
##
## stats: top (m/s, nitrosuz son hız), power (motor kuvveti), grip (lastik tutuşu çarpanı), steer (direksiyon çarpanı),
##        nitro (nitro kuvveti çarpanı), mass (kg), kw (motor gücü, ivmeyi belirler), aero (hava direnci çarpanı),
##        tank (nitro deposu çarpanı).
## body (CarBody): L = aks mesafesi / 2,71, W = (yarı genişlik − 0,145) / 0,93, ws = lastik yarıçapı / 0,35, H ölçek, cab (kabin ileri-geri kayması), cab_h (kabin yüksekliği), cab_len, nose, tail, wing (0/1/2).
## Kimlik (her araca özgü): head (far: 0 LED bıçak, 1 dörtlü projektör, 2 Y pençe, 3 oval, 4 ince lüks, 5 tam genişlik bant),
##        rear (stop: 0 tam bant, 1 ayrık blok, 2 C/Y, 3 yuvarlak çift, 4 ince lüks), grille (0 yok, 1 dik krom ızgara,
##        2 orta at nalı), rim (jant: 0 çift kol, 1 örgü, 2 türbin, 3 çok kollu, 4 yarış tek somun, 5 aero disk),
##        ex (egzoz: 0 orta çift, 1 dörtlü yan, 2 yüksek orta, 3 yok/elektrik, 4 orta dörtlü), fins (difüzör kanatçığı),
##        fin (köpek balığı yüzgeci), scoop (tavan hava alığı), vents (kaput panjurları), splitter (ön ayırıcı derinliği),
##        eng (motor sesi: cyl silindir, 0 = elektrik; pitch; growl).

const CARS := [
	## 8.4 (sahip 2026-12-19: "Evet dediğimi yap"): eski 40 oyuncak görünümlü araç çıkarıldı (git geçmişinde duruyor).
	## Önce 4 gerçekçi 3D model (Sketchfab, CC-BY / Sketchfab Standard, yazarlar assets/cars/CREDITS.md), sonra sahibin
	## resimlerinden gelen 11 araç. Hepsi açık.
	{"id": "meridian", "paint": 0, "name": "MERIDIAN VX8", "class": "S", "price": 0,
		"desc": "Gerçekçi orta motorlu süper otomobil. Karbon aero paketi, dev arka kanat, yükseğe dönen V8.",
		"stats": {"kw": 500.0, "top": 92.0, "power": 10600.0, "grip": 1.24, "steer": 1.08, "nitro": 1.2, "mass": 1560.0},
		"body": {"model": "meridian", "jant": "norvexe", "jr": 0.80, "L": 0.9686, "W": 0.87, "H": 0.9, "ws": 0.914, "cab": 0.0, "cab_h": 0.9, "nose": 0.05, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 4, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 1.25, "growl": 0.8}}},
	{"id": "vanguard", "paint": 10, "name": "VANGUARD Z6", "class": "A", "price": 168000,
		"desc": "Gerçekçi ön motorlu klasik spor otomobil. Uzun kaput, yuvarlak çift stop, dört egzoz ve 7 litrelik V8.",
		"stats": {"kw": 375.0, "top": 88.0, "power": 9400.0, "grip": 1.14, "steer": 1.02, "nitro": 1.15, "mass": 1420.0},
		"body": {"model": "vanguard", "jant": "norvex", "jr": 0.782, "L": 0.9954, "W": 0.871, "H": 0.95, "ws": 0.959, "cab": 0.0, "cab_h": 0.95, "nose": 0.03, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.95, "growl": 0.9}}},
	{"id": "stormline", "paint": 12, "name": "STORMLINE GT3", "class": "X", "price": 388000,
		"desc": "Gerçekçi pist yarışı süper otomobili. Geniş çamurluklar, karbon difüzör, dev arka kanat ve çift turbo V8.",
		"stats": {"kw": 660.0, "top": 100.0, "power": 13200.0, "grip": 1.34, "steer": 1.1, "nitro": 1.4, "mass": 1300.0, "aero": 0.4},
		"body": {"model": "stormline", "jant": "regents", "jr": 0.872, "L": 0.9926, "W": 0.935, "H": 0.9, "ws": 1.0, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 1.4, "growl": 0.75}}},
	{"id": "aerion", "paint": 0, "name": "AERION NX", "class": "S", "price": 242000,
		"desc": "Gerçekçi hibrit orta motorlu spor otomobil. Alçak burun, keskin LED farlar, dört çeker ve sessiz elektrik itişi.",
		"stats": {"kw": 427.0, "top": 85.0, "power": 10200.0, "grip": 1.26, "steer": 1.06, "nitro": 1.25, "mass": 1725.0},
		"body": {"model": "aerion", "jant": "norvexe", "jr": 0.80, "axle_offset": -0.24, "L": 0.9742, "W": 0.86, "H": 0.9, "ws": 0.943, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 6, "pitch": 1.2, "growl": 0.6}}},
	# 7.8–7.9: sahibin gönderdiği resimlerdeki araçlar (kurgusal markalar, gerçek logo yok)
	{"id": "heritage72", "paint": 8, "name": "TERVAN HERITAGE 72", "class": "A", "price": 98000,
		"desc": "Klasik Amerikan kas coupe'si. Uzun kaput, sis farlı burun, boydan boya stop ve güçlü V8.",
		"stats": {"kw": 305.7, "top": 69.444, "power": 10200, "grip": 1.02, "steer": 0.96, "nitro": 1.25, "mass": 1780},
		"body": {"model": "heritage72", "jant": "heritage72", "jr": 0.849, "L": 1.027, "W": 0.917, "H": 1.0, "ws": 0.945, "bl": 4.7, "cab": 0.0, "cab_h": 1.0, "nose": -0.03, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 3, "rear": 3, "grille": 1, "rim": 1, "ex": 0, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.8, "growl": 0.9}}},
	{"id": "regents", "paint": 1, "name": "ASTERON REGENT S", "class": "S", "price": 136000,
		"desc": "Kaslı arka çamurluklu kompakt spor coupe. Çift turbo altı silindir ve kolay kayan arka.",
		"stats": {"kw": 324.4, "top": 77.222, "power": 10500, "grip": 1.14, "steer": 1.04, "nitro": 1.35, "mass": 1680},
		"body": {"model": "regents", "jant": "regents", "jr": 0.872, "L": 0.9857, "W": 0.807, "H": 1.0, "ws": 0.992, "bl": 4.38, "cab": 0.0, "cab_h": 1.15, "nose": 0.02, "tail": 0.0, "wing": 0,
			"box": 0.3, "doors": 4, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 4, "fins": 3, "splitter": 0.25, "vents": true,
			"eng": {"cyl": 6, "pitch": 1.1, "growl": 0.65}}},
	{"id": "zevran", "paint": 12, "name": "ZEVRAN SPORTCLASSIC", "class": "A", "price": 248000,
		"desc": "Kama burunlu efsane süper otomobil. Kocaman arka kanat, dört egzoz, bağıran V10.",
		"stats": {"kw": 387.8, "top": 81.944, "power": 12500, "grip": 1.16, "steer": 1.08, "nitro": 1.45, "mass": 1490},
		"body": {"model": "zevran", "jant": "zevran", "jr": 0.773, "L": 0.9629, "W": 0.899, "H": 0.9, "ws": 0.851, "bl": 4.35, "cab": 0.0, "cab_h": 0.9, "nose": 0.05, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 2, "rear": 2, "grille": 0, "rim": 4, "ex": 4, "fins": 6, "splitter": 0.5, "vents": true,
			"eng": {"cyl": 10, "pitch": 1.45, "growl": 0.6}}},
	{"id": "asteron9r", "paint": 0, "name": "ASTERON 9R", "class": "S", "price": 395000,
		"desc": "Balina kuyruklu klasik turbo. Geniş çamurluklar ve 483 beygirlik altı silindirli motor.",
		"stats": {"kw": 360.2, "top": 85.000, "power": 11200, "grip": 1.22, "steer": 1.06, "nitro": 1.65, "mass": 1520, "aero": 0.45, "tank": 1.9},
		"body": {"model": "asteron9r", "jant": "asteron9r", "jr": 0.74, "L": 0.8517, "W": 0.863, "H": 0.9, "ws": 0.937, "bl": 4.36, "cab": 0.0, "cab_h": 0.9, "nose": 0.06, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 7, "splitter": 0.5, "vents": true,
			"eng": {"cyl": 6, "pitch": 1.35, "growl": 0.7}}},
	{"id": "fr1", "paint": 0, "name": "F-SPEED FR-1", "class": "X", "price": 460000,
		"desc": "F-SPEED'in kendi hiper otomobili. Y imzalı LED farlar, hava tünelli gövde, nitroyla 500 km/s.",
		"stats": {"kw": 1280.0, "top": 123.0, "power": 23500.0, "grip": 1.3, "steer": 1.04, "nitro": 2.6, "mass": 1400.0, "aero": 0.4, "tank": 2.2},
		"body": {"model": "fr1", "jant": "fr1", "jr": 0.818, "L": 0.9875, "W": 0.983, "H": 0.9, "ws": 0.942, "bl": 4.55, "cab": 0.0, "cab_h": 0.9, "nose": 0.06, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 5, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 7, "splitter": 0.5, "vents": true, "fin": true,
			"eng": {"cyl": 12, "pitch": 1.4, "growl": 0.7}}},
	{"id": "trailforge", "paint": 11, "name": "VEXARA TRAILFORGE 4X4", "class": "A", "price": 122000,
		"desc": "Klasik uzun şasi arazi aracı. Krom ızgara, koruma demirinde dört ek far, tavan ışık barı, dört çeker V8.",
		"stats": {"kw": 279.6, "top": 61.111, "power": 9800, "grip": 1.08, "steer": 0.9, "nitro": 1.2, "mass": 2380},
		"body": {"model": "trailforge", "lw": 0.31, "jo": 0.859, "jant": "arazi", "jr": 0.7, "L": 1.0368, "W": 0.8, "H": 1.25, "ws": 1.163, "bl": 4.95, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 1.0, "doors": 4, "head": 5, "rear": 0, "grille": 1, "rim": 2, "ex": 1, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.8, "growl": 0.85}}},
	{"id": "ironclad", "paint": 9, "name": "DRAKON IRONCLAD 6X6", "class": "S", "price": 176000,
		"desc": "Kum rengi altı tekerli çöl kamyoneti. Dört kapılı kabin, uzun kasa, üç aks, dev lastikler ve tavanda ışık barı.",
		"stats": {"kw": 462.3, "top": 88.889, "power": 14500, "grip": 1.05, "steer": 0.82, "nitro": 1.35, "mass": 3400},
		"body": {"model": "ironclad", "lw": 0.31, "jo": 0.859, "jant": "arazi", "jr": 0.7, "L": 1.6594, "W": 0.965, "H": 1.3, "ws": 1.3, "bl": 6.55, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 1.0, "doors": 4, "head": 2, "rear": 1, "grille": 1, "rim": 1, "ex": 1, "fins": 0, "splitter": 0.0, "six": true,
			"eng": {"cyl": 8, "pitch": 0.7, "growl": 0.95}}},
	{"id": "goliath", "paint": 5, "name": "F-SPEED GOLIATH 6X6", "class": "A", "price": 198000,
		"desc": "F-SPEED'in siyah 6x6 kamyoneti. Kırmızı detaylar, LED ışık barı, altı tekerden çekiş.",
		"stats": {"kw": 620.0, "top": 65.0, "power": 10800.0, "grip": 1.02, "steer": 0.8, "nitro": 1.15, "mass": 3500.0},
		"body": {"model": "goliath", "lw": 0.31, "jo": 0.859, "jant": "arazi", "jr": 0.7, "L": 1.4576, "W": 1.043, "H": 1.3, "ws": 1.3, "bl": 6.0, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 1.0, "doors": 4, "head": 5, "rear": 0, "grille": 1, "rim": 2, "ex": 1, "fins": 0, "splitter": 0.0, "six": true,
			"eng": {"cyl": 8, "pitch": 0.72, "growl": 1.0}}},
	{"id": "norvex", "paint": 1, "name": "NORVEX MONTARA GT", "class": "S", "price": 372000,
		"desc": "Geniş gövdeli GT süper sporu. LED imzalı farlar, karbon tavan, dörtlü orta egzoz ve V8.",
		"stats": {"kw": 380.3, "top": 86.667, "power": 11800, "grip": 1.24, "steer": 1.07, "nitro": 1.7, "mass": 1510, "aero": 0.45, "tank": 1.8},
		"body": {"model": "norvex", "jant": "norvex", "jr": 0.782, "L": 1.0019, "W": 0.852, "H": 0.9, "ws": 1.029, "bl": 4.5, "cab": 0.0, "cab_h": 0.9, "nose": 0.06, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 2, "rear": 2, "grille": 0, "rim": 4, "ex": 2, "fins": 6, "splitter": 0.5, "vents": true,
			"eng": {"cyl": 8, "pitch": 1.3, "growl": 0.75}}},
	{"id": "riva58", "paint": 13, "name": "RIVA OLDTIMER 58", "class": "B", "price": 74000,
		"desc": "Üstü açık klasik. Yuvarlak farlar, krom tampon, bej deri koltuklar ve sakin dört silindir.",
		"stats": {"kw": 208.8, "top": 58.333, "power": 7600, "grip": 0.98, "steer": 0.94, "nitro": 1, "mass": 1280},
		"body": {"model": "riva58", "jant": "riva58", "jr": 0.679, "L": 1.0036, "W": 0.786, "H": 1.0, "ws": 0.832, "bl": 4.61, "cab": 0.0, "cab_h": 1.0, "nose": -0.04, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 3, "rear": 3, "grille": 1, "rim": 1, "ex": 0, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 4, "pitch": 0.95, "growl": 0.5}}},
	{"id": "grandtour", "paint": 5, "name": "KALDOR GRAND TOUR", "class": "A", "price": 214000,
		"desc": "Uzun lüks sedan. Dik krom ızgara, ince LED farlar, sessiz ve güçlü V12.",
		"stats": {"kw": 470.0, "top": 82.0, "power": 9400.0, "grip": 1.06, "steer": 0.94, "nitro": 1.1, "mass": 2450.0},
		"body": {"model": "grandtour", "jant": "grandtour", "jr": 0.859, "L": 1.2226, "W": 0.856, "H": 1.18, "ws": 1.107, "bl": 5.45, "cab": 0.0, "cab_h": 1.18, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 0.3, "doors": 4, "head": 0, "rear": 0, "grille": 1, "rim": 4, "ex": 4, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 12, "pitch": 0.85, "growl": 0.4}}},
	# 8.6: ultra lüks arazi araçları ve elektrikli süper spor (sahip 2026-12-26). Görünüş sınıfını andırır; ad ve amblem uydurmadır
	{"id": "kaya", "paint": 14, "name": "KALDOR KAYA V8", "class": "A", "price": 268000,
		"desc": "Köşeli, dört kapılı arazi aracı. Halka LED farlar, çelik tampon, tavanda ışık barı, arkada yedek lastik ve çift turbo V8.",
		"stats": {"kw": 430.0, "top": 66.667, "power": 11600.0, "grip": 1.05, "steer": 0.88, "nitro": 1.2, "mass": 2560.0},
		"body": {"model": "kaya", "lw": 0.31, "jo": 0.859, "jant": "arazi", "jr": 0.7, "L": 1.0438, "W": 0.89, "H": 1.35, "ws": 1.273, "bl": 4.66, "cab": 0.0, "cab_h": 1.35, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 1.0, "doors": 4, "head": 0, "rear": 0, "grille": 1, "rim": 1, "ex": 2, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.78, "growl": 1.0}}},
	{"id": "hunkar", "paint": 12, "name": "ASTERON HÜNKÂR", "class": "S", "price": 460000,
		"desc": "Dik krom ızgaralı, uzun ve sessiz ultra lüks SUV. Kadife gibi çalışan V12.",
		"stats": {"kw": 441.0, "top": 69.444, "power": 11200.0, "grip": 1.06, "steer": 0.86, "nitro": 1.2, "mass": 2750.0},
		"body": {"model": "hunkar", "jant": "grandtour", "jr": 0.859, "L": 1.2025, "W": 0.84, "H": 1.3, "ws": 1.198, "bl": 5.36, "cab": 0.0, "cab_h": 1.3, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 1.0, "doors": 4, "head": 0, "rear": 0, "grille": 1, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 12, "pitch": 0.8, "growl": 0.4}}},
	{"id": "pasa", "paint": 5, "name": "TERVAN PAŞA", "class": "A", "price": 296000,
		"desc": "Yedi kişilik dev lüks SUV. Dev krom ızgara, dikey ışık imzası ve gür sesli V8.",
		"stats": {"kw": 509.0, "top": 62.5, "power": 11400.0, "grip": 1.02, "steer": 0.84, "nitro": 1.25, "mass": 2850.0},
		"body": {"model": "pasa", "jant": "grandtour", "jr": 0.859, "L": 1.198, "W": 0.78, "H": 1.35, "ws": 1.159, "bl": 5.45, "cab": 0.0, "cab_h": 1.35, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 1.0, "doors": 4, "head": 0, "rear": 0, "grille": 1, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.76, "growl": 0.9}}},
	{"id": "atmaca", "paint": 8, "name": "VEXARA ATMACA", "class": "S", "price": 238000,
		"desc": "Geniş ızgaralı, alçak duruşlu hızlı arazi SUV'si. Kompresörlü V8, 0-100'de spor otomobilleri geçer.",
		"stats": {"kw": 522.0, "top": 80.556, "power": 12800.0, "grip": 1.12, "steer": 0.92, "nitro": 1.35, "mass": 2430.0},
		"body": {"model": "atmaca", "jant": "atmaca", "jr": 0.807, "L": 1.0786, "W": 0.925, "H": 1.25, "ws": 1.112, "bl": 4.88, "cab": 0.0, "cab_h": 1.25, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 1.0, "doors": 4, "head": 0, "rear": 0, "grille": 1, "rim": 2, "ex": 2, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.85, "growl": 0.95}}},
	{"id": "bozkir", "paint": 3, "name": "DRAKON BOZKIR", "class": "S", "price": 352000,
		"desc": "Geniş gövdeli arazi devi. Baştan başa ışıklı ızgara, iri dişli lastikler, tavan sepeti ve çeki kancası.",
		"stats": {"kw": 560.0, "top": 61.111, "power": 12200.0, "grip": 1.06, "steer": 0.8, "nitro": 1.3, "mass": 3300.0},
		"body": {"model": "bozkir", "lw": 0.31, "jo": 0.859, "jant": "arazi", "jr": 0.7, "L": 1.0571, "W": 0.852, "H": 1.35, "ws": 1.234, "bl": 4.78, "cab": 0.0, "cab_h": 1.35, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 1.0, "doors": 4, "head": 0, "rear": 0, "grille": 1, "rim": 2, "ex": 2, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.7, "growl": 1.0}}},
	{"id": "kale", "paint": 4, "name": "NORVEX KALE E", "class": "S", "price": 410000,
		"desc": "Dört elektrik motorlu lüks SUV. Nokta LED farlar, boydan boya ışık çizgisi, her tekere ayrı güç.",
		"stats": {"kw": 880.0, "top": 58.333, "power": 14600.0, "grip": 1.1, "steer": 0.9, "nitro": 1.5, "mass": 3460.0},
		"body": {"model": "kale", "jant": "atmaca", "jr": 0.807, "L": 1.0708, "W": 0.901, "H": 1.3, "ws": 1.095, "bl": 4.8, "cab": 0.0, "cab_h": 1.3, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 1.0, "doors": 4, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 0, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 0, "pitch": 1.0, "growl": 0.3}}},
	{"id": "norvexe", "paint": 1, "name": "NORVEX YILDIRIM E", "class": "X", "price": 690000,
		"desc": "Elektrikli süper spor. Pürüzsüz gövde, boydan boya ışık çizgisi, sessiz ve amansız hızlanma.",
		"stats": {"kw": 960.0, "top": 108.333, "power": 18800.0, "grip": 1.34, "steer": 1.06, "nitro": 1.8, "mass": 2100.0, "aero": 0.4, "tank": 1.6},
		"body": {"model": "norvexe", "jant": "norvexe", "jr": 0.80, "L": 1.0953, "W": 1.018, "H": 0.9, "ws": 1.173, "bl": 4.62, "cab": 0.0, "cab_h": 0.9, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 0, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 0, "pitch": 1.25, "growl": 0.3}}}
]

## 7.8: tekerlek konumları [x çarpanı (W), z (metre)]; 6x6 araçlarda (body.six) arka aksın önüne üçüncü aks eklenir
## (tools/make_cars.py axles() ile aynı). Yarış fiziği, menü ve küçük görseller hep bunu kullanır.
static func wheel_specs(body: Dictionary) -> Array:
	var L: float = body.get("L", 1.0)
	var r := wheel_r(body)
	var offset := float(body.get("axle_offset", 0.0))
	var front := 1.38 * L + offset
	var rear := -1.33 * L + offset
	var a := [[0.93, front], [-0.93, front], [0.95, rear], [-0.95, rear]]
	if body.get("six", false):
		var zm := rear + 2.3 * r + 0.08
		a.append([0.95, zm])
		a.append([-0.95, zm])
	return a

## İçe aktarılan dört model ile gövde üreticisinin aks yükseklikleri farklı.
static func hub_height(body: Dictionary) -> float:
	return 0.335 if body.get("model", "") in ["meridian", "vanguard", "stormline", "aerion"] else 0.30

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
	# 8.9: gerçek ölçümlere göre (spor araç 30-33 m, büyük arazi aracı 36-38 m); ağır araç daha geç durur. Fizik de bu değeri kullanır
	var agir := 1.0 + 0.045 * maxf(float(st.get("mass", 1500.0)) - 2000.0, 0.0) / 1000.0
	return 27.78 * 27.78 / (2.0 * 9.81 * float(st.get("grip", 1.0)) * 1.06 * (0.85 + 0.15 * float(st.get("brake", 1.0)))) * agir

## 4.4 / 8.4: eski kayıtlardaki ve 8.4'te çıkarılan araç kimlikleri → kalan filo (sahiplik ve parça seviyeleri taşınır)
const LEGACY := {"kivilcim": "meridian", "ruzgar": "vanguard", "toz": "stormline", "boga": "vanguard", "golge": "stormline", "yildirim": "vanguard",
	"sahin": "stormline", "akinci": "vanguard", "kasirga": "stormline", "titan": "grandtour", "efsane": "stormline", "mermi": "stormline",
	"simsek": "stormline", "auren": "grandtour", "piccolo": "grandtour", "roadster": "vanguard", "hxr": "meridian", "terra": "trailforge",
	"rally": "trailforge", "zeta": "vanguard", "sora": "vanguard", "quadra": "grandtour", "raven": "vanguard", "eclipse": "vanguard",
	"falcon": "meridian", "sovereign": "grandtour", "outlaw": "vanguard", "gtx": "vanguard", "tourer": "grandtour", "fort": "trailforge",
	"imperial": "vanguard", "noctis": "vanguard", "desert": "trailforge", "summit": "trailforge", "toro": "trailforge", "aero": "meridian",
	"phantom": "grandtour", "r10": "meridian", "zr8": "meridian", "rossa": "meridian", "vortex": "stormline", "velocity": "stormline",
	"venom": "stormline", "aurelion": "stormline", "titanium": "stormline", "vanta": "vanguard", "celeste": "vanguard", "ardent": "stormline",
	"kestrel": "vanguard", "monarch": "vanguard", "atlas": "trailforge", "solstice": "stormline", "tempest": "trailforge"}

const RIMS := [
	{"name": "ORİJİNAL", "color": Color(0, 0, 0, 0)},  # 8.10: aracın fabrika jantı (CarVisual.JANT_BOYA)
	{"name": "SİYAH", "color": Color(0.08, 0.08, 0.09)},
	{"name": "ALTIN", "color": Color(0.95, 0.72, 0.25)},
	{"name": "BRONZ", "color": Color(0.55, 0.35, 0.18)},
	{"name": "KIRMIZI", "color": Color(0.85, 0.08, 0.1)},
	{"name": "GÜMÜŞ", "color": Color(0.78, 0.8, 0.84)},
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

## 7.2: araç listesindeki kategori (gövde tipine göre) ve etiket rengi
const CATEGORIES := ["HYPER", "SUPER", "GT", "LÜKS", "SUV", "OFF-ROAD"]
const CATEGORY_COLORS := {"HYPER": Color(1.0, 0.2, 0.16), "SUPER": Color(1.0, 0.6, 0.12), "GT": Color(0.3, 0.65, 1.0),
	"LÜKS": Color(0.8, 0.6, 1.0), "SUV": Color(0.35, 0.9, 0.55), "OFF-ROAD": Color(0.85, 0.7, 0.4)}
## 8.9 (sahip: "sürüş dinamikleri… bizimki en iyisi olsun"): her aracın sürüş karakteri. Eskiden kayış açısı 22 araçta da aynıydı.
## [kayma açısı, kayışa giriş hızı, gazın kaymaya etkisi, direksiyonun hızı, gövde yatması]; 1 = ortadan motorlu süper spor
const KARAKTER := {
	"meridian": [1.0, 1.05, 1.0, 1.10, 0.85], "vanguard": [1.12, 1.0, 1.15, 1.0, 1.0], "stormline": [0.80, 1.2, 0.8, 1.25, 0.50],
	"aerion": [0.78, 1.0, 0.7, 1.12, 0.80], "heritage72": [1.32, 0.85, 1.3, 0.76, 1.60], "regents": [1.18, 1.1, 1.15, 1.06, 1.10],
	"zevran": [1.12, 1.1, 1.0, 0.88, 1.0], "asteron9r": [1.24, 1.15, 1.25, 0.96, 1.0], "fr1": [0.90, 1.2, 0.9, 1.22, 0.55],
	"trailforge": [0.78, 0.70, 0.6, 0.64, 2.0], "ironclad": [0.64, 0.62, 0.6, 0.56, 1.9], "goliath": [0.64, 0.62, 0.65, 0.56, 1.9],
	"norvex": [1.10, 1.05, 1.1, 1.10, 0.90], "riva58": [1.24, 0.80, 1.1, 0.72, 1.70], "grandtour": [0.74, 0.78, 0.7, 0.76, 1.35],
	"kaya": [0.78, 0.74, 0.7, 0.68, 1.9], "hunkar": [0.68, 0.70, 0.6, 0.67, 1.55], "pasa": [0.76, 0.74, 0.8, 0.67, 1.75],
	"atmaca": [0.88, 0.88, 0.9, 0.86, 1.30], "bozkir": [0.84, 0.80, 0.8, 0.74, 1.70], "kale": [0.68, 0.82, 0.6, 0.80, 1.05],
	"norvexe": [0.88, 1.2, 0.8, 1.16, 0.65]}

static func karakter(id: String) -> Array:
	return KARAKTER.get(id, [1.0, 1.0, 1.0, 1.0, 1.0])

const _CATEGORY := {"meridian": "SUPER", "vanguard": "GT", "stormline": "HYPER", "aerion": "SUPER", "heritage72": "GT", "regents": "LÜKS", "zevran": "SUPER", "asteron9r": "HYPER", "fr1": "HYPER", "trailforge": "SUV", "ironclad": "OFF-ROAD", "goliath": "OFF-ROAD", "norvex": "HYPER", "riva58": "GT", "grandtour": "LÜKS",
	"kaya": "SUV", "hunkar": "LÜKS", "pasa": "LÜKS", "atmaca": "SUV", "bozkir": "OFF-ROAD", "kale": "LÜKS", "norvexe": "HYPER"}

static func category(id: String) -> String:
	return _CATEGORY.get(id, "GT")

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
	s["susp"] = 1.0 + 0.025 * sp
	s["grip"] = s["grip"] * (1.0 + 0.01 * sp)
	s["steer"] = s["steer"] * (1.0 + 0.01 * sp)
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

## 7.6: performans puanı (son hız ve güç/ağırlık); rakip seçiminde kullanılır
static func perf(s: Dictionary) -> float:
	return float(s["top"]) * pow(float(s.get("kw", 250.0)) / float(s["mass"]), 0.35)

## Rakipler için rastgele araç: oyuncunun (parçalarla) performansına eşit ya da biraz üstü (7.6; eskiden fiyat sırasına
## göre komşu araçlardı, bu yüzden bazen zayıf araçlar geliyordu)
static func rival_car(player_stats: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var p := perf(player_stats)
	var pool: Array = []
	for c in CARS:
		var q := perf(c["stats"])
		if q >= p * 0.97 and q <= p * 1.12:
			pool.append(c)
	if pool.size() < 3:
		var sorted := CARS.duplicate()
		sorted.sort_custom(func(a, b): return absf(perf(a["stats"]) - p * 1.03) < absf(perf(b["stats"]) - p * 1.03))
		pool = sorted.slice(0, 4)
	return pool[rng.randi_range(0, pool.size() - 1)]
