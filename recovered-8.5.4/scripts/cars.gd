class_name CarCatalog
extends RefCounted














const CARS: = [
	{"id": "meridian", "paint": 0, "name": "MERIDIAN VX8", "class": "S", "price": 0, 
		"desc": "Gerçekçi orta motorlu süper otomobil. Karbon aero paketi, dev arka kanat, yükseğe dönen V8.", 
		"stats": {"kw": 500.0, "top": 92.0, "power": 10600.0, "grip": 1.24, "steer": 1.08, "nitro": 1.2, "mass": 1560.0}, 
		"body": {"model": "meridian", "L": 0.9686, "W": 0.87, "H": 0.9, "ws": 0.914, "cab": 0.0, "cab_h": 0.9, "nose": 0.05, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 4, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 1.25, "growl": 0.8}}}, 
	{"id": "vanguard", "paint": 10, "name": "VANGUARD Z6", "class": "A", "price": 168000, 
		"desc": "Gerçekçi ön motorlu klasik spor otomobil. Uzun kaput, yuvarlak çift stop, dört egzoz ve 7 litrelik V8.", 
		"stats": {"kw": 375.0, "top": 88.0, "power": 9400.0, "grip": 1.14, "steer": 1.02, "nitro": 1.15, "mass": 1420.0}, 
		"body": {"model": "vanguard", "mesh_offset": Vector3(0, -0.022, 0), "L": 0.9954, "W": 0.871, "H": 0.95, "ws": 0.959, "cab": 0.0, "cab_h": 0.95, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 0.95, "growl": 0.9}}}, 
	{"id": "stormline", "paint": 12, "name": "STORMLINE GT3", "class": "X", "price": 388000, 
		"desc": "Gerçekçi pist yarışı süper otomobili. Geniş çamurluklar, karbon difüzör, dev arka kanat ve çift turbo V8.", 
		"stats": {"kw": 660.0, "top": 100.0, "power": 13200.0, "grip": 1.34, "steer": 1.1, "nitro": 1.4, "mass": 1300.0, "aero": 0.4}, 
		"body": {"model": "stormline", "L": 0.9926, "W": 0.935, "H": 0.9, "ws": 1.0, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 1.4, "growl": 0.75}}}, 
	{"id": "aerion", "paint": 0, "name": "AERION NX", "class": "S", "price": 242000, 
		"desc": "Gerçekçi hibrit orta motorlu spor otomobil. Alçak burun, keskin LED farlar, dört çeker ve sessiz elektrik itişi.", 
		"stats": {"kw": 427.0, "top": 85.0, "power": 10200.0, "grip": 1.26, "steer": 1.06, "nitro": 1.25, "mass": 1725.0}, 
		"body": {"model": "aerion", "mesh_offset": Vector3(0, -0.025, 0.26), "L": 0.9742, "W": 0.86, "H": 0.9, "ws": 0.943, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 4, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 6, "pitch": 1.2, "growl": 0.6}}}, 
	{"id": "heritage72", "paint": 8, "name": "TERVAN HERITAGE 72", "class": "A", "price": 98000, 
		"desc": "Geniş omuzlu uzun kaputlu spor otomobil. 305 kW güç, 1780 kg.", 
		"stats": {"kw": 305.7, "top": 69.444, "power": 10200, "grip": 1.02, "steer": 0.96, "nitro": 1.25, "mass": 1780}, 
		"body": {"model": "heritage72", "mesh_offset": Vector3(0, -0.022, 0), "L": 0.9954, "W": 0.91019, "H": 0.95, "ws": 0.959, "cab": 0.0, "cab_h": 0.95, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 1, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 0.95, "growl": 0.9}, "decal": 1, "accent": 0}}, 
	{"id": "regents", "paint": 5, "name": "ASTERON REGENT S", "class": "S", "price": 136000, 
		"desc": "Geniş omuzlu orta motorlu spor otomobil. 324 kW güç, 1680 kg.", 
		"stats": {"kw": 324.4, "top": 77.222, "power": 10500, "grip": 1.14, "steer": 1.04, "nitro": 1.35, "mass": 1680}, 
		"body": {"model": "regents", "mesh_offset": Vector3(0, -0.025, 0.26), "L": 0.9742, "W": 0.8987, "H": 0.9, "ws": 0.943, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 3, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 6, "pitch": 1.2, "growl": 0.6}, "decal": 2, "accent": 2}}, 
	{"id": "zevran", "paint": 9, "name": "ZEVRAN SPORTCLASSIC", "class": "A", "price": 248000, 
		"desc": "Geniş omuzlu yarış otomobili. 387 kW güç, 1490 kg.", 
		"stats": {"kw": 387.8, "top": 81.944, "power": 12500, "grip": 1.16, "steer": 1.08, "nitro": 1.45, "mass": 1490}, 
		"body": {"model": "zevran", "L": 0.9686, "W": 0.90915, "H": 0.9, "ws": 0.914, "cab": 0.0, "cab_h": 0.9, "nose": 0.05, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 0, "ex": 4, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 1.25, "growl": 0.8}, "decal": 5, "accent": 1}}, 
	{"id": "asteron9r", "paint": 3, "name": "ASTERON 9R", "class": "S", "price": 395000, 
		"desc": "Geniş omuzlu pist otomobili. 360 kW güç, 1520 kg.", 
		"stats": {"kw": 360.2, "top": 85.0, "power": 11200, "grip": 1.22, "steer": 1.06, "nitro": 1.65, "mass": 1520, "aero": 0.45, "tank": 1.9}, 
		"body": {"model": "asteron9r", "L": 0.9926, "W": 0.97708, "H": 0.9, "ws": 1.0, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 2, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 1.4, "growl": 0.75}, "decal": 3, "accent": 1}}, 
	{"id": "fr1", "paint": 4, "name": "F-SPEED FR-1", "class": "X", "price": 460000, 
		"desc": "Yüksek tavanlı orta motorlu spor otomobil. 1280 kW güç, 1400 kg.", 
		"stats": {"kw": 1280.0, "top": 123.0, "power": 23500.0, "grip": 1.3, "steer": 1.04, "nitro": 2.6, "mass": 1400.0, "aero": 0.4, "tank": 2.2}, 
		"body": {"model": "fr1", "mesh_offset": Vector3(0, -0.025, 0.26), "L": 0.9742, "W": 0.84108, "H": 0.9, "ws": 0.943, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 5, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 6, "pitch": 1.2, "growl": 0.6}, "decal": 1, "accent": 1}}, 
	{"id": "trailforge", "paint": 11, "name": "VEXARA GT", "class": "A", "price": 122000, 
		"desc": "Yüksek tavanlı uzun kaputlu spor otomobil. 279 kW güç, 2380 kg.", 
		"stats": {"kw": 279.6, "top": 61.111, "power": 9800, "grip": 1.08, "steer": 0.9, "nitro": 1.2, "mass": 2380}, 
		"body": {"model": "trailforge", "mesh_offset": Vector3(0, -0.022, 0), "L": 0.9954, "W": 0.85184, "H": 0.95, "ws": 0.959, "cab": 0.0, "cab_h": 0.95, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 0, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 0.95, "growl": 0.9}, "decal": 5, "accent": 1}}, 
	{"id": "ironclad", "paint": 6, "name": "DRAKON RS", "class": "S", "price": 176000, 
		"desc": "Yüksek tavanlı pist otomobili. 462 kW güç, 3400 kg.", 
		"stats": {"kw": 462.3, "top": 88.889, "power": 14500, "grip": 1.05, "steer": 0.82, "nitro": 1.35, "mass": 3400}, 
		"body": {"model": "ironclad", "L": 0.9926, "W": 0.91443, "H": 0.9, "ws": 1.0, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 3, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 1.4, "growl": 0.75}, "decal": 2, "accent": 0}}, 
	{"id": "goliath", "paint": 7, "name": "GOLIATH R", "class": "A", "price": 198000, 
		"desc": "Yüksek tavanlı yarış otomobili. 620 kW güç, 3500 kg.", 
		"stats": {"kw": 620.0, "top": 65.0, "power": 10800.0, "grip": 1.02, "steer": 0.8, "nitro": 1.15, "mass": 3500.0}, 
		"body": {"model": "goliath", "L": 0.9686, "W": 0.85086, "H": 0.9, "ws": 0.914, "cab": 0.0, "cab_h": 0.9, "nose": 0.05, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 2, "ex": 4, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 1.25, "growl": 0.8}, "decal": 1, "accent": 1}}, 
	{"id": "norvex", "paint": 1, "name": "NORVEX MONTERO GT", "class": "S", "price": 372000, 
		"desc": "Alçak ve geniş orta motorlu spor otomobil. 380 kW güç, 1510 kg.", 
		"stats": {"kw": 380.3, "top": 86.667, "power": 11800, "grip": 1.24, "steer": 1.07, "nitro": 1.7, "mass": 1510, "aero": 0.45, "tank": 1.8}, 
		"body": {"model": "norvex", "mesh_offset": Vector3(0, -0.025, 0.26), "L": 0.9742, "W": 0.91246, "H": 0.9, "ws": 0.943, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 1, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 6, "pitch": 1.2, "growl": 0.6}, "decal": 5, "accent": 1}}, 
	{"id": "riva58", "paint": 13, "name": "RIVA 58", "class": "B", "price": 74000, 
		"desc": "Alçak ve geniş uzun kaputlu spor otomobil. 208 kW güç, 1280 kg.", 
		"stats": {"kw": 208.8, "top": 58.333, "power": 7600, "grip": 0.98, "steer": 0.94, "nitro": 1, "mass": 1280}, 
		"body": {"model": "riva58", "mesh_offset": Vector3(0, -0.022, 0), "L": 0.9954, "W": 0.92413, "H": 0.95, "ws": 0.959, "cab": 0.0, "cab_h": 0.95, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 3, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 0.95, "growl": 0.9}, "decal": 2, "accent": 0}}, 
	{"id": "grandtour", "paint": 10, "name": "KALDOR GRAND TOUR", "class": "A", "price": 214000, 
		"desc": "Alçak ve geniş yarış otomobili. 470 kW güç, 2450 kg.", 
		"stats": {"kw": 470.0, "top": 82.0, "power": 9400.0, "grip": 1.06, "steer": 0.94, "nitro": 1.1, "mass": 2450.0}, 
		"body": {"model": "grandtour", "L": 0.9686, "W": 0.92307, "H": 0.9, "ws": 0.914, "cab": 0.0, "cab_h": 0.9, "nose": 0.05, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 5, "ex": 4, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 1.25, "growl": 0.8}, "decal": 3, "accent": 1}}, 
	{"id": "solis", "paint": 2, "name": "SOLIS RS", "class": "S", "price": 215000, 
		"desc": "Alçak ve geniş orta motorlu spor otomobil. 466 kW güç, 1495 kg.", 
		"stats": {"kw": 466, "top": 88, "power": 10200.0, "grip": 1.26, "steer": 1.06, "nitro": 1.25, "mass": 1495}, 
		"body": {"model": "solis", "mesh_offset": Vector3(0, -0.025, 0.26), "L": 0.9742, "W": 0.91246, "H": 0.9, "ws": 0.943, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 2, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 6, "pitch": 1.2, "growl": 0.6}, "decal": 3, "accent": 1}}, 
	{"id": "voltan", "paint": 0, "name": "VOLTAN GTR", "class": "X", "price": 246000, 
		"desc": "Kısa kuyruklu pist otomobili. 598 kW güç, 1380 kg.", 
		"stats": {"kw": 598, "top": 97, "power": 13200.0, "grip": 1.34, "steer": 1.1, "nitro": 1.4, "mass": 1380, "aero": 0.4}, 
		"body": {"model": "voltan", "L": 0.9926, "W": 0.95276, "H": 0.9, "ws": 1.0, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 0, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 1.4, "growl": 0.75}, "decal": 1, "accent": 0}}, 
	{"id": "lyra", "paint": 3, "name": "LYRA SPRINT", "class": "A", "price": 277000, 
		"desc": "Kısa kuyruklu uzun kaputlu spor otomobil. 405 kW güç, 1395 kg.", 
		"stats": {"kw": 405, "top": 90, "power": 9400.0, "grip": 1.14, "steer": 1.02, "nitro": 1.15, "mass": 1395}, 
		"body": {"model": "lyra", "mesh_offset": Vector3(0, -0.022, 0), "L": 0.9954, "W": 0.88755, "H": 0.95, "ws": 0.959, "cab": 0.0, "cab_h": 0.95, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 2, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 0.95, "growl": 0.9}, "decal": 3, "accent": 1}}, 
	{"id": "kobra", "paint": 5, "name": "KOBRA R", "class": "S", "price": 308000, 
		"desc": "Kısa kuyruklu yarış otomobili. 545 kW güç, 1520 kg.", 
		"stats": {"kw": 545, "top": 94, "power": 10600.0, "grip": 1.24, "steer": 1.08, "nitro": 1.2, "mass": 1520}, 
		"body": {"model": "kobra", "L": 0.9686, "W": 0.88653, "H": 0.9, "ws": 0.914, "cab": 0.0, "cab_h": 0.9, "nose": 0.05, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 1, "ex": 4, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 1.25, "growl": 0.8}, "decal": 2, "accent": 2}}, 
	{"id": "orion", "paint": 4, "name": "ORION LM", "class": "X", "price": 339000, 
		"desc": "Kısa kuyruklu pist otomobili. 702 kW güç, 1340 kg.", 
		"stats": {"kw": 702, "top": 102, "power": 13200.0, "grip": 1.34, "steer": 1.1, "nitro": 1.4, "mass": 1340, "aero": 0.4}, 
		"body": {"model": "orion", "L": 0.9926, "W": 0.95276, "H": 0.9, "ws": 1.0, "cab": 0.0, "cab_h": 0.9, "nose": 0.03, "tail": 0.0, "wing": 0, "box": 0.0, "doors": 2, "head": 0, "rear": 0, "grille": 0, "rim": 5, "ex": 2, "fins": 0, "splitter": 0.0, "eng": {"cyl": 8, "pitch": 1.4, "growl": 0.75}, "decal": 5, "accent": 1}}
]



