class_name CarCatalog
extends RefCounted
## Araç kataloğu (7.0, sahip 2026-12-16: "gerçek dünyadaki arabalara benzesin, en az 30 araba, farklı markalar"):
## 32 araç, gerçek otomobil türlerinin ölçü ve oranlarıyla Blender'da modellendi (tools/make_cars.py). Adlar ve markalar
## kurgusaldır; gerçek logo, amblem veya model adı kullanılmaz (marka hakları ve Play Store kuralları).
## Sınıflar: D (giriş) < C < B < A < S < X. Sıra fiyat sırasıdır; ilk araç ücretsiz başlangıç aracıdır.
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
	{"id": "auren", "paint": 4, "name": "AUREN HT-S", "class": "D", "price": 0,
		"desc": "Sıcak hatchback. Hafif, çevik ve her gün kullanılabilir; ilk aracın için ideal.",
		"stats": {"kw": 180.0, "top": 69.0, "power": 6000.0, "grip": 1.0, "steer": 1.1, "nitro": 1.0, "mass": 1400.0},
		"body": {"model": "auren", "L": 0.97, "W": 0.9, "H": 1.115, "ws": 0.914, "cab": 0.0, "cab_h": 1.115, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.45, "doors": 4, "head": 4, "rear": 1, "grille": 0, "rim": 3, "ex": 0, "fins": 3, "splitter": 0.2,
			"eng": {"cyl": 4, "pitch": 1.2, "growl": 0.45}}},
	{"id": "piccolo", "paint": 2, "name": "CORSETTI PICCOLO", "class": "D", "price": 15000,
		"desc": "Minik şehir roketi. Kısa aks mesafesi, keskin dönüş, cırtlak dört silindir.",
		"stats": {"kw": 132.0, "top": 63.0, "power": 5300.0, "grip": 0.98, "steer": 1.2, "nitro": 1.0, "mass": 1100.0},
		"body": {"model": "piccolo", "L": 0.849, "W": 0.86, "H": 1.138, "ws": 0.857, "cab": 0.0, "cab_h": 1.138, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.45, "doors": 2, "head": 3, "rear": 1, "grille": 2, "rim": 0, "ex": 0, "fins": 2, "splitter": 0.1,
			"eng": {"cyl": 4, "pitch": 1.4, "growl": 0.6}}},
	{"id": "roadster", "paint": 0, "name": "KAZEMA ROADSTER", "class": "D", "price": 22000,
		"desc": "Hafif üstü açık iki kişilik. Az güç, çok keyif, kusursuz denge.",
		"stats": {"kw": 135.0, "top": 61.0, "power": 5400.0, "grip": 1.05, "steer": 1.22, "nitro": 1.0, "mass": 1060.0},
		"body": {"model": "roadster", "L": 0.852, "W": 0.93, "H": 0.946, "ws": 0.857, "cab": 0.0, "cab_h": 0.946, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 3, "rear": 3, "grille": 0, "rim": 0, "ex": 0, "fins": 2, "splitter": 0.1,
			"eng": {"cyl": 4, "pitch": 1.3, "growl": 0.4}}},
	{"id": "hxr", "paint": 8, "name": "KAZEMA HX-R", "class": "D", "price": 30000,
		"desc": "Pist hatchback'i. Büyük arka kanat, üçlü orta egzoz, önden çekişte en hızlısı.",
		"stats": {"kw": 235.0, "top": 75.0, "power": 6800.0, "grip": 1.12, "steer": 1.12, "nitro": 1.0, "mass": 1430.0},
		"body": {"model": "hxr", "L": 1.011, "W": 0.94, "H": 1.085, "ws": 0.943, "cab": 0.0, "cab_h": 1.085, "nose": 0.0, "tail": 0.0, "wing": 2,
			"box": 0.45, "doors": 4, "head": 0, "rear": 2, "grille": 0, "rim": 4, "ex": 2, "fins": 5, "splitter": 0.4, "vents": true,
			"eng": {"cyl": 4, "pitch": 1.35, "growl": 0.55}}},
	{"id": "terra", "paint": 7, "name": "TAKUMI TERRA 4X4", "class": "C", "price": 36000,
		"desc": "Dayanıklı arazi aracı. Ağır ve yüksek ama hiçbir yolda durmaz.",
		"stats": {"kw": 305.0, "top": 62.0, "power": 7800.0, "grip": 0.94, "steer": 0.86, "nitro": 1.0, "mass": 2500.0},
		"body": {"model": "terra", "L": 1.052, "W": 1.0, "H": 1.2, "ws": 1.143, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 0.8, "doors": 4, "head": 1, "rear": 1, "grille": 1, "rim": 1, "ex": 0, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 6, "pitch": 0.75, "growl": 0.5}}},
	{"id": "rally", "paint": 1, "name": "HAYASE RALLY 4WD", "class": "C", "price": 42000,
		"desc": "Dört çeker ralli sedanı. Kaput hava alığı, dev kanat, virajdan çıkışta rakipsiz.",
		"stats": {"kw": 230.0, "top": 70.0, "power": 7000.0, "grip": 1.16, "steer": 1.06, "nitro": 1.0, "mass": 1520.0},
		"body": {"model": "rally", "L": 0.978, "W": 0.94, "H": 1.131, "ws": 0.943, "cab": 0.0, "cab_h": 1.131, "nose": 0.0, "tail": 0.0, "wing": 2,
			"box": 0.45, "doors": 4, "head": 0, "rear": 2, "grille": 0, "rim": 4, "ex": 0, "fins": 3, "splitter": 0.3, "scoop": true,
			"eng": {"cyl": 4, "pitch": 1.05, "growl": 0.8}}},
	{"id": "zeta", "paint": 3, "name": "HAYASE ZETA", "class": "C", "price": 48000,
		"desc": "Klasik çizgili arkadan itişli coupe. Çift turbo V6, uzun kaput.",
		"stats": {"kw": 300.0, "top": 72.0, "power": 7200.0, "grip": 1.03, "steer": 1.04, "nitro": 1.0, "mass": 1600.0},
		"body": {"model": "zeta", "L": 0.941, "W": 0.95, "H": 1.008, "ws": 0.971, "cab": 0.0, "cab_h": 1.008, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 4, "rear": 4, "grille": 0, "rim": 2, "ex": 0, "fins": 2, "splitter": 0.2,
			"eng": {"cyl": 6, "pitch": 1.1, "growl": 0.55}}},
	{"id": "sora", "paint": 5, "name": "TAKUMI SORA", "class": "C", "price": 54000,
		"desc": "Kısa, geniş spor coupe. Sıralı altı silindir ve çift kabarcık tavan.",
		"stats": {"kw": 285.0, "top": 72.0, "power": 7300.0, "grip": 1.07, "steer": 1.07, "nitro": 1.0, "mass": 1520.0},
		"body": {"model": "sora", "L": 0.911, "W": 0.95, "H": 0.992, "ws": 0.971, "cab": 0.0, "cab_h": 0.992, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 0, "rear": 4, "grille": 0, "rim": 0, "ex": 0, "fins": 3, "splitter": 0.35,
			"eng": {"cyl": 6, "pitch": 1.15, "growl": 0.5}}},
	{"id": "quadra", "paint": 0, "name": "CORSETTI QUADRA", "class": "C", "price": 60000,
		"desc": "İtalyan performans sedanı. Kalkan ızgara, dörtlü egzoz, V6 biturbo.",
		"stats": {"kw": 375.0, "top": 85.0, "power": 7700.0, "grip": 1.05, "steer": 1.07, "nitro": 1.0, "mass": 1580.0},
		"body": {"model": "quadra", "L": 1.041, "W": 0.94, "H": 1.1, "ws": 0.971, "cab": 0.0, "cab_h": 1.1, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.45, "doors": 4, "head": 4, "rear": 4, "grille": 2, "rim": 2, "ex": 0, "fins": 3, "splitter": 0.25,
			"eng": {"cyl": 6, "pitch": 1.2, "growl": 0.6}}},
	{"id": "raven", "paint": 6, "name": "HARGROVE RAVEN", "class": "C", "price": 66000,
		"desc": "Amerikan kas coupe'si. Dar camlar, geniş gövde, gürleyen V8.",
		"stats": {"kw": 340.0, "top": 80.0, "power": 7900.0, "grip": 1.02, "steer": 0.98, "nitro": 1.05, "mass": 1700.0},
		"body": {"model": "raven", "L": 1.037, "W": 0.99, "H": 1.038, "ws": 1.0, "cab": 0.0, "cab_h": 1.038, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 4, "rear": 4, "grille": 0, "rim": 3, "ex": 0, "fins": 2, "splitter": 0.2, "vents": true,
			"eng": {"cyl": 8, "pitch": 0.85, "growl": 0.9}}},
	{"id": "eclipse", "paint": 3, "name": "CALDER FASTBACK", "class": "C", "price": 72000,
		"desc": "Efsanevi fastback kas otomobili. Üçlü dikey stoplar, V8 sesi. Polis aracı da bu.",
		"stats": {"kw": 360.0, "top": 78.0, "power": 8000.0, "grip": 1.0, "steer": 0.98, "nitro": 1.05, "mass": 1750.0},
		"body": {"model": "eclipse", "L": 1.004, "W": 0.99, "H": 1.077, "ws": 1.0, "cab": 0.0, "cab_h": 1.077, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 0, "rear": 2, "grille": 0, "rim": 2, "ex": 0, "fins": 2, "splitter": 0.2, "vents": true,
			"eng": {"cyl": 8, "pitch": 0.9, "growl": 0.85}}},
	{"id": "falcon", "paint": 10, "name": "VANDORF 9R", "class": "B", "price": 80000,
		"desc": "Arkadan motorlu efsane coupe. Yuvarlak farlar, geniş arka çamurluklar, keskin direksiyon.",
		"stats": {"kw": 360.0, "top": 85.0, "power": 7900.0, "grip": 1.12, "steer": 1.1, "nitro": 1.0, "mass": 1500.0},
		"body": {"model": "falcon", "L": 0.904, "W": 1.0, "H": 1.0, "ws": 0.986, "cab": 0.0, "cab_h": 1.0, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 3, "rear": 0, "grille": 0, "rim": 0, "ex": 0, "fins": 4, "splitter": 0.3,
			"eng": {"cyl": 6, "pitch": 1.1, "growl": 0.5}}},
	{"id": "sovereign", "paint": 5, "name": "KESSLER K3 CS", "class": "B", "price": 88000,
		"desc": "Alman performans sedanı. Çift böbrek ızgara, dört kapı, sıralı altı silindir.",
		"stats": {"kw": 375.0, "top": 80.0, "power": 8300.0, "grip": 1.08, "steer": 1.04, "nitro": 1.05, "mass": 1730.0},
		"body": {"model": "sovereign", "L": 1.055, "W": 0.98, "H": 1.1, "ws": 1.0, "cab": 0.0, "cab_h": 1.1, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.45, "doors": 4, "head": 4, "rear": 4, "grille": 1, "rim": 3, "ex": 0, "fins": 3, "splitter": 0.2,
			"eng": {"cyl": 6, "pitch": 1.05, "growl": 0.6}}},
	{"id": "outlaw", "paint": 9, "name": "HARGROVE OUTLAW", "class": "B", "price": 95000,
		"desc": "Dev kas otomobili. Kompresörlü V8, dörtlü farlar, düz yolda canavar.",
		"stats": {"kw": 530.0, "top": 88.0, "power": 9200.0, "grip": 0.98, "steer": 0.94, "nitro": 1.1, "mass": 2000.0},
		"body": {"model": "outlaw", "L": 1.089, "W": 0.99, "H": 1.115, "ws": 1.0, "cab": 0.0, "cab_h": 1.115, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.45, "doors": 2, "head": 1, "rear": 0, "grille": 1, "rim": 1, "ex": 0, "fins": 2, "splitter": 0.15, "scoop": true,
			"eng": {"cyl": 8, "pitch": 0.8, "growl": 1.0}}},
	{"id": "gtx", "paint": 7, "name": "HAYASE GT-X", "class": "B", "price": 102000,
		"desc": "Japon süper coupe'si. Dört çeker, çift turbo V6, dörtlü yuvarlak stop.",
		"stats": {"kw": 420.0, "top": 87.0, "power": 8900.0, "grip": 1.18, "steer": 1.04, "nitro": 1.1, "mass": 1750.0},
		"body": {"model": "gtx", "L": 1.026, "W": 0.99, "H": 1.054, "ws": 1.0, "cab": 0.0, "cab_h": 1.054, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 0, "rear": 3, "grille": 0, "rim": 4, "ex": 0, "fins": 4, "splitter": 0.3, "vents": true,
			"eng": {"cyl": 6, "pitch": 1.2, "growl": 0.6}}},
	{"id": "tourer", "paint": 8, "name": "AUREN TOURER 600", "class": "B", "price": 110000,
		"desc": "Süper station wagon. Tavan rayları, geniş gövde, V8 ile aile taşırken bile hızlı.",
		"stats": {"kw": 441.0, "top": 85.0, "power": 9000.0, "grip": 1.1, "steer": 0.98, "nitro": 1.05, "mass": 2070.0},
		"body": {"model": "tourer", "L": 1.081, "W": 0.98, "H": 1.123, "ws": 1.029, "cab": 0.0, "cab_h": 1.123, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.45, "doors": 4, "head": 4, "rear": 0, "grille": 1, "rim": 3, "ex": 0, "fins": 4, "splitter": 0.2,
			"eng": {"cyl": 8, "pitch": 0.95, "growl": 0.7}}},
	{"id": "fort", "paint": 1, "name": "STERNWALD FORT 6.3", "class": "B", "price": 118000,
		"desc": "Kutu gibi efsane arazi aracı. Yuvarlak farlar, yedek lastik, yan egzozlar.",
		"stats": {"kw": 430.0, "top": 66.0, "power": 9000.0, "grip": 0.96, "steer": 0.86, "nitro": 1.05, "mass": 2560.0},
		"body": {"model": "fort", "L": 1.066, "W": 1.0, "H": 1.2, "ws": 1.114, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 1.0, "doors": 4, "head": 3, "rear": 1, "grille": 1, "rim": 1, "ex": 0, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.8, "growl": 0.85}}},
	{"id": "imperial", "paint": 8, "name": "ASHCROFT V12 GT", "class": "A", "price": 126000,
		"desc": "Uzun kaputlu İngiliz grand tourer. Asil V12, rahat ve çok hızlı.",
		"stats": {"kw": 470.0, "top": 89.0, "power": 8800.0, "grip": 1.04, "steer": 0.98, "nitro": 1.05, "mass": 1760.0},
		"body": {"model": "imperial", "L": 1.037, "W": 1.03, "H": 0.985, "ws": 1.014, "cab": 0.0, "cab_h": 0.985, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 4, "rear": 2, "grille": 2, "rim": 3, "ex": 0, "fins": 3, "splitter": 0.25,
			"eng": {"cyl": 12, "pitch": 0.95, "growl": 0.45}}},
	{"id": "noctis", "paint": 10, "name": "STERNWALD GT R", "class": "A", "price": 134000,
		"desc": "Uzun burunlu Alman spor coupe'si. Dikey çubuklu ızgara, V8 biturbo.",
		"stats": {"kw": 430.0, "top": 88.0, "power": 8800.0, "grip": 1.1, "steer": 1.02, "nitro": 1.1, "mass": 1650.0},
		"body": {"model": "noctis", "L": 0.97, "W": 1.02, "H": 0.992, "ws": 1.029, "cab": 0.0, "cab_h": 0.992, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 0, "rear": 4, "grille": 1, "rim": 1, "ex": 0, "fins": 3, "splitter": 0.2, "vents": true,
			"eng": {"cyl": 8, "pitch": 0.85, "growl": 0.85}}},
	{"id": "desert", "paint": 4, "name": "CALDER DESERT RX", "class": "A", "price": 142000,
		"desc": "Çöl kamyoneti. Uzun süspansiyon, tavan ışık barı, kompresörlü V8.",
		"stats": {"kw": 522.0, "top": 64.0, "power": 9400.0, "grip": 0.95, "steer": 0.84, "nitro": 1.1, "mass": 2650.0},
		"body": {"model": "desert", "L": 1.362, "W": 1.08, "H": 1.2, "ws": 1.257, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 0.8, "doors": 4, "head": 1, "rear": 1, "grille": 1, "rim": 1, "ex": 0, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.75, "growl": 0.9}}},
	{"id": "summit", "paint": 10, "name": "BRAMLEY SUMMIT", "class": "A", "price": 150000,
		"desc": "Lüks performans SUV'si. Yüzen tavan, ince stoplar, V8 ile şaşırtıcı hızlı.",
		"stats": {"kw": 460.0, "top": 80.0, "power": 9400.0, "grip": 0.98, "steer": 0.9, "nitro": 1.1, "mass": 2300.0},
		"body": {"model": "summit", "L": 1.107, "W": 1.04, "H": 1.2, "ws": 1.143, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 0.8, "doors": 4, "head": 5, "rear": 4, "grille": 1, "rim": 1, "ex": 0, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.8, "growl": 0.6}}},
	{"id": "toro", "paint": 2, "name": "TORREZZA TORO", "class": "A", "price": 165000,
		"desc": "Süper SUV. Keskin çizgiler, V8 biturbo, süper otomobil gibi hızlanır.",
		"stats": {"kw": 490.0, "top": 85.0, "power": 9600.0, "grip": 1.04, "steer": 0.96, "nitro": 1.1, "mass": 2200.0},
		"body": {"model": "toro", "L": 1.107, "W": 1.04, "H": 1.2, "ws": 1.143, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.8, "doors": 4, "head": 0, "rear": 2, "grille": 0, "rim": 2, "ex": 0, "fins": 4, "splitter": 0.2,
			"eng": {"cyl": 8, "pitch": 1.0, "growl": 0.8}}},
	{"id": "aero", "paint": 6, "name": "VOLTIS AERO S", "class": "A", "price": 180000,
		"desc": "Elektrikli sedan. Kapalı ön yüz, sessiz ama anında tork, inanılmaz kalkış.",
		"stats": {"kw": 750.0, "top": 89.0, "power": 11000.0, "grip": 1.08, "steer": 0.98, "nitro": 1.2, "mass": 2160.0},
		"body": {"model": "aero", "L": 1.092, "W": 0.98, "H": 1.115, "ws": 1.029, "cab": 0.0, "cab_h": 1.115, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 0.45, "doors": 4, "head": 4, "rear": 4, "grille": 0, "rim": 5, "ex": 3, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 0, "pitch": 0.7, "growl": 0.0}}},
	{"id": "phantom", "paint": 5, "name": "VANDORF VOLTA E", "class": "A", "price": 195000,
		"desc": "Elektrikli spor sedan. Dörtlü far, alçak gövde, düşük ağırlık merkezi.",
		"stats": {"kw": 560.0, "top": 78.0, "power": 10500.0, "grip": 1.1, "steer": 1.0, "nitro": 1.15, "mass": 2300.0},
		"body": {"model": "phantom", "L": 1.07, "W": 1.0, "H": 1.062, "ws": 1.029, "cab": 0.0, "cab_h": 1.062, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.45, "doors": 4, "head": 1, "rear": 0, "grille": 0, "rim": 5, "ex": 3, "fins": 3, "splitter": 0.1,
			"eng": {"cyl": 0, "pitch": 0.75, "growl": 0.0}}},
	{"id": "r10", "paint": 9, "name": "AUREN R10", "class": "S", "price": 215000,
		"desc": "Orta motorlu V10 süper otomobil. Yan hava girişleri, dört çeker, yüksek devir.",
		"stats": {"kw": 456.0, "top": 90.0, "power": 9600.0, "grip": 1.16, "steer": 1.08, "nitro": 1.1, "mass": 1590.0},
		"body": {"model": "r10", "L": 0.978, "W": 1.0, "H": 0.954, "ws": 1.0, "cab": 0.0, "cab_h": 0.954, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 0, "rear": 4, "grille": 0, "rim": 2, "ex": 0, "fins": 5, "splitter": 0.35,
			"eng": {"cyl": 10, "pitch": 1.3, "growl": 0.55}}},
	{"id": "zr8", "paint": 7, "name": "HARGROVE ZR8", "class": "S", "price": 235000,
		"desc": "Orta motorlu Amerikan süper otomobili. Dörtlü orta egzoz, düz krank V8.",
		"stats": {"kw": 480.0, "top": 87.0, "power": 9800.0, "grip": 1.18, "steer": 1.08, "nitro": 1.1, "mass": 1560.0},
		"body": {"model": "zr8", "L": 1.004, "W": 1.02, "H": 0.946, "ws": 1.0, "cab": 0.0, "cab_h": 0.946, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 0, "rear": 4, "grille": 0, "rim": 4, "ex": 1, "fins": 4, "splitter": 0.4,
			"eng": {"cyl": 8, "pitch": 1.25, "growl": 0.75}}},
	{"id": "rossa", "paint": 0, "name": "VELARDI ROSSA 8", "class": "S", "price": 255000,
		"desc": "İtalyan orta motorlu V8. Yuvarlak çift stoplar, kıvrak ve çok hızlı.",
		"stats": {"kw": 530.0, "top": 94.0, "power": 10400.0, "grip": 1.18, "steer": 1.1, "nitro": 1.15, "mass": 1435.0},
		"body": {"model": "rossa", "L": 0.978, "W": 1.03, "H": 0.931, "ws": 1.0, "cab": 0.0, "cab_h": 0.931, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 0, "rear": 3, "grille": 0, "rim": 2, "ex": 0, "fins": 5, "splitter": 0.4,
			"eng": {"cyl": 8, "pitch": 1.4, "growl": 0.5}}},
	{"id": "vortex", "paint": 4, "name": "CALDER LE MANS", "class": "S", "price": 275000,
		"desc": "Yarış kökenli süper otomobil. Uçan payandalar, dev kanat, en yüksek viraj tutuşu.",
		"stats": {"kw": 480.0, "top": 92.0, "power": 9600.0, "grip": 1.3, "steer": 1.16, "nitro": 1.0, "mass": 1385.0},
		"body": {"model": "vortex", "L": 1.0, "W": 1.05, "H": 0.854, "ws": 1.014, "cab": 0.0, "cab_h": 0.854, "nose": 0.0, "tail": 0.0, "wing": 2,
			"box": 0.0, "doors": 2, "head": 0, "rear": 3, "grille": 0, "rim": 4, "ex": 2, "fins": 6, "splitter": 0.5, "vents": true,
			"eng": {"cyl": 6, "pitch": 1.35, "growl": 0.35}}},
	{"id": "velocity", "paint": 6, "name": "HALDEN 7S", "class": "S", "price": 300000,
		"desc": "Hafif karbon gövdeli süper otomobil. Göz çukuru farlar, V8 biturbo.",
		"stats": {"kw": 900.0, "top": 100.0, "power": 13000.0, "grip": 1.26, "steer": 1.02, "nitro": 1.4, "mass": 1420.0, "aero": 0.65, "tank": 1.4},
		"body": {"model": "velocity", "L": 0.985, "W": 1.07, "H": 0.923, "ws": 1.0, "cab": 0.0, "cab_h": 0.923, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 0, "rear": 4, "grille": 0, "rim": 4, "ex": 0, "fins": 5, "splitter": 0.55,
			"eng": {"cyl": 8, "pitch": 1.55, "growl": 0.4}}},
	{"id": "venom", "paint": 2, "name": "TORREZZA VENTO V12", "class": "S", "price": 330000,
		"desc": "Kama burunlu V12 süper otomobil. Makas kapılar, Y stoplar, çığlık atan motor.",
		"stats": {"kw": 740.0, "top": 94.0, "power": 11000.0, "grip": 1.18, "steer": 1.05, "nitro": 1.2, "mass": 1550.0},
		"body": {"model": "venom", "L": 0.996, "W": 1.09, "H": 0.877, "ws": 1.029, "cab": 0.0, "cab_h": 0.877, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 2, "rear": 2, "grille": 0, "rim": 2, "ex": 2, "fins": 6, "splitter": 0.45, "vents": true,
			"eng": {"cyl": 12, "pitch": 1.3, "growl": 0.55}}},
	{"id": "aurelion", "paint": 1, "name": "ORSAY W16", "class": "X", "price": 380000,
		"desc": "Ultra lüks hiper otomobil. At nalı ızgara, dörtlü farlar, düzlükte 450 km/s üstü.",
		"stats": {"kw": 1100.0, "top": 115.0, "power": 20000.0, "grip": 1.22, "steer": 0.96, "nitro": 2.3, "mass": 1950.0, "aero": 0.45, "tank": 2.0},
		"body": {"model": "aurelion", "L": 1.0, "W": 1.1, "H": 0.931, "ws": 1.029, "cab": 0.0, "cab_h": 0.931, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 1, "rear": 0, "grille": 2, "rim": 3, "ex": 1, "fins": 5, "splitter": 0.35, "fin": true,
			"eng": {"cyl": 16, "pitch": 0.9, "growl": 0.75}}},
	{"id": "titanium", "paint": 7, "name": "VOLTIS NOVA", "class": "X", "price": 440000,
		"desc": "Elektrikli hiper otomobil. Dört motor, aero jantlar, nitroyla 500 km/s.",
		"stats": {"kw": 1250.0, "top": 122.0, "power": 23000.0, "grip": 1.28, "steer": 1.0, "nitro": 2.6, "mass": 1380.0, "aero": 0.4, "tank": 2.2},
		"body": {"model": "titanium", "L": 1.015, "W": 1.1, "H": 0.931, "ws": 1.029, "cab": 0.0, "cab_h": 0.931, "nose": 0.0, "tail": 0.0, "wing": 1,
			"box": 0.0, "doors": 2, "head": 5, "rear": 0, "grille": 0, "rim": 5, "ex": 3, "fins": 6, "splitter": 0.5,
			"eng": {"cyl": 0, "pitch": 1.2, "growl": 0.0}}},
	{"id": "vanta", "paint": 8, "name": "VANTA RS", "class": "B", "price": 72000,
		"desc": "Alçak burunlu, arkadan itişli V8 spor coupe. Dengeli şasi ve güçlü ara hızlanma.",
		"stats": {"kw": 390.0, "top": 82.0, "power": 8200.0, "grip": 1.08, "steer": 1.04, "nitro": 1.05, "mass": 1510.0},
		"body": {"model": "vanta", "L": 0.96, "W": 1.01, "H": 0.91, "ws": 0.986, "cab": 0.0, "cab_h": 0.91, "nose": 0.02, "tail": 0.0, "wing": 1, "box": 0.0, "doors": 2, "head": 2, "rear": 3, "grille": 1, "rim": 3, "ex": 0, "fins": 4, "splitter": 0.3, "eng": {"cyl": 8, "pitch": 1.25, "growl": 0.7}}},
	{"id": "celeste", "paint": 1, "name": "CELESTE GT", "class": "B", "price": 88000,
		"desc": "Uzun kaputlu grand tourer. Yüksek hız dengesi ve konforlu uzun yol karakteri.",
		"stats": {"kw": 360.0, "top": 86.0, "power": 7900.0, "grip": 1.04, "steer": 0.98, "nitro": 1.0, "mass": 1680.0},
		"body": {"model": "celeste", "L": 1.08, "W": 0.99, "H": 1.02, "ws": 1.0, "cab": 0.0, "cab_h": 1.02, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 4, "rear": 0, "grille": 2, "rim": 1, "ex": 1, "fins": 2, "splitter": 0.15, "eng": {"cyl": 8, "pitch": 1.05, "growl": 0.6}}},
	{"id": "ardent", "paint": 0, "name": "ARDENT V12", "class": "S", "price": 285000,
		"desc": "Geniş izli, orta motorlu V12 pist otomobili. Keskin aerodinamik ve yüksek viraj tutuşu.",
		"stats": {"kw": 690.0, "top": 96.0, "power": 11200.0, "grip": 1.24, "steer": 1.12, "nitro": 1.18, "mass": 1460.0},
		"body": {"model": "ardent", "L": 1.02, "W": 1.08, "H": 0.88, "ws": 1.029, "cab": 0.0, "cab_h": 0.88, "nose": 0.05, "tail": 0.0, "wing": 2, "box": 0.0, "doors": 2, "head": 5, "rear": 2, "grille": 0, "rim": 4, "ex": 4, "fins": 7, "splitter": 0.5, "vents": true, "eng": {"cyl": 12, "pitch": 1.42, "growl": 0.62}}},
	{"id": "kestrel", "paint": 6, "name": "KESTREL X", "class": "A", "price": 168000,
		"desc": "Hafif, elektrik destekli dört kapılı performans sedanı. Ani tork ve hızlı yön değişimi.",
		"stats": {"kw": 620.0, "top": 91.0, "power": 10300.0, "grip": 1.12, "steer": 1.08, "nitro": 1.25, "mass": 1840.0},
		"body": {"model": "kestrel", "L": 1.03, "W": 0.97, "H": 1.18, "ws": 1.0, "cab": 0.0, "cab_h": 1.18, "nose": 0.02, "tail": 0.0, "wing": 1, "box": 0.3, "doors": 4, "head": 0, "rear": 1, "grille": 0, "rim": 5, "ex": 3, "fins": 2, "splitter": 0.18, "eng": {"cyl": 0, "pitch": 1.1, "growl": 0.0}}},
	{"id": "monarch", "paint": 3, "name": "MONARCH S", "class": "A", "price": 210000,
		"desc": "El işçiliği hissi veren büyük lüks coupe. Uzun dingil mesafesi ve yüksek sürat konforu.",
		"stats": {"kw": 510.0, "top": 88.0, "power": 9600.0, "grip": 1.06, "steer": 0.94, "nitro": 1.1, "mass": 1980.0},
		"body": {"model": "monarch", "L": 1.12, "W": 1.02, "H": 1.12, "ws": 1.029, "cab": 0.0, "cab_h": 1.12, "nose": -0.02, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 1, "rear": 4, "grille": 2, "rim": 1, "ex": 1, "fins": 1, "splitter": 0.08, "eng": {"cyl": 12, "pitch": 0.95, "growl": 0.5}}},
	{"id": "atlas", "paint": 7, "name": "ATLAS R", "class": "B", "price": 112000,
		"desc": "Geniş gövdeli performans SUV. Yüksek sürüş pozisyonu, dört çeker ve güçlü çekiş.",
		"stats": {"kw": 440.0, "top": 79.0, "power": 9000.0, "grip": 1.1, "steer": 0.96, "nitro": 1.08, "mass": 2180.0},
		"body": {"model": "atlas", "L": 1.14, "W": 1.1, "H": 1.65, "ws": 1.2, "cab": 0.0, "cab_h": 1.65, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 0.7, "doors": 4, "head": 3, "rear": 2, "grille": 1, "rim": 2, "ex": 1, "fins": 0, "splitter": 0.05, "eng": {"cyl": 8, "pitch": 0.95, "growl": 0.65}}},
	{"id": "solstice", "paint": 9, "name": "SOLSTICE E", "class": "S", "price": 345000,
		"desc": "Tam elektrikli hiper coupe. Dört motorlu çekiş, kapalı ön yüz ve düşük ağırlık merkezi.",
		"stats": {"kw": 1050.0, "top": 108.0, "power": 15800.0, "grip": 1.3, "steer": 1.1, "nitro": 1.55, "mass": 1720.0, "aero": 0.48, "tank": 1.8},
		"body": {"model": "solstice", "L": 1.0, "W": 1.07, "H": 0.9, "ws": 1.0, "cab": 0.0, "cab_h": 0.9, "nose": 0.08, "tail": 0.0, "wing": 2, "box": 0.0, "doors": 2, "head": 5, "rear": 0, "grille": 0, "rim": 5, "ex": 3, "fins": 6, "splitter": 0.48, "vents": true, "eng": {"cyl": 0, "pitch": 1.2, "growl": 0.0}}},
	{"id": "tempest", "paint": 5, "name": "TEMPEST XR", "class": "C", "price": 54000,
		"desc": "Ralli ayarlı kompakt spor hatchback. Kısa oranlı şanzıman ve bozuk zeminde yüksek kontrol.",
		"stats": {"kw": 280.0, "top": 74.0, "power": 7200.0, "grip": 1.14, "steer": 1.12, "nitro": 1.0, "mass": 1320.0},
		"body": {"model": "tempest", "L": 0.94, "W": 0.95, "H": 1.2, "ws": 1.08, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 2, "box": 0.25, "doors": 4, "head": 2, "rear": 1, "grille": 0, "rim": 4, "ex": 0, "fins": 3, "splitter": 0.24, "eng": {"cyl": 4, "pitch": 1.4, "growl": 0.48}}},
	# 7.8 (sahip 2026-12-17: "Bunları ekle oyuna", 10 araç görseli): görsellerdeki kurgusal markalar, gerçek logo yok
	{"id": "heritage72", "paint": 0, "name": "TERVAN HERITAGE 72", "class": "A", "price": 98000,
		"desc": "Kırmızı klasik Amerikan kas coupe. Uzun kaput, çift yuvarlak far, krom tampon ve güçlü V8.",
		"stats": {"kw": 305.7, "top": 69.444, "power": 10200, "grip": 1.02, "steer": 0.96, "nitro": 1.25, "mass": 1780},
		"body": {"model": "heritage72", "L": 1.0, "W": 0.98, "H": 1.0, "ws": 0.957, "cab": 0.0, "cab_h": 1.0, "nose": -0.03, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 3, "rear": 3, "grille": 1, "rim": 1, "ex": 0, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.8, "growl": 0.9}}},
	{"id": "regents", "paint": 5, "name": "ASTERON REGENT S", "class": "S", "price": 136000,
		"desc": "Siyah-kırmızı aero gövdeli hiper otomobil. Keskin LED farlar, karbon splitter, büyük arka kanat ve çift turbo V6.",
		"stats": {"kw": 324.4, "top": 77.222, "power": 10500, "grip": 1.14, "steer": 1.04, "nitro": 1.35, "mass": 1680},
		"body": {"model": "regents", "L": 1.06, "W": 0.98, "H": 1.15, "ws": 1.0, "cab": 0.0, "cab_h": 1.15, "nose": 0.02, "tail": 0.0, "wing": 1,
			"box": 0.3, "doors": 4, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 4, "fins": 3, "splitter": 0.25, "vents": true,
			"eng": {"cyl": 6, "pitch": 1.1, "growl": 0.65}}},
	{"id": "zevran", "paint": 12, "name": "ZEVRAN SPORTCLASSIC", "class": "A", "price": 248000,
		"desc": "Gümüş renkli orta motorlu süper otomobil. Kocaman arka kanat, kırmızı çizgiler, bağıran V10.",
		"stats": {"kw": 387.8, "top": 81.944, "power": 12500, "grip": 1.16, "steer": 1.08, "nitro": 1.45, "mass": 1490},
		"body": {"model": "zevran", "L": 1.0, "W": 1.07, "H": 0.9, "ws": 1.029, "cab": 0.0, "cab_h": 0.9, "nose": 0.05, "tail": 0.0, "wing": 2,
			"box": 0.0, "doors": 2, "head": 2, "rear": 2, "grille": 0, "rim": 4, "ex": 4, "fins": 6, "splitter": 0.5, "vents": true,
			"eng": {"cyl": 10, "pitch": 1.45, "growl": 0.6}}},
	{"id": "asteron9r", "paint": 0, "name": "ASTERON 9R", "class": "S", "price": 395000,
		"desc": "Kırmızı-karbon hiper otomobil. Kaz boynu arka kanat, hava kanallı kaput ve 483 beygirlik altı silindirli performans motoru.",
		"stats": {"kw": 360.2, "top": 85.000, "power": 11200, "grip": 1.22, "steer": 1.06, "nitro": 1.65, "mass": 1520, "aero": 0.45, "tank": 1.9},
		"body": {"model": "asteron9r", "L": 1.0, "W": 1.08, "H": 0.9, "ws": 1.029, "cab": 0.0, "cab_h": 0.9, "nose": 0.06, "tail": 0.0, "wing": 2,
			"box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 7, "splitter": 0.5, "vents": true,
			"eng": {"cyl": 6, "pitch": 1.35, "growl": 0.7}}},
	{"id": "fr1", "paint": 0, "name": "F-SPEED FR-1", "class": "X", "price": 460000,
		"desc": "F-SPEED'in kendi hiper otomobili. Burnunda F rozeti, LED bant farlar, köpek balığı yüzgeci, nitroyla 500 km/s.",
		"stats": {"kw": 1280.0, "top": 123.0, "power": 23500.0, "grip": 1.3, "steer": 1.04, "nitro": 2.6, "mass": 1400.0, "aero": 0.4, "tank": 2.2},
		"body": {"model": "fr1", "L": 1.0, "W": 1.09, "H": 0.9, "ws": 1.029, "cab": 0.0, "cab_h": 0.9, "nose": 0.06, "tail": 0.0, "wing": 2,
			"box": 0.0, "doors": 2, "head": 5, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 7, "splitter": 0.5, "vents": true, "fin": true,
			"eng": {"cyl": 12, "pitch": 1.4, "growl": 0.7}}},
	{"id": "trailforge", "paint": 11, "name": "VEXARA TRAILFORGE 4X4", "class": "A", "price": 122000,
		"desc": "Zeytin yeşili arazi SUV'si. Tavan ışık barı, kalın arazi lastikleri, dört çeker V8.",
		"stats": {"kw": 279.6, "top": 61.111, "power": 9800, "grip": 1.08, "steer": 0.9, "nitro": 1.2, "mass": 2380},
		"body": {"model": "trailforge", "L": 1.1, "W": 1.06, "H": 1.2, "ws": 1.2, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 1.0, "doors": 4, "head": 5, "rear": 0, "grille": 1, "rim": 2, "ex": 1, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.8, "growl": 0.85}}},
	{"id": "ironclad", "paint": 5, "name": "DRAKON IRONCLAD 6X6", "class": "S", "price": 176000,
		"desc": "Kum rengi altı tekerli çöl canavarı. Üç aks, dev lastikler, ön koruma demiri ve tavan ışıkları.",
		"stats": {"kw": 462.3, "top": 88.889, "power": 14500, "grip": 1.05, "steer": 0.82, "nitro": 1.35, "mass": 3400},
		"body": {"model": "ironclad", "L": 1.42, "W": 1.1, "H": 1.2, "ws": 1.257, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 1.0, "doors": 4, "head": 2, "rear": 1, "grille": 1, "rim": 1, "ex": 1, "fins": 0, "splitter": 0.0, "six": true,
			"eng": {"cyl": 8, "pitch": 0.7, "growl": 0.95}}},
	{"id": "goliath", "paint": 5, "name": "F-SPEED GOLIATH 6X6", "class": "A", "price": 198000,
		"desc": "F-SPEED'in siyah 6x6 kamyoneti. Kırmızı detaylar, LED ışık barı, altı tekerden çekiş.",
		"stats": {"kw": 620.0, "top": 65.0, "power": 10800.0, "grip": 1.02, "steer": 0.8, "nitro": 1.15, "mass": 3500.0},
		"body": {"model": "goliath", "L": 1.42, "W": 1.12, "H": 1.2, "ws": 1.257, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 1.0, "doors": 4, "head": 5, "rear": 0, "grille": 1, "rim": 2, "ex": 1, "fins": 0, "splitter": 0.0, "six": true,
			"eng": {"cyl": 8, "pitch": 0.72, "growl": 1.0}}},
	{"id": "norvex", "paint": 1, "name": "NORVEX MONTERO GT", "class": "S", "price": 372000,
		"desc": "Elektrik mavisi geniş gövdeli GT hiper otomobil. Beyaz LED imzalı farlar, karbon aero paket ve büyük arka kanat.",
		"stats": {"kw": 380.3, "top": 86.667, "power": 11800, "grip": 1.24, "steer": 1.07, "nitro": 1.7, "mass": 1510, "aero": 0.45, "tank": 1.8},
		"body": {"model": "norvex", "L": 1.0, "W": 1.08, "H": 0.9, "ws": 1.029, "cab": 0.0, "cab_h": 0.9, "nose": 0.06, "tail": 0.0, "wing": 2,
			"box": 0.0, "doors": 2, "head": 2, "rear": 2, "grille": 0, "rim": 4, "ex": 2, "fins": 6, "splitter": 0.5, "vents": true,
			"eng": {"cyl": 8, "pitch": 1.3, "growl": 0.75}}},
	{"id": "riva58", "paint": 13, "name": "RIVA OLDTIMER 58", "class": "B", "price": 74000,
		"desc": "Turkuaz-krem 1958 klasiği. Yuvarlak farlar, kromlu ızgara, beyaz yanaklı lastikler ve sakin dört silindir.",
		"stats": {"kw": 208.8, "top": 58.333, "power": 7600, "grip": 0.98, "steer": 0.94, "nitro": 1, "mass": 1280},
		"body": {"model": "riva58", "L": 1.0, "W": 0.97, "H": 1.0, "ws": 0.957, "cab": 0.0, "cab_h": 1.0, "nose": -0.04, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 3, "rear": 3, "grille": 1, "rim": 1, "ex": 0, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 4, "pitch": 0.95, "growl": 0.5}}},
	{"id": "grandtour", "paint": 5, "name": "KALDOR GRAND TOUR", "class": "A", "price": 214000,
		"desc": "Siyah uzun lüks sedan. Dik krom ızgara, ince LED farlar, sessiz ve güçlü V12.",
		"stats": {"kw": 470.0, "top": 82.0, "power": 9400.0, "grip": 1.06, "steer": 0.94, "nitro": 1.1, "mass": 2450.0},
		"body": {"model": "grandtour", "L": 1.12, "W": 1.02, "H": 1.18, "ws": 1.0, "cab": 0.0, "cab_h": 1.18, "nose": 0.0, "tail": 0.0, "wing": 0,
			"box": 0.3, "doors": 4, "head": 0, "rear": 0, "grille": 1, "rim": 4, "ex": 4, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 12, "pitch": 0.85, "growl": 0.4}}},
	## 8.2: ilk hazır gerçekçi 3D model (sahip 2026-12-19 Sketchfab'tan gönderdi; CC-BY-4.0, yazar Vertex_Bro,
	## "realistic sports car"). Marka rozeti ve plaka çıkarıldı, kurgusal isim. Lisans notu: assets/cars/CREDITS.md
	{"id": "meridian", "paint": 0, "name": "MERIDIAN VX8", "class": "S", "price": 268000,
		"desc": "Gerçekçi orta motorlu süper otomobil. Karbon aero paketi, dev arka kanat, yükseğe dönen V8.",
		"stats": {"kw": 500.0, "top": 92.0, "power": 10600.0, "grip": 1.24, "steer": 1.08, "nitro": 1.2, "mass": 1560.0},
		"body": {"model": "meridian", "L": 0.9686, "W": 0.87, "H": 0.9, "ws": 0.914, "cab": 0.0, "cab_h": 0.9, "nose": 0.05, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 4, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 1.25, "growl": 0.8}}},
	{"id": "aerion", "paint": 0, "name": "AERION NX", "class": "S", "price": 242000,
		"desc": "Gerçekçi hibrit orta motorlu spor otomobil. Alçak burun, keskin LED farlar, dört çeker ve sessiz elektrik itişi.",
		"stats": {"kw": 427.0, "top": 85.0, "power": 10200.0, "grip": 1.26, "steer": 1.06, "nitro": 1.25, "mass": 1725.0},
		"body": {"model": "aerion", "L": 0.9742, "W": 0.86, "H": 0.9, "ws": 0.943, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 6, "pitch": 1.2, "growl": 0.6}}},
	{"id": "stormline", "paint": 12, "name": "STORMLINE GT3", "class": "X", "price": 388000,
		"desc": "Gerçekçi pist yarışı süper otomobili. Geniş çamurluklar, karbon difüzör, dev arka kanat ve çift turbo V8.",
		"stats": {"kw": 660.0, "top": 100.0, "power": 13200.0, "grip": 1.34, "steer": 1.1, "nitro": 1.4, "mass": 1300.0, "aero": 0.4},
		"body": {"model": "stormline", "L": 0.9926, "W": 0.935, "H": 0.9, "ws": 1.0, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 1.4, "growl": 0.75}}},
	{"id": "vanguard", "paint": 10, "name": "VANGUARD Z6", "class": "A", "price": 168000,
		"desc": "Gerçekçi ön motorlu klasik spor otomobil. Uzun kaput, yuvarlak çift stop, dört egzoz ve 7 litrelik V8.",
		"stats": {"kw": 375.0, "top": 88.0, "power": 9400.0, "grip": 1.14, "steer": 1.02, "nitro": 1.15, "mass": 1420.0},
		"body": {"model": "vanguard", "L": 0.9954, "W": 0.871, "H": 0.95, "ws": 0.959, "cab": 0.0, "cab_h": 0.95, "nose": 0.03, "tail": 0.0, "wing": 0,
			"box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0,
			"eng": {"cyl": 8, "pitch": 0.95, "growl": 0.9}}}
]

