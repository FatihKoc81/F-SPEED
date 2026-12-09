class_name Achievements
extends RefCounted
## Başarımlar (3.1.0): koşul GameState istatistiklerinden okunur; açılınca bir kez para ödülü.

const LIST := [
	{"id": "first_win", "name": "İLK ZAFER", "desc": "Bir yarış kazan", "reward": 5000},
	{"id": "wins10", "name": "SERİ GALİP", "desc": "10 yarış kazan", "reward": 25000},
	{"id": "speed250", "name": "IŞIK HIZI", "desc": "250 km/s'yi geç", "reward": 5000},
	{"id": "speed300", "name": "300 KULÜBÜ", "desc": "300 km/s'yi geç", "reward": 15000},
	{"id": "km100", "name": "UZUN YOL", "desc": "Toplam 100 km sür", "reward": 10000},
	{"id": "km500", "name": "ASFALT KURDU", "desc": "Toplam 500 km sür", "reward": 40000},
	{"id": "drift5k", "name": "YANLAMA", "desc": "Drift yarışmasında 5.000 puan", "reward": 8000},
	{"id": "drift20k", "name": "DRİFT KRALI", "desc": "Drift yarışmasında 20.000 puan", "reward": 30000},
	{"id": "ghost", "name": "HAYALETİ GEÇ", "desc": "Zamana karşıda kendi hayaletini yen", "reward": 6000},
	{"id": "ghost10", "name": "KENDİNİ AŞ", "desc": "Hayaletini 10 kez yen", "reward": 25000},
	{"id": "elim", "name": "SON KALAN", "desc": "Eleme yarışını kazan", "reward": 10000},
	{"id": "heat3", "name": "ARANAN", "desc": "Aranma 3'te polisten kaç", "reward": 12000},
	{"id": "near50", "name": "KIL PAYI", "desc": "50 yakın geçiş yap", "reward": 8000},
	{"id": "stars12", "name": "KULÜP YILDIZI", "desc": "Kariyerde 12 yıldız topla", "reward": 20000},
	{"id": "stars48", "name": "EFSANE", "desc": "Kariyerin tüm yıldızları", "reward": 100000},
	{"id": "level10", "name": "TECRÜBELİ", "desc": "Sürücü seviyesi 10", "reward": 20000},
	{"id": "garage", "name": "KOLEKSİYONER", "desc": "Tüm araçlara sahip ol", "reward": 50000},
	{"id": "radar", "name": "FLAŞ", "desc": "Hız radarından 280 km/s ile geç", "reward": 10000},
	{"id": "photo", "name": "FOTOĞRAFÇI", "desc": "Fotoğraf modunda bir kare çek", "reward": 3000},
]

static func by_id(id: String) -> Dictionary:
	for a in LIST:
		if a["id"] == id:
			return a
	return {}

static func met(id: String, gs) -> bool:
	match id:
		"first_win": return gs.wins >= 1
		"wins10": return gs.wins >= 10
		"speed250": return gs.top_kmh >= 250.0
		"speed300": return gs.top_kmh >= 300.0
		"km100": return gs.total_km >= 100.0
		"km500": return gs.total_km >= 500.0
		"drift5k": return _max(gs.drift_best) >= 5000.0
		"drift20k": return _max(gs.drift_best) >= 20000.0
		"ghost": return gs.ghost_beats >= 1
		"ghost10": return gs.ghost_beats >= 10
		"elim": return gs.elim_wins >= 1
		"heat3": return gs.best_escape_heat >= 3
		"near50": return gs.near_misses >= 50
		"stars12": return gs.total_stars() >= 12
		"stars48": return gs.total_stars() >= gs.CAREER.size() * 3
		"level10": return gs.driver_level() >= 10
		"garage":
			for c in CarCatalog.CARS:
				if not gs.owns(c["id"]):
					return false
			return true
		"radar": return _max(gs.radar_best) >= 280.0
		"photo": return gs.photos >= 1
	return false

static func _max(d: Dictionary) -> float:
	var m := 0.0
	for k in d:
		m = maxf(m, float(d[k]))
	return m

static func count(gs) -> int:
	var n := 0
	for a in LIST:
		if gs.achievements.has(a["id"]):
			n += 1
	return n
