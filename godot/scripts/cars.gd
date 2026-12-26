class_name CarCatalog
extends RefCounted
## Araç kataloğu (7.0, sahip 2026-12-16: "gerçek dünyadaki arabalara benzesin, en az 30 araba, farklı markalar"):
## 8.4'ten beri 15 araç: 4 gerçekçi hazır 3D model + sahibin resimlerinden 11 araç. Adlar ve markalar kurgusaldır;
const CARS := [
	{"id": "asteron9r", "paint": 0, "name": "ASTERON 9R", "class": "X", "price": 0, "desc": "Karbon kaput, yüksek arka kanat ve çift turbolu V10. Uzun düzlüklerin favorisi.",
		"stats": {"kw": 762, "top": 108.3333, "power": 11200, "grip": 1.31, "steer": 1.04, "nitro": 1.65, "mass": 1395, "aero": 0.45, "tank": 1.9},
		"body": {"model": "asteron9r", "L": 1.0, "W": 1.08, "H": 0.9, "ws": 1.029, "cab": 0.0, "cab_h": 0.9, "nose": 0.06, "tail": 0.0, "wing": 2, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 7, "splitter": 0.5, "vents": true, "eng": {"cyl": 10, "pitch": 1.35, "growl": 0.7}}},
	{"id": "goliath", "paint": 5, "name": "GOLIATH 6×6", "class": "A", "price": 0, "desc": "Üç aks, altı çeker, tavan projektörleri ve koruma barı. Yüksek tork, dengeli dönüş.",
		"stats": {"kw": 630, "top": 67.7778, "power": 10800.0, "grip": 1.15, "steer": 0.92, "nitro": 1.15, "mass": 3350},
		"body": {"model": "goliath", "L": 1.42, "W": 1.16, "H": 1.2, "ws": 1.34, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 1.0, "doors": 4, "head": 5, "rear": 0, "grille": 1, "rim": 2, "ex": 1, "fins": 0, "splitter": 0.0, "six": true, "eng": {"cyl": 8, "pitch": 0.72, "growl": 1.0}}},
	{"id": "heritage72", "paint": 8, "name": "HERITAGE 72", "class": "A", "price": 0, "desc": "Bordo metalik gövde, dört yuvarlak far ve krom tampon. Atmosferik V8.",
		"stats": {"kw": 322, "top": 74.1667, "power": 10200, "grip": 1.14, "steer": 0.98, "nitro": 1.25, "mass": 1530},
		"body": {"model": "heritage72", "L": 1.032, "W": 0.98, "H": 1.0, "ws": 0.957, "cab": 0.0, "cab_h": 1.0, "nose": -0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 3, "rear": 3, "grille": 1, "rim": 3, "ex": 0, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 0.8, "growl": 0.9}}},
	{"id": "regents", "paint": 1, "name": "REGENT S", "class": "S", "price": 0, "desc": "Safir mavi spor sedan. Dört kapı, kısa spoyler ve seri vites geçişleri.",
		"stats": {"kw": 444, "top": 87.5, "power": 10500, "grip": 1.23, "steer": 1.03, "nitro": 1.35, "mass": 1810},
		"body": {"model": "regents", "L": 1.09, "W": 1.015, "H": 1.15, "ws": 1.0, "cab": 0.0, "cab_h": 1.15, "nose": 0.02, "tail": 0.0, "wing": 1, "box": 0.3, "doors": 4, "head": 0, "rear": 0, "grille": 0, "rim": 0, "ex": 4, "fins": 3, "splitter": 0.25, "vents": true, "eng": {"cyl": 6, "pitch": 1.1, "growl": 0.65}}},
	{"id": "aurelion", "paint": 5, "name": "ORSAY W16", "class": "X", "price": 0, "desc": "Ultra lüks hiper otomobil. At nalı ızgara, dörtlü farlar, düzlükte 450 km/s üstü.",
		"stats": {"kw": 1104, "top": 119.4444, "power": 20000.0, "grip": 1.305, "steer": 1.025, "nitro": 2.3, "mass": 1980, "aero": 0.45, "tank": 2.0},
		"body": {"model": "aurelion", "L": 1.0, "W": 1.1, "H": 0.931, "ws": 1.029, "cab": 0.0, "cab_h": 0.931, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.0, "doors": 2, "head": 1, "rear": 0, "grille": 2, "rim": 3, "ex": 1, "fins": 5, "splitter": 0.35, "fin": true, "eng": {"cyl": 16, "pitch": 0.9, "growl": 0.75}}, "poster": 1},
	{"id": "velocity", "paint": 4, "name": "HALDEN 7S", "class": "X", "price": 0, "desc": "Hafif karbon gövdeli süper otomobil. Göz çukuru farlar, V8 biturbo.",
		"stats": {"kw": 998, "top": 116.6667, "power": 13000.0, "grip": 1.3, "steer": 1.025, "nitro": 1.4, "mass": 1380, "aero": 0.65, "tank": 1.4},
		"body": {"model": "velocity", "L": 0.985, "W": 1.07, "H": 0.923, "ws": 1.0, "cab": 0.0, "cab_h": 0.923, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.0, "doors": 2, "head": 0, "rear": 4, "grille": 0, "rim": 4, "ex": 0, "fins": 5, "splitter": 0.55, "eng": {"cyl": 8, "pitch": 1.55, "growl": 0.4}}, "poster": 2},
	{"id": "venom", "paint": 3, "name": "TORREZZA VENTO V12", "class": "X", "price": 0, "desc": "Kama burunlu V12 süper otomobil. Makas kapılar, Y stoplar, çığlık atan motor.",
		"stats": {"kw": 746, "top": 98.3333, "power": 11000.0, "grip": 1.295, "steer": 1.025, "nitro": 1.2, "mass": 1650},
		"body": {"model": "venom", "L": 0.996, "W": 1.09, "H": 0.877, "ws": 1.029, "cab": 0.0, "cab_h": 0.877, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.0, "doors": 2, "head": 2, "rear": 2, "grille": 0, "rim": 2, "ex": 2, "fins": 6, "splitter": 0.45, "vents": true, "eng": {"cyl": 12, "pitch": 1.3, "growl": 0.55}}, "poster": 3},
	{"id": "rossa", "paint": 0, "name": "VELARDI ROSSA 8", "class": "X", "price": 0, "desc": "İtalyan orta motorlu V8. Yuvarlak çift stoplar, kıvrak ve çok hızlı.",
		"stats": {"kw": 735, "top": 95.8333, "power": 10400.0, "grip": 1.29, "steer": 1.025, "nitro": 1.15, "mass": 1580},
		"body": {"model": "rossa", "L": 0.978, "W": 1.03, "H": 0.931, "ws": 1.0, "cab": 0.0, "cab_h": 0.931, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.0, "doors": 2, "head": 0, "rear": 3, "grille": 0, "rim": 2, "ex": 0, "fins": 5, "splitter": 0.4, "eng": {"cyl": 8, "pitch": 1.4, "growl": 0.5}}, "poster": 4},
	{"id": "ardent", "paint": 1, "name": "ARDENT V12", "class": "S", "price": 0, "desc": "Geniş izli, orta motorlu V12 pist otomobili. Keskin aerodinamik ve yüksek viraj tutuşu.",
		"stats": {"kw": 552, "top": 92.5, "power": 11200.0, "grip": 1.285, "steer": 1.025, "nitro": 1.18, "mass": 1420},
		"body": {"model": "ardent", "L": 1.02, "W": 1.08, "H": 0.88, "ws": 1.029, "cab": 0.0, "cab_h": 0.88, "nose": 0.05, "tail": 0.0, "wing": 2, "box": 0.0, "doors": 2, "head": 5, "rear": 2, "grille": 0, "rim": 4, "ex": 4, "fins": 7, "splitter": 0.5, "vents": true, "eng": {"cyl": 8, "pitch": 1.42, "growl": 0.62}}, "poster": 5},
	{"id": "falcon", "paint": 12, "name": "VANDORF 9R", "class": "S", "price": 0, "desc": "Arkadan motorlu efsane coupe. Yuvarlak farlar, geniş arka çamurluklar, keskin direksiyon.",
		"stats": {"kw": 478, "top": 91.6667, "power": 7900.0, "grip": 1.28, "steer": 1.025, "nitro": 1.0, "mass": 1640},
		"body": {"model": "falcon", "L": 0.904, "W": 1.0, "H": 1.0, "ws": 0.986, "cab": 0.0, "cab_h": 1.0, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.0, "doors": 2, "head": 3, "rear": 0, "grille": 0, "rim": 0, "ex": 0, "fins": 4, "splitter": 0.3, "eng": {"cyl": 6, "pitch": 1.1, "growl": 0.5}}, "poster": 6},
	{"id": "imperial", "paint": 1, "name": "ASHCROFT V12 GT", "class": "S", "price": 0, "desc": "Uzun kaputlu İngiliz grand tourer. Asil V12, rahat ve çok hızlı.",
		"stats": {"kw": 462, "top": 84.7222, "power": 8800.0, "grip": 1.275, "steer": 1.025, "nitro": 1.05, "mass": 1820},
		"body": {"model": "imperial", "L": 1.037, "W": 1.03, "H": 0.985, "ws": 1.014, "cab": 0.0, "cab_h": 0.985, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.0, "doors": 2, "head": 4, "rear": 2, "grille": 2, "rim": 3, "ex": 0, "fins": 3, "splitter": 0.25, "eng": {"cyl": 8, "pitch": 0.95, "growl": 0.45}}, "poster": 7},
	{"id": "noctis", "paint": 2, "name": "STERNWALD GT R", "class": "S", "price": 0, "desc": "Uzun burunlu Alman spor coupe'si. Dikey çubuklu ızgara, V8 biturbo.",
		"stats": {"kw": 438, "top": 88.3333, "power": 8800.0, "grip": 1.27, "steer": 1.025, "nitro": 1.1, "mass": 1650},
		"body": {"model": "noctis", "L": 0.97, "W": 1.02, "H": 0.992, "ws": 1.029, "cab": 0.0, "cab_h": 0.992, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.0, "doors": 2, "head": 0, "rear": 4, "grille": 1, "rim": 1, "ex": 0, "fins": 3, "splitter": 0.2, "vents": true, "eng": {"cyl": 8, "pitch": 0.85, "growl": 0.85}}, "poster": 8},
	{"id": "tourer", "paint": 7, "name": "AUREN TOURER 600", "class": "S", "price": 0, "desc": "Süper station wagon. Tavan rayları, geniş gövde, V8 ile aile taşırken bile hızlı.",
		"stats": {"kw": 463, "top": 86.6667, "power": 9000.0, "grip": 1.265, "steer": 0.94, "nitro": 1.05, "mass": 2070},
		"body": {"model": "tourer", "L": 1.081, "W": 0.98, "H": 1.123, "ws": 1.029, "cab": 0.0, "cab_h": 1.123, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.45, "doors": 4, "head": 4, "rear": 0, "grille": 1, "rim": 3, "ex": 0, "fins": 4, "splitter": 0.2, "eng": {"cyl": 8, "pitch": 0.95, "growl": 0.7}}, "poster": 9},
	{"id": "gtx", "paint": 4, "name": "HAYASE GT-X", "class": "S", "price": 0, "desc": "Japon süper coupe'si. Dört çeker, çift turbo V6, dörtlü yuvarlak stop.",
		"stats": {"kw": 446, "top": 88.8889, "power": 8900.0, "grip": 1.26, "steer": 1.025, "nitro": 1.1, "mass": 1740},
		"body": {"model": "gtx", "L": 1.026, "W": 0.99, "H": 1.054, "ws": 1.0, "cab": 0.0, "cab_h": 1.054, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.0, "doors": 2, "head": 0, "rear": 3, "grille": 0, "rim": 4, "ex": 0, "fins": 4, "splitter": 0.3, "vents": true, "eng": {"cyl": 6, "pitch": 1.2, "growl": 0.6}}, "poster": 10},
	{"id": "zr8", "paint": 14, "name": "HARGROVE ZR8", "class": "S", "price": 0, "desc": "Orta motorlu Amerikan süper otomobili. Dörtlü orta egzoz, düz krank V8.",
		"stats": {"kw": 492, "top": 87.2222, "power": 9800.0, "grip": 1.255, "steer": 1.025, "nitro": 1.1, "mass": 1585},
		"body": {"model": "zr8", "L": 1.004, "W": 1.02, "H": 0.946, "ws": 1.0, "cab": 0.0, "cab_h": 0.946, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.0, "doors": 2, "head": 0, "rear": 4, "grille": 0, "rim": 4, "ex": 1, "fins": 4, "splitter": 0.4, "eng": {"cyl": 8, "pitch": 1.25, "growl": 0.75}}, "poster": 11},
	{"id": "raven", "paint": 1, "name": "HARGROVE RAVEN", "class": "A", "price": 0, "desc": "Amerikan kas coupe'si. Dar camlar, geniş gövde, gürleyen V8.",
		"stats": {"kw": 567, "top": 82.2222, "power": 7900.0, "grip": 1.25, "steer": 1.025, "nitro": 1.05, "mass": 1800},
		"body": {"model": "raven", "L": 1.037, "W": 0.99, "H": 1.038, "ws": 1.0, "cab": 0.0, "cab_h": 1.038, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.0, "doors": 2, "head": 4, "rear": 4, "grille": 0, "rim": 3, "ex": 0, "fins": 2, "splitter": 0.2, "vents": true, "eng": {"cyl": 8, "pitch": 0.85, "growl": 0.9}}, "poster": 12},
	{"id": "outlaw", "paint": 6, "name": "HARGROVE OUTLAW", "class": "S", "price": 0, "desc": "Dev kas otomobili. Kompresörlü V8, dörtlü farlar, düz yolda canavar.",
		"stats": {"kw": 595, "top": 84.4444, "power": 9200.0, "grip": 1.245, "steer": 1.025, "nitro": 1.1, "mass": 1996},
		"body": {"model": "outlaw", "L": 1.089, "W": 0.99, "H": 1.115, "ws": 1.0, "cab": 0.0, "cab_h": 1.115, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.45, "doors": 2, "head": 1, "rear": 0, "grille": 1, "rim": 1, "ex": 0, "fins": 2, "splitter": 0.15, "scoop": true, "eng": {"cyl": 8, "pitch": 0.8, "growl": 1.0}}, "poster": 13},
	{"id": "eclipse", "paint": 10, "name": "CALDER FASTBACK", "class": "A", "price": 0, "desc": "Efsanevi fastback kas otomobili. Üçlü dikey stoplar, V8 sesi. Polis aracı da bu.",
		"stats": {"kw": 373, "top": 82.7778, "power": 8000.0, "grip": 1.24, "steer": 1.025, "nitro": 1.05, "mass": 1735},
		"body": {"model": "eclipse", "L": 1.004, "W": 0.99, "H": 1.077, "ws": 1.0, "cab": 0.0, "cab_h": 1.077, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.0, "doors": 2, "head": 0, "rear": 2, "grille": 0, "rim": 2, "ex": 0, "fins": 2, "splitter": 0.2, "vents": true, "eng": {"cyl": 8, "pitch": 0.9, "growl": 0.85}}, "poster": 14},
	{"id": "sovereign", "paint": 5, "name": "KESSLER K3 CS", "class": "S", "price": 0, "desc": "Alman performans sedanı. Çift böbrek ızgara, dört kapı, sıralı altı silindir.",
		"stats": {"kw": 411, "top": 83.8889, "power": 8300.0, "grip": 1.235, "steer": 1.025, "nitro": 1.05, "mass": 1900},
		"body": {"model": "sovereign", "L": 1.055, "W": 0.98, "H": 1.1, "ws": 1.0, "cab": 0.0, "cab_h": 1.1, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.45, "doors": 4, "head": 4, "rear": 4, "grille": 1, "rim": 3, "ex": 0, "fins": 3, "splitter": 0.2, "eng": {"cyl": 8, "pitch": 1.05, "growl": 0.6}}, "poster": 15},
	{"id": "atlas", "paint": 5, "name": "ATLAS R", "class": "B", "price": 0, "desc": "Geniş gövdeli performans SUV. Yüksek sürüş pozisyonu, dört çeker ve güçlü çekiş.",
		"stats": {"kw": 340, "top": 68.3333, "power": 9000.0, "grip": 1.23, "steer": 0.94, "nitro": 1.08, "mass": 2710},
		"body": {"model": "atlas", "L": 1.14, "W": 1.1, "H": 1.65, "ws": 1.2, "cab": 0.0, "cab_h": 1.65, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 0.7, "doors": 4, "head": 3, "rear": 2, "grille": 1, "rim": 2, "ex": 1, "fins": 0, "splitter": 0.05, "eng": {"cyl": 6, "pitch": 0.95, "growl": 0.65}}, "poster": 16},
	{"id": "summit", "paint": 12, "name": "BRAMLEY SUMMIT", "class": "A", "price": 0, "desc": "Lüks performans SUV'si. Yüzen tavan, ince stoplar, V8 ile şaşırtıcı hızlı.",
		"stats": {"kw": 463, "top": 76.1111, "power": 9400.0, "grip": 1.225, "steer": 0.94, "nitro": 1.1, "mass": 2475},
		"body": {"model": "summit", "L": 1.107, "W": 1.04, "H": 1.2, "ws": 1.143, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 0.8, "doors": 4, "head": 5, "rear": 4, "grille": 1, "rim": 1, "ex": 0, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 0.8, "growl": 0.6}}, "poster": 17},
	{"id": "patron", "paint": 5, "name": "PATRON V", "class": "A", "price": 0, "desc": "Uzun gövde, güçlü kompresörlü V8 ve geniş iz açıklığı.",
		"stats": {"kw": 508, "top": 71.1111, "power": 9000.0, "grip": 1.22, "steer": 0.94, "nitro": 1.08, "mass": 2830},
		"body": {"model": "patron", "L": 1.19, "W": 1.08, "H": 1.65, "ws": 1.2, "cab": 0.0, "cab_h": 1.65, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 0.7, "doors": 4, "head": 3, "rear": 2, "grille": 1, "rim": 2, "ex": 1, "fins": 0, "splitter": 0.05, "eng": {"cyl": 8, "pitch": 0.95, "growl": 0.65}}, "poster": 18},
	{"id": "toro", "paint": 5, "name": "TORREZZA TORO", "class": "A", "price": 0, "desc": "Süper SUV. Keskin çizgiler, V8 biturbo, süper otomobil gibi hızlanır.",
		"stats": {"kw": 526, "top": 80.0, "power": 9600.0, "grip": 1.215, "steer": 0.94, "nitro": 1.1, "mass": 2220},
		"body": {"model": "toro", "L": 1.107, "W": 1.04, "H": 1.2, "ws": 1.143, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 1, "box": 0.8, "doors": 4, "head": 0, "rear": 2, "grille": 0, "rim": 2, "ex": 0, "fins": 4, "splitter": 0.2, "eng": {"cyl": 8, "pitch": 1.0, "growl": 0.8}}, "poster": 19},
	{"id": "desert", "paint": 4, "name": "CALDER DESERT RX", "class": "B", "price": 0, "desc": "Beyaz elektrikli arazi aracı. Sessiz motorlar ve yüksek kalkış torku.",
		"stats": {"kw": 735, "top": 59.7222, "power": 9400.0, "grip": 1.21, "steer": 0.94, "nitro": 1.1, "mass": 3770},
		"body": {"model": "desert", "L": 1.362, "W": 1.08, "H": 1.2, "ws": 1.257, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 0.8, "doors": 4, "head": 1, "rear": 1, "grille": 1, "rim": 1, "ex": 0, "fins": 0, "splitter": 0.0, "eng": {"cyl": 0, "pitch": 0.75, "growl": 0.9}}, "poster": 20},
	{"id": "fort", "paint": 5, "name": "STERNWALD FORT 6.3", "class": "B", "price": 0, "desc": "Kutu gibi efsane arazi aracı. Yuvarlak farlar, yedek lastik, yan egzozlar.",
		"stats": {"kw": 430, "top": 67.5, "power": 9000.0, "grip": 1.205, "steer": 0.94, "nitro": 1.05, "mass": 2530},
		"body": {"model": "fort", "L": 1.066, "W": 1.0, "H": 1.2, "ws": 1.114, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 1.0, "doors": 4, "head": 3, "rear": 1, "grille": 1, "rim": 1, "ex": 0, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 0.8, "growl": 0.85}}, "poster": 21},
	{"id": "bosphor", "paint": 10, "name": "BOSPHOR M60", "class": "A", "price": 0, "desc": "Koyu mavi performans SUV’si. Serinkanlı, yüksek torklu V8.",
		"stats": {"kw": 390, "top": 70.5556, "power": 9000.0, "grip": 1.2, "steer": 0.94, "nitro": 1.08, "mass": 2520},
		"body": {"model": "bosphor", "L": 1.11, "W": 1.06, "H": 1.65, "ws": 1.143, "cab": 0.0, "cab_h": 1.65, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 0.7, "doors": 4, "head": 3, "rear": 2, "grille": 1, "rim": 2, "ex": 1, "fins": 0, "splitter": 0.05, "eng": {"cyl": 8, "pitch": 0.95, "growl": 0.65}}, "poster": 22},
	{"id": "aurora", "paint": 4, "name": "AURORA V6", "class": "B", "price": 0, "desc": "Beyaz sportif SUV. Kompakt kabin ve çift turbo V6.",
		"stats": {"kw": 304, "top": 68.0556, "power": 9000.0, "grip": 1.195, "steer": 0.94, "nitro": 1.08, "mass": 2225},
		"body": {"model": "aurora", "L": 1.13, "W": 1.035, "H": 1.65, "ws": 1.143, "cab": 0.0, "cab_h": 1.65, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 0.7, "doors": 4, "head": 3, "rear": 2, "grille": 1, "rim": 2, "ex": 1, "fins": 0, "splitter": 0.05, "eng": {"cyl": 6, "pitch": 0.95, "growl": 0.65}}, "poster": 23},
	{"id": "aspen", "paint": 4, "name": "ASPEN XL", "class": "B", "price": 0, "desc": "Geniş ve uzun dingil aralığıyla yüksek hızda kararlı büyük SUV.",
		"stats": {"kw": 317, "top": 64.4444, "power": 9000.0, "grip": 1.19, "steer": 0.94, "nitro": 1.08, "mass": 2890},
		"body": {"model": "aspen", "L": 1.225, "W": 1.075, "H": 1.65, "ws": 1.2, "cab": 0.0, "cab_h": 1.65, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 0.7, "doors": 4, "head": 3, "rear": 2, "grille": 1, "rim": 2, "ex": 1, "fins": 0, "splitter": 0.05, "eng": {"cyl": 8, "pitch": 0.95, "growl": 0.65}}, "poster": 24},
	{"id": "celeste", "paint": 0, "name": "CELESTE GT", "class": "A", "price": 0, "desc": "Uzun kaputlu grand tourer. Yüksek hız dengesi ve konforlu uzun yol karakteri.",
		"stats": {"kw": 351, "top": 78.3333, "power": 7900.0, "grip": 1.185, "steer": 1.025, "nitro": 1.0, "mass": 1890},
		"body": {"model": "celeste", "L": 1.08, "W": 0.99, "H": 1.02, "ws": 1.0, "cab": 0.0, "cab_h": 1.02, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 4, "rear": 0, "grille": 2, "rim": 1, "ex": 1, "fins": 2, "splitter": 0.15, "eng": {"cyl": 8, "pitch": 1.05, "growl": 0.6}}, "poster": 25},
	{"id": "vanta", "paint": 15, "name": "VANTA RS", "class": "X", "price": 0, "desc": "Alçak burunlu, arkadan itişli V8 spor coupe. Dengeli şasi ve güçlü ara hızlanma.",
		"stats": {"kw": 570, "top": 93.8889, "power": 8200.0, "grip": 1.18, "steer": 1.025, "nitro": 1.05, "mass": 1720},
		"body": {"model": "vanta", "L": 0.96, "W": 1.01, "H": 0.91, "ws": 0.986, "cab": 0.0, "cab_h": 0.91, "nose": 0.02, "tail": 0.0, "wing": 1, "box": 0.0, "doors": 2, "head": 2, "rear": 3, "grille": 1, "rim": 3, "ex": 0, "fins": 4, "splitter": 0.3, "eng": {"cyl": 12, "pitch": 1.25, "growl": 0.7}}, "poster": 26},
	{"id": "meridian", "paint": 0, "name": "MERIDIAN VX8", "class": "S", "price": 0, "desc": "Gerçekçi orta motorlu süper otomobil. Karbon aero paketi, dev arka kanat, yükseğe dönen V8.",
		"stats": {"kw": 500.0, "top": 92.0, "power": 10600.0, "grip": 1.24, "steer": 1.08, "nitro": 1.2, "mass": 1560.0},
		"body": {"model": "meridian", "L": 0.9686, "W": 0.87, "H": 0.9, "ws": 0.914, "cab": 0.0, "cab_h": 0.9, "nose": 0.05, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 4, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 1.25, "growl": 0.8}}},
	{"id": "vanguard", "paint": 10, "name": "VANGUARD Z6", "class": "A", "price": 168000, "desc": "Gerçekçi ön motorlu klasik spor otomobil. Uzun kaput, yuvarlak çift stop, dört egzoz ve 7 litrelik V8.",
		"stats": {"kw": 375.0, "top": 88.0, "power": 9400.0, "grip": 1.14, "steer": 1.02, "nitro": 1.15, "mass": 1420.0},
		"body": {"model": "vanguard", "L": 0.9954, "W": 0.871, "H": 0.95, "ws": 0.959, "cab": 0.0, "cab_h": 0.95, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 0.95, "growl": 0.9}}},
	{"id": "stormline", "paint": 12, "name": "STORMLINE GT3", "class": "X", "price": 388000, "desc": "Gerçekçi pist yarışı süper otomobili. Geniş çamurluklar, karbon difüzör, dev arka kanat ve çift turbo V8.",
		"stats": {"kw": 660.0, "top": 100.0, "power": 13200.0, "grip": 1.34, "steer": 1.1, "nitro": 1.4, "mass": 1300.0, "aero": 0.4},
		"body": {"model": "stormline", "L": 0.9926, "W": 0.935, "H": 0.9, "ws": 1.0, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 1.4, "growl": 0.75}}},
	{"id": "aerion", "paint": 0, "name": "AERION NX", "class": "S", "price": 242000, "desc": "Gerçekçi hibrit orta motorlu spor otomobil. Alçak burun, keskin LED farlar, dört çeker ve sessiz elektrik itişi.",
		"stats": {"kw": 427.0, "top": 85.0, "power": 10200.0, "grip": 1.26, "steer": 1.06, "nitro": 1.25, "mass": 1725.0},
		"body": {"model": "aerion", "L": 0.9742, "W": 0.86, "H": 0.9, "ws": 0.943, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 6, "pitch": 1.2, "growl": 0.6}}},
	{"id": "zevran", "paint": 12, "name": "ZEVRAN SPORTCLASSIC", "class": "A", "price": 248000, "desc": "Gümüş renkli orta motorlu süper otomobil. Kocaman arka kanat, kırmızı çizgiler, bağıran V10.",
		"stats": {"kw": 387.8, "top": 81.944, "power": 12500, "grip": 1.16, "steer": 1.08, "nitro": 1.45, "mass": 1490},
		"body": {"model": "zevran", "L": 1.0, "W": 1.07, "H": 0.9, "ws": 1.029, "cab": 0.0, "cab_h": 0.9, "nose": 0.05, "tail": 0.0, "wing": 2, "box": 0.0, "doors": 2, "head": 2, "rear": 2, "grille": 0, "rim": 4, "ex": 4, "fins": 6, "splitter": 0.5, "vents": true, "eng": {"cyl": 10, "pitch": 1.45, "growl": 0.6}}},
	{"id": "fr1", "paint": 0, "name": "F-SPEED FR-1", "class": "X", "price": 460000, "desc": "F-SPEED'in kendi hiper otomobili. Burnunda F rozeti, LED bant farlar, köpek balığı yüzgeci, nitroyla 500 km/s.",
		"stats": {"kw": 1280.0, "top": 123.0, "power": 23500.0, "grip": 1.3, "steer": 1.04, "nitro": 2.6, "mass": 1400.0, "aero": 0.4, "tank": 2.2},
		"body": {"model": "fr1", "L": 1.0, "W": 1.09, "H": 0.9, "ws": 1.029, "cab": 0.0, "cab_h": 0.9, "nose": 0.06, "tail": 0.0, "wing": 2, "box": 0.0, "doors": 2, "head": 5, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 7, "splitter": 0.5, "vents": true, "fin": true, "eng": {"cyl": 12, "pitch": 1.4, "growl": 0.7}}},
	{"id": "trailforge", "paint": 11, "name": "VEXARA TRAILFORGE 4X4", "class": "A", "price": 122000, "desc": "Zeytin yeşili arazi SUV'si. Tavan ışık barı, kalın arazi lastikleri, dört çeker V8.",
		"stats": {"kw": 279.6, "top": 61.111, "power": 9800, "grip": 1.08, "steer": 0.9, "nitro": 1.2, "mass": 2380},
		"body": {"model": "trailforge", "L": 1.1, "W": 1.06, "H": 1.2, "ws": 1.2, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 1.0, "doors": 4, "head": 5, "rear": 0, "grille": 1, "rim": 2, "ex": 1, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 0.8, "growl": 0.85}}},
	{"id": "ironclad", "paint": 5, "name": "DRAKON IRONCLAD 6X6", "class": "S", "price": 176000, "desc": "Kum rengi altı tekerli çöl canavarı. Üç aks, dev lastikler, ön koruma demiri ve tavan ışıkları.",
		"stats": {"kw": 462.3, "top": 88.889, "power": 14500, "grip": 1.05, "steer": 0.82, "nitro": 1.35, "mass": 3400},
		"body": {"model": "ironclad", "L": 1.42, "W": 1.1, "H": 1.2, "ws": 1.257, "cab": 0.0, "cab_h": 1.2, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 1.0, "doors": 4, "head": 2, "rear": 1, "grille": 1, "rim": 1, "ex": 1, "fins": 0, "splitter": 0.0, "six": true, "eng": {"cyl": 8, "pitch": 0.7, "growl": 0.95}}},
	{"id": "norvex", "paint": 1, "name": "NORVEX MONTERO GT", "class": "S", "price": 372000, "desc": "Elektrik mavisi geniş gövdeli GT hiper otomobil. Beyaz LED imzalı farlar, karbon aero paket ve büyük arka kanat.",
		"stats": {"kw": 380.3, "top": 86.667, "power": 11800, "grip": 1.24, "steer": 1.07, "nitro": 1.7, "mass": 1510, "aero": 0.45, "tank": 1.8},
		"body": {"model": "norvex", "L": 1.0, "W": 1.08, "H": 0.9, "ws": 1.029, "cab": 0.0, "cab_h": 0.9, "nose": 0.06, "tail": 0.0, "wing": 2, "box": 0.0, "doors": 2, "head": 2, "rear": 2, "grille": 0, "rim": 4, "ex": 2, "fins": 6, "splitter": 0.5, "vents": true, "eng": {"cyl": 8, "pitch": 1.3, "growl": 0.75}}},
	{"id": "riva58", "paint": 13, "name": "RIVA OLDTIMER 58", "class": "B", "price": 74000, "desc": "Turkuaz-krem 1958 klasiği. Yuvarlak farlar, kromlu ızgara, beyaz yanaklı lastikler ve sakin dört silindir.",
		"stats": {"kw": 208.8, "top": 58.333, "power": 7600, "grip": 0.98, "steer": 0.94, "nitro": 1, "mass": 1280},
		"body": {"model": "riva58", "L": 1.0, "W": 0.97, "H": 1.0, "ws": 0.957, "cab": 0.0, "cab_h": 1.0, "nose": -0.04, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 3, "rear": 3, "grille": 1, "rim": 1, "ex": 0, "fins": 0, "splitter": 0.0, "eng": {"cyl": 4, "pitch": 0.95, "growl": 0.5}}},
	{"id": "grandtour", "paint": 5, "name": "KALDOR GRAND TOUR", "class": "A", "price": 214000, "desc": "Siyah uzun lüks sedan. Dik krom ızgara, ince LED farlar, sessiz ve güçlü V12.",
		"stats": {"kw": 470.0, "top": 82.0, "power": 9400.0, "grip": 1.06, "steer": 0.94, "nitro": 1.1, "mass": 2450.0},
		"body": {"model": "grandtour", "L": 1.12, "W": 1.02, "H": 1.18, "ws": 1.0, "cab": 0.0, "cab_h": 1.18, "nose": 0.0, "tail": 0.0, "wing": 0, "box": 0.3, "doors": 4, "head": 0, "rear": 0, "grille": 1, "rim": 4, "ex": 4, "fins": 0, "splitter": 0.0, "eng": {"cyl": 12, "pitch": 0.85, "growl": 0.4}}}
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