## 7.8: tekerlek konumları [x çarpanı (W), z (metre)]; 6x6 araçlarda (body.six) arka aksın önüne üçüncü aks eklenir
## (tools/make_cars.py axles() ile aynı). Yarış fiziği, menü ve küçük görseller hep bunu kullanır.
static func wheel_specs(body: Dictionary) -> Array:
	var L: float = body.get("L", 1.0)
	var r := wheel_r(body)
	var a := [[0.93, 1.38 * L], [-0.93, 1.38 * L], [0.95, -1.33 * L], [-0.95, -1.33 * L]]
	if body.get("six", false):
		var zm := -1.33 * L + 2.3 * r + 0.08
		a.append([0.95, zm])
		a.append([-0.95, zm])
	return a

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

## 7.2: araç listesindeki kategori (gövde tipine göre) ve etiket rengi
const CATEGORIES := ["HYPER", "SUPER", "GT", "LÜKS", "SUV", "OFF-ROAD"]
const CATEGORY_COLORS := {"HYPER": Color(1.0, 0.2, 0.16), "SUPER": Color(1.0, 0.6, 0.12), "GT": Color(0.3, 0.65, 1.0),
	"LÜKS": Color(0.8, 0.6, 1.0), "SUV": Color(0.35, 0.9, 0.55), "OFF-ROAD": Color(0.85, 0.7, 0.4)}