static func wheel_specs(body: Dictionary) -> Array:
	var L: float = body.get("L", 1.0)
	var r: = wheel_r(body)
	var a: = [[0.93, 1.38 * L], [-0.93, 1.38 * L], [0.95, -1.33 * L], [-0.95, -1.33 * L]]
	if body.get("six", false):
		var zm: = -1.33 * L + 2.3 * r + 0.08
		a.append([0.95, zm])
		a.append([-0.95, zm])
	return a


static func wheel_r(body: Dictionary) -> float:
	return 0.35 * float(body.get("ws", 1.0))


static func zero_to_100(st: Dictionary) -> float:
	var m: = float(st.get("mass", 1500.0))
	var p: = float(st.get("kw", 300.0)) * 1000.0 * 0.86
	var a_grip: = 9.81 * float(st.get("grip", 1.0)) * 0.92
	var top: = float(st.get("top", 80.0))
	var k: = p / pow(top, 3.0)
	var v: = 0.0
	var t: = 0.0
	while v < 27.78 and t < 30.0:
		var a: = minf(a_grip, p / (m * maxf(v, 1.0))) - k * v * v / m
		v += a * 0.01
		t += 0.01
	return t + 0.25


static func brake_100(st: Dictionary) -> float:
	return 27.78 * 27.78 / (2.0 * 9.81 * float(st.get("grip", 1.0)) * 1.12 * (0.85 + 0.15 * float(st.get("brake", 1.0))))