## 4.4 / 8.4: eski kayıtlardaki ve 8.4'te çıkarılan araç kimlikleri → kalan filo (sahiplik ve parça seviyeleri taşınır)
const LEGACY := {"kivilcim": "meridian", "ruzgar": "vanguard", "toz": "stormline", "boga": "vanguard", "golge": "stormline", "yildirim": "vanguard", "sahin": "stormline", "akinci": "vanguard", "kasirga": "stormline", "titan": "grandtour", "efsane": "stormline", "mermi": "stormline", "simsek": "stormline", "auren": "grandtour", "piccolo": "grandtour", "roadster": "vanguard", "hxr": "meridian", "terra": "trailforge", "rally": "trailforge", "zeta": "vanguard", "sora": "vanguard", "quadra": "grandtour", "aero": "meridian", "phantom": "grandtour", "r10": "meridian", "vortex": "stormline", "titanium": "stormline", "kestrel": "vanguard", "monarch": "vanguard", "solstice": "stormline", "tempest": "trailforge"}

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
const _CATEGORY := {"meridian": "SUPER", "vanguard": "GT", "stormline": "HYPER", "aerion": "SUPER", "heritage72": "GT", "regents": "SUPER", "zevran": "SUPER", "asteron9r": "HYPER", "fr1": "HYPER", "trailforge": "SUV", "ironclad": "OFF-ROAD", "goliath": "OFF-ROAD", "norvex": "HYPER", "riva58": "GT", "grandtour": "LÜKS", "aurelion": "HYPER", "velocity": "HYPER", "venom": "HYPER", "rossa": "HYPER", "ardent": "SUPER", "falcon": "SUPER", "imperial": "SUPER", "noctis": "SUPER", "tourer": "SUPER", "gtx": "SUPER", "zr8": "SUPER", "raven": "GT", "outlaw": "GT", "eclipse": "GT", "sovereign": "LÜKS", "atlas": "LÜKS", "summit": "LÜKS", "patron": "LÜKS", "toro": "SUV", "desert": "OFF-ROAD", "fort": "SUV", "bosphor": "SUV", "aurora": "SUV", "aspen": "SUV", "celeste": "GT", "vanta": "HYPER"}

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