const _CATEGORY := {"titanium": "HYPER", "solstice": "HYPER", "ardent": "HYPER", "aurelion": "HYPER", "venom": "HYPER", "velocity": "HYPER", "vortex": "HYPER",
	"rossa": "SUPER", "zr8": "SUPER", "r10": "SUPER", "falcon": "SUPER", "hxr": "SUPER", "aero": "SUPER",
	"roadster": "GT", "celeste": "GT", "monarch": "GT", "zeta": "GT", "sora": "GT", "raven": "GT", "eclipse": "GT", "gtx": "GT", "imperial": "GT", "noctis": "GT",
	"outlaw": "GT", "vanta": "GT", "kestrel": "GT", "auren": "LÜKS", "piccolo": "LÜKS", "quadra": "LÜKS", "sovereign": "LÜKS", "tourer": "LÜKS", "phantom": "LÜKS",
	"summit": "SUV", "atlas": "SUV", "tempest": "OFF-ROAD", "toro": "SUV", "fort": "OFF-ROAD", "terra": "OFF-ROAD", "desert": "OFF-ROAD", "rally": "OFF-ROAD",
	"heritage72": "GT", "regents": "LÜKS", "zevran": "SUPER", "asteron9r": "HYPER", "fr1": "HYPER", "trailforge": "SUV", "ironclad": "OFF-ROAD", "goliath": "OFF-ROAD", "norvex": "HYPER", "riva58": "GT", "grandtour": "LÜKS", "meridian": "SUPER", "aerion": "SUPER", "stormline": "HYPER", "vanguard": "GT"}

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