const LEGACY: = {"kivilcim": "meridian", "ruzgar": "vanguard", "toz": "stormline", "boga": "vanguard", "golge": "stormline", "yildirim": "vanguard", 
	"sahin": "stormline", "akinci": "vanguard", "kasirga": "stormline", "titan": "grandtour", "efsane": "stormline", "mermi": "stormline", 
	"simsek": "stormline", "auren": "grandtour", "piccolo": "grandtour", "roadster": "vanguard", "hxr": "meridian", "terra": "trailforge", 
	"rally": "trailforge", "zeta": "vanguard", "sora": "vanguard", "quadra": "grandtour", "raven": "vanguard", "eclipse": "vanguard", 
	"falcon": "meridian", "sovereign": "grandtour", "outlaw": "vanguard", "gtx": "vanguard", "tourer": "grandtour", "fort": "trailforge", 
	"imperial": "vanguard", "noctis": "vanguard", "desert": "trailforge", "summit": "trailforge", "toro": "trailforge", "aero": "meridian", 
	"phantom": "grandtour", "r10": "meridian", "zr8": "meridian", "rossa": "meridian", "vortex": "stormline", "velocity": "stormline", 
	"venom": "stormline", "aurelion": "stormline", "titanium": "stormline", "vanta": "vanguard", "celeste": "vanguard", "ardent": "stormline", 
	"kestrel": "vanguard", "monarch": "vanguard", "atlas": "trailforge", "solstice": "stormline", "tempest": "trailforge"}

const RIMS: = [
	{"name": "GÜMÜŞ", "color": Color(0.78, 0.8, 0.84)}, 
	{"name": "SİYAH", "color": Color(0.08, 0.08, 0.09)}, 
	{"name": "ALTIN", "color": Color(0.95, 0.72, 0.25)}, 
	{"name": "BRONZ", "color": Color(0.55, 0.35, 0.18)}, 
	{"name": "KIRMIZI", "color": Color(0.85, 0.08, 0.1)}, 
]
const WINGS: = ["YOK", "KÜÇÜK", "BÜYÜK"]

const LIVERIES: = ["YOK", "ÇİFT ŞERİT", "YAN ŞERİT", "İKİ RENK", "ALEV", "KARBON KAPUT"]
const LIVERY_COLORS: = [
	{"name": "BEYAZ", "color": Color(0.92, 0.93, 0.95)}, 
	{"name": "SİYAH", "color": Color(0.03, 0.035, 0.04)}, 
	{"name": "ALTIN", "color": Color(0.95, 0.7, 0.2)}, 
	{"name": "KIRMIZI", "color": Color(0.85, 0.06, 0.08)}, 
	{"name": "MAVİ", "color": Color(0.1, 0.35, 0.95)}, 
	{"name": "NEON YEŞİL", "color": Color(0.3, 1.0, 0.2)}, 
	{"name": "TURUNCU", "color": Color(1.0, 0.45, 0.05)}, 
]
const NEONS: = [
	{"name": "YOK", "color": Color(0, 0, 0, 0)}, 
	{"name": "MAVİ", "color": Color(0.2, 0.6, 1.0)}, 
	{"name": "MOR", "color": Color(0.7, 0.25, 1.0)}, 
	{"name": "YEŞİL", "color": Color(0.2, 1.0, 0.45)}, 
	{"name": "KIRMIZI", "color": Color(1.0, 0.15, 0.15)}, 
	{"name": "TURUNCU", "color": Color(1.0, 0.5, 0.1)}, 
]

const UPGRADES: = {
	"motor": {"name": "MOTOR", "price": 6000}, 
	"nitro": {"name": "NİTRO", "price": 4000}, 
	"lastik": {"name": "LASTİK", "price": 5000}, 
	"fren": {"name": "FREN", "price": 3500}, 
	"suspansiyon": {"name": "SÜSPANSİYON", "price": 4500}, 
}
const MAX_LEVEL: = 3


const CATEGORIES: = ["HYPER", "SUPER", "GT", "LÜKS"]
const CATEGORY_COLORS: = {"HYPER": Color(1.0, 0.2, 0.16), "SUPER": Color(1.0, 0.6, 0.12), "GT": Color(0.3, 0.65, 1.0), 
	"LÜKS": Color(0.8, 0.6, 1.0), "SUV": Color(0.35, 0.9, 0.55), "OFF-ROAD": Color(0.85, 0.7, 0.4)}
const _CATEGORY: = {"meridian": "SUPER", "vanguard": "GT", "stormline": "HYPER", "aerion": "SUPER", "heritage72": "GT", "regents": "LÜKS", "zevran": "SUPER", "asteron9r": "HYPER", "fr1": "HYPER", "trailforge": "GT", "ironclad": "HYPER", "goliath": "SUPER", "solis": "SUPER", "voltan": "HYPER", "lyra": "GT", "kobra": "SUPER", "orion": "HYPER", "norvex": "HYPER", "riva58": "GT", "grandtour": "LÜKS"}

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


static func final_stats(car: Dictionary, cfg: Dictionary) -> Dictionary:
	var s: Dictionary = car["stats"].duplicate()
	var m: = int(cfg.get("motor", 0))
	var n: = int(cfg.get("nitro", 0))
	var l: = int(cfg.get("lastik", 0))
	s["power"] = s["power"] * (1.0 + 0.05 * m)
	s["kw"] = s.get("kw", 250.0) * (1.0 + 0.06 * m)
	s["top"] = s["top"] * (1.0 + 0.02 * m)
	s["nitro"] = s["nitro"] * (1.0 + 0.1 * n)
	s["grip"] = s["grip"] * (1.0 + 0.04 * l)

	var f: = int(cfg.get("fren", 0))
	var sp: = int(cfg.get("suspansiyon", 0))
	s["brake"] = float(s.get("brake", 1.0)) * (1.0 + 0.1 * f)
	s["susp"] = 1.0 + 0.025 * sp
	s["grip"] = s["grip"] * (1.0 + 0.01 * sp)
	s["steer"] = s["steer"] * (1.0 + 0.01 * sp)
	return s


static func ratings(s: Dictionary) -> Dictionary:
	return {
		"HIZ": clampf((s["top"] - 58.0) / 66.0, 0.05, 1.0), 
		"İVME": clampf((s.get("kw", 250.0) / s["mass"] - 0.1) / 0.68, 0.05, 1.0), 
		"YOL TUTUŞ": clampf((s["grip"] * 0.6 + s["steer"] * 0.4 - 0.85) / 0.45, 0.05, 1.0), 
		"NİTRO": clampf((s["nitro"] - 0.8) / 1.8, 0.05, 1.0), 
		"FREN": clampf((50.0 - brake_100(s)) / 22.0, 0.05, 1.0), 
		"KONTROL": clampf((s["steer"] * 0.5 + s["grip"] * 0.3 + float(s.get("susp", 1.0)) * 0.2 - 0.85) / 0.45, 0.05, 1.0), 
	}


static func perf(s: Dictionary) -> float:
	return float(s["top"]) * pow(float(s.get("kw", 250.0)) / float(s["mass"]), 0.35)



static func rival_car(player_stats: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var p: = perf(player_stats)
	var pool: Array = []
	for c in CARS:
		var q: = perf(c["stats"])
		if q >= p * 0.97 and q <= p * 1.12:
			pool.append(c)
	if pool.size() < 3:
		var sorted: = CARS.duplicate()
		sorted.sort_custom( func(a, b): return absf(perf(a["stats"]) - p * 1.03) < absf(perf(b["stats"]) - p * 1.03))
		pool = sorted.slice(0, 4)
	return pool[rng.randi_range(0, pool.size() - 1)]
