extends Node
## Oyun durumu: seçilen mod, araç rengi, grafik kalitesi ve kayıtlı rekorlar.

const SAVE_PATH := "user://fspeed.cfg"
## Uygulama sürümü: export_presets.cfg'deki version/code ve version/name ile aynı olmalı (build_android.sh denetler)
const VERSION_CODE := 104
const VERSION_NAME := "8.10.0"
## Oyunun adı (sahip 2026-12-04: "F-SPEED kalsın", parlama yok)
const GAME_NAME := "F-SPEED"

const MODE_RACE := "race"
const MODE_FREE := "free"
const MODE_CHASE := "chase" # 3. aşama: polis kovalamacası
## 3.1: zamana karşı (hayalet araç), drift yarışması, eleme
const MODE_TIME := "time"
const MODE_DRIFT := "drift"
const MODE_ELIM := "elim"
const TIME_LAPS := 3
const DRIFT_LAPS := 2
const ELIM_RIVALS := 5
const ELIM_INTERVAL := 25.0
## Kalıcı istatistikler ve başarımlar
var top_kmh := 0.0
var total_km := 0.0
var drift_best := {}        # pist id -> en iyi drift puanı
var elim_wins := 0
var ghost_beats := 0
var near_misses := 0
var radar_best := {}        # "pist:radar" -> km/s
var achievements := {}      # id -> true
var escapes := 0
var photos := 0
## 3.2: müzik (0 kapalı .. 3 yüksek) ve günlük görevler
var music_vol := 2
const MUSIC_DB := [-80.0, -22.0, -15.0, -9.0]
var _music: AudioStreamPlayer
var _music_name := ""
var _music_tween: Tween
var daily_date := ""
var daily: Array = []        # [{id, goal, base, done}]
var day_drift := 0
var day_radar := 0.0
var day_elim_best := 99
var best_escape_heat := 0

const PAINTS := [
	{"name": "Kızıl Alev", "color": Color("#d4141f")},
	{"name": "Gece Mavisi", "color": Color("#1546d6")},
	{"name": "Zehir Yeşili", "color": Color("#22c55e")},
	{"name": "Altın Turuncu", "color": Color("#ff7a12")},
	{"name": "Kar Beyazı", "color": Color("#e8edf2")},
	{"name": "Siyah İnci", "color": Color("#121418")},
	{"name": "Neon Mor", "color": Color("#8b2cf5")},
	{"name": "Titanyum Gri", "color": Color("#7d838c")},
	{"name": "Bordo", "color": Color("#6a0b16")},
	{"name": "Şampanya", "color": Color("#c9b48a")},
	{"name": "Okyanus Mavisi", "color": Color("#0b2a55")},
	{"name": "Zeytin Yeşili", "color": Color("#4a5424")},
	{"name": "Gümüş", "color": Color("#b9bfc7")},
	{"name": "Turkuaz", "color": Color("#16727a")},
	# 8.8: F-SPEED Chroma'dan
	{"name": "Güneş Sarısı", "color": Color("#ffb509")},
	{"name": "Orman Yeşili", "color": Color("#027047")},
	{"name": "Kutup Grisi", "color": Color("#93a6bd")},
	{"name": "Bakır Sedef", "color": Color("#b24522")},
	{"name": "Safir", "color": Color("#175bdb")},
	{"name": "Buz Mavisi", "color": Color("#55b1c6")},
	{"name": "Obsidyen", "color": Color("#161925")},
]

const RIVAL_NAMES := ["KARTAL", "GÖLGE", "FIRTINA", "TURBO", "ŞİMŞEK"]

var mode: String = MODE_RACE
var laps: int = 3
var rivals: int = 3
var paint_index: int = 0
## Garaj (1. aşama): para, seçili araç ve araç başına ayarlar/parçalar
## Deneme için (sahip 2026-11-29: "başlangıçta tüm arabaları alacak param olsun"); 7.0: 32 aracın toplamı 4,56 milyon
const START_MONEY := 5000000
var money: int = START_MONEY
var car_id: String = "meridian"
var garage := {}
var _tv_tuned := false
const DEFAULT_QUALITY := 2
var quality: int = DEFAULT_QUALITY # 0 düşük, 1 orta, 2 yüksek, 3 ultra
## 8.9: oyuncu grafik ayarına dokunmadıysa seviye telefonun ekran kartına göre seçilir (`_telefona_gore`), yarışta yetmezse
## kendiliğinden bir kademe iner. Dokunduysa hep onun seçimi kalır.
var kalite_secili := false
## Hava (2. aşama)
const WEATHER_CLEAR := 0
const WEATHER_RAIN := 1
const WEATHER_FOG := 2  # 3.4: yoğun sis (görüş kısa, far hüzmesi belirgin)
const WEATHER_NAMES := ["AÇIK", "YAĞMUR", "SİS"]
var weather: int = WEATHER_CLEAR
## 3.0: günün saati (GECE / GÜN BATIMI) ve pist seçimi; pist rekorları pist başına
const TOD_NIGHT := 0
const TOD_DUSK := 1
const TOD_DAY := 2  # 8.6: gündüz (dunya pistleri)
var tod: int = TOD_NIGHT
var saat: int = TOD_DAY  # 8.8: yeni pistlerde günün saati
var track_id := 0
var track_bests := {}
## Direksiyon kontrolü (sahip 2026-11-29: "Seçenek, Direksiyon, Jiroskop veya gamepad")
const CONTROL_WHEEL := 0
const CONTROL_TILT := 1
const CONTROL_PAD := 2
var control: int = CONTROL_PAD
# Touch is temporary fallback, never overwrites the saved explicit control choice.
var _touch_override: bool = false
## Direksiyon hassasiyeti (sahip: "az çevirince çok dönüyor"): 0 düşük, 1 orta, 2 yüksek
var steer_sens: int = 1
## 5.0: kol analog ölü bölgesi (0 küçük, 1 orta, 2 büyük)
var pad_dead: int = 1
const PAD_DEADS := [0.08, 0.15, 0.25]
## 5.0: rakip zorluğu (kariyer dışı yarışlar; kariyerde kademe belirler)
var ai_level: int = 1
## Sürüş yardımı: 0 kapalı, 1 orta, 2 yüksek (varsayılan yüksek; sahip: "yolda tutamıyorum")
var assist: int = 2
## 8.7: virajda arkadan kayış 0 AZ, 1 ORTA (örnek videolar), 2 ÇOK
var kayma: int = 1
var ideal_cizgi := false # 8.8: yolda ideal çizgi okları
var ayna := true # 8.7: dikiz aynası (ORTA ve üstü kalitede)
var direksiyon := 0 # 8.10: ekran direksiyonunun modeli (DIREKSIYONLAR)
## [görünen ad, resim adı (assets/ui/kumanda)]
const DIREKSIYONLAR := [["GT", "direksiyon"], ["RALLİ", "direksiyon_ralli"], ["KLASİK", "direksiyon_klasik"], ["FORMULA", "direksiyon_formula"]]
const STEER_SENS := [0.55, 0.7, 0.85]
var _tilt_zero := 0.0
## Jiroskop yönü ters mi (telefona göre değişebilir; menüden seçilir)
var tilt_invert := false
var _tilt_smooth := 0.0
var best_lap: float = 0.0
var best_race: float = 0.0
var wins: int = 0
var races: int = 0

## ---- SHIFT (2.0.0): manuel vites, kalıcı kamera, sürücü profili (Hassas / Agresif puan, XP, seviye), kariyer kademeleri
const GEARBOX_AUTO := 0
const GEARBOX_MANUAL := 1
var gearbox: int = GEARBOX_AUTO
## Son kullanılan kamera (varsayılan ARAÇ İÇİ: kask kamerası)
var camera_mode: int = 0
var xp: int = 0
var prec_total: int = 0
var agg_total: int = 0
const MAX_LEVEL := 50
## Seçili kariyer etkinliği (CAREER düz dizin), -1 = kariyer dışı
var career_event: int = -1
var career_stars := {}
## Kademe: gereken toplam yıldız, rakip yetenek farkı; etkinlik türleri: race (yarış), duel (bire bir), time (zamana karşı)
const TIERS := [
	{"name": "KADEME 1 · SOKAK", "need": 0, "skill": -0.05},
	{"name": "KADEME 2 · KULÜP", "need": 6, "skill": -0.02},
	{"name": "KADEME 3 · PRO", "need": 15, "skill": 0.01},
	{"name": "KADEME 4 · ŞAMPİYONA", "need": 27, "skill": 0.04},
	{"name": "KADEME 5 · EFSANE", "need": 40, "skill": 0.06},
]
const CAREER := [
	{"id": "t1a", "tier": 0, "name": "ISINMA TURU", "type": "race", "laps": 1, "rivals": 3, "weather": 0, "reward": 2500, "pts": 400, "track": 0, "tod": 0},
	{"id": "t1b", "tier": 0, "name": "ŞEHİR TURU", "type": "time", "laps": 2, "rivals": 0, "weather": 0, "reward": 2000, "times": [62.0, 58.0, 55.0], "track": 0, "tod": 0},
	{"id": "t1c", "tier": 0, "name": "İLK DÜELLO", "type": "duel", "laps": 2, "rivals": 1, "weather": 0, "reward": 3000, "pts": 600, "track": 1, "tod": 1},
	{"id": "t1d", "tier": 0, "name": "SOKAK KUPASI", "type": "race", "laps": 3, "rivals": 4, "weather": 0, "reward": 5000, "pts": 1200, "track": 0, "tod": 0},
	{"id": "t2a", "tier": 1, "name": "ISLAK ASFALT", "type": "race", "laps": 2, "rivals": 4, "weather": 1, "reward": 6000, "pts": 900, "track": 2, "tod": 0},
	{"id": "t2b", "tier": 1, "name": "KULÜP TURU", "type": "time", "laps": 2, "rivals": 0, "weather": 0, "reward": 5000, "times": [58.0, 55.0, 52.0], "track": 0, "tod": 0},
	{"id": "t2c", "tier": 1, "name": "KULÜP DÜELLOSU", "type": "duel", "laps": 3, "rivals": 1, "weather": 0, "reward": 7000, "pts": 1000, "track": 2, "tod": 1},
	{"id": "t2d", "tier": 1, "name": "KULÜP ŞAMPİYONASI", "type": "race", "laps": 3, "rivals": 5, "weather": 0, "reward": 10000, "pts": 1600, "track": 1, "tod": 0},
	{"id": "t3a", "tier": 2, "name": "YAĞMUR SINAVI", "type": "race", "laps": 3, "rivals": 5, "weather": 1, "reward": 14000, "pts": 1800, "track": 1, "tod": 0},
	{"id": "t3b", "tier": 2, "name": "PRO TUR", "type": "time", "laps": 3, "rivals": 0, "weather": 0, "reward": 12000, "times": [55.0, 52.0, 49.0], "track": 0, "tod": 0},
	{"id": "t3c", "tier": 2, "name": "PRO DÜELLO", "type": "duel", "laps": 3, "rivals": 1, "weather": 1, "reward": 16000, "pts": 1400, "track": 0, "tod": 1},
	{"id": "t3d", "tier": 2, "name": "PRO GRAND PRİX", "type": "race", "laps": 5, "rivals": 5, "weather": 0, "reward": 25000, "pts": 3000, "track": 2, "tod": 1},
	{"id": "t4a", "tier": 3, "name": "ŞAMPİYON ELEMESİ", "type": "race", "laps": 3, "rivals": 5, "weather": 0, "reward": 30000, "pts": 2200, "track": 1, "tod": 1},
	{"id": "t4b", "tier": 3, "name": "REKOR TURU", "type": "time", "laps": 3, "rivals": 0, "weather": 1, "reward": 25000, "times": [56.0, 53.0, 50.0], "track": 0, "tod": 0},
	{"id": "t4c", "tier": 3, "name": "EFSANE DÜELLO", "type": "duel", "laps": 5, "rivals": 1, "weather": 0, "reward": 40000, "pts": 2400, "track": 2, "tod": 0},
	{"id": "t4d", "tier": 3, "name": "BÜYÜK ŞAMPİYONA", "type": "race", "laps": 5, "rivals": 5, "weather": 1, "reward": 60000, "pts": 4000, "track": 0, "tod": 0},
	# 3.4: kademe 5 — drift ve eleme etkinlikleri, havalimanı, sis
	{"id": "t5a", "tier": 4, "name": "PİST IŞIKLARI", "type": "race", "laps": 3, "rivals": 5, "weather": 2, "reward": 70000, "pts": 3000, "track": 3, "tod": 0},
	{"id": "t5b", "tier": 4, "name": "LİMAN DRİFTİ", "type": "drift", "laps": 2, "rivals": 0, "weather": 0, "reward": 50000, "scores": [3000.0, 6000.0, 10000.0], "track": 2, "tod": 1},
	{"id": "t5c", "tier": 4, "name": "SON KALAN", "type": "elim", "laps": 0, "rivals": 5, "weather": 1, "reward": 80000, "track": 1, "tod": 0},
	{"id": "t5d", "tier": 4, "name": "F-SPEED FİNALİ", "type": "race", "laps": 5, "rivals": 5, "weather": 0, "reward": 150000, "pts": 5000, "track": 3, "tod": 1},
]

func gearbox_name() -> String:
	return ["OTOMATİK", "MANUEL"][clampi(gearbox, 0, 1)]

func cycle_gearbox() -> void:
	gearbox = (gearbox + 1) % 2
	save_data()

## Seviye L'den L+1'e gereken XP
static func level_need(level: int) -> int:
	return 1000 + 500 * level

func driver_level() -> int:
	var lvl := 1
	var left := xp
	while lvl < MAX_LEVEL and left >= level_need(lvl):
		left -= level_need(lvl)
		lvl += 1
	return lvl

## Mevcut seviyedeki ilerleme 0..1
func level_progress() -> float:
	var lvl := 1
	var left := xp
	while lvl < MAX_LEVEL and left >= level_need(lvl):
		left -= level_need(lvl)
		lvl += 1
	return 1.0 if lvl >= MAX_LEVEL else float(left) / float(level_need(lvl))

## Yarış puanlarını sürücü profiline ekler; kazanılan seviye başına 5.000 ₺ × seviye ödül. Dönüş: [seviye artışı, ödül]
func add_points(prec: int, agg: int) -> Array:
	var before := driver_level()
	prec_total += maxi(prec, 0)
	agg_total += maxi(agg, 0)
	xp += maxi(prec, 0) + maxi(agg, 0)
	var after := driver_level()
	var bonus := 0
	for l in range(before + 1, after + 1):
		bonus += 5000 * l
	money += bonus
	save_data()
	return [after - before, bonus]

## Sürücü profili: Hassas mı Agresif mi (Shift tarzı)
func driver_style() -> String:
	var tot := prec_total + agg_total
	if tot <= 0:
		return "YENİ SÜRÜCÜ"
	var p := float(prec_total) / tot
	if p > 0.6:
		return "HASSAS SÜRÜCÜ"
	if p < 0.4:
		return "AGRESİF SÜRÜCÜ"
	return "DENGELİ SÜRÜCÜ"

func total_stars() -> int:
	var t := 0
	for k in career_stars:
		t += int(career_stars[k])
	return t

func tier_unlocked(tier: int) -> bool:
	return total_stars() >= int(TIERS[clampi(tier, 0, TIERS.size() - 1)]["need"])

func event() -> Dictionary:
	return CAREER[career_event] if career_event >= 0 and career_event < CAREER.size() else {}

func race_laps() -> int:
	if not event().is_empty():
		return int(event()["laps"])
	if mode == MODE_TIME:
		return TIME_LAPS
	if mode == MODE_DRIFT:
		return DRIFT_LAPS
	return int(event().get("laps", laps))

func race_rivals() -> int:
	if not event().is_empty():
		return int(event()["rivals"])
	if mode == MODE_ELIM:
		return ELIM_RIVALS
	if mode == MODE_TIME or mode == MODE_DRIFT:
		return 0
	return int(event().get("rivals", rivals))

## Pist kimliği (hayalet/drift rekoru dosya anahtarı)
func track_key() -> String:
	return str(Track.LAYOUTS[race_track()]["id"])

func record_drift(score: int) -> bool:
	ensure_daily()
	day_drift = maxi(day_drift, score)
	var k := track_key()
	if score > int(drift_best.get(k, 0)):
		drift_best[k] = score
		save_data()
		return true
	return false

func record_radar(key: String, kmh: float) -> bool:
	ensure_daily()
	day_radar = maxf(day_radar, kmh)
	var k := track_key() + ":" + key
	if kmh > float(radar_best.get(k, 0.0)):
		radar_best[k] = kmh
		return true
	return false

# ---- Müzik ------------------------------------------------------------------------------------------------

## AYARLAR: varsayılan kamera
func cycle_camera_default() -> void:
	camera_mode = (camera_mode + 1) % ChaseCamera.MODES.size()
	save_data()

func music_name() -> String:
	return ["KAPALI", "DÜŞÜK", "ORTA", "YÜKSEK"][clampi(music_vol, 0, 3)]

func cycle_music() -> void:
	music_vol = (music_vol + 1) % 4
	save_data()
	if _music:
		_music.volume_db = MUSIC_DB[music_vol]
		if music_vol == 0:
			_music.stop()
		elif not _music.playing and _music_name != "":
			_music.play()

## "menu" ya da "race" (iki yarış parçasından biri). Yumuşak geçiş.
func play_music(which: String) -> void:
	if _music == null:
		_music = AudioStreamPlayer.new()
		_music.name = "Music"
		_music.bus = "Master"
		add_child(_music)
	var file := which
	if which == "race":
		file = ["race", "race2"][randi() % 2]
	if _music_name == file and _music.playing:
		return
	_music_name = file
	var st = load("res://assets/music/%s.ogg" % file)
	if st == null:
		return
	if st is AudioStreamOggVorbis:
		st.loop = true
	if _music_tween:
		_music_tween.kill()
	_music.stream = st
	_music.volume_db = -40.0
	if music_vol == 0:
		_music.stop()
		return
	_music.play()
	_music_tween = create_tween()
	_music_tween.tween_property(_music, "volume_db", MUSIC_DB[music_vol], 1.2)

# ---- Günlük görevler ---------------------------------------------------------------------------------------

const DAILY_POOL := [
	{"id": "win", "name": "Bir yarış kazan", "goals": [1, 1, 2], "reward": 6000},
	{"id": "near", "name": "%d yakın geçiş yap", "goals": [5, 10, 15], "reward": 5000},
	{"id": "km", "name": "%d km sür", "goals": [5, 10, 20], "reward": 5000},
	{"id": "drift", "name": "Drift yarışmasında %s puan", "goals": [2500, 4000, 6000], "reward": 7000},
	{"id": "radar", "name": "Hız radarından %d km/s ile geç", "goals": [200, 220, 240], "reward": 6000},
	{"id": "ghost", "name": "Hayaletini yen", "goals": [1, 1, 2], "reward": 7000},
	{"id": "elim", "name": "Elemede ilk %d", "goals": [3, 2, 1], "reward": 8000},
	{"id": "escape", "name": "Polisten kaç", "goals": [1, 1, 2], "reward": 8000},
]

func _daily_stat(id: String) -> float:
	match id:
		"win": return wins
		"near": return near_misses
		"km": return total_km
		"ghost": return ghost_beats
		"escape": return escapes
		"drift": return day_drift
		"radar": return day_radar
		"elim": return day_elim_best
	return 0.0

## Bugünün üç görevi (tarih tohumlu); yeni gün başlayınca yenilenir
func ensure_daily() -> void:
	var today := Time.get_date_string_from_system()
	if daily_date == today and daily.size() == 3:
		return
	daily_date = today
	day_drift = 0
	day_radar = 0.0
	day_elim_best = 99
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(today)
	var pool := range(DAILY_POOL.size())
	daily = []
	for k in 3:
		var pick: int = pool[rng.randi_range(0, pool.size() - 1)]
		pool.erase(pick)
		var d: Dictionary = DAILY_POOL[pick]
		var goal: int = d["goals"][rng.randi_range(0, 2)]
		var base := 0.0 if d["id"] in ["drift", "radar", "elim"] else _daily_stat(d["id"])
		daily.append({"id": d["id"], "goal": goal, "base": base, "done": false})
	save_data()

func daily_def(id: String) -> Dictionary:
	for d in DAILY_POOL:
		if d["id"] == id:
			return d
	return {}

func daily_text(t: Dictionary) -> String:
	var d := daily_def(t["id"])
	var n: String = d["name"]
	if "%s" in n:
		return n % format_money(int(t["goal"]))
	if "%d" in n:
		return n % int(t["goal"])
	return n if int(t["goal"]) <= 1 else n + " (×%d)" % int(t["goal"])

## İlerleme 0..1
func daily_progress(t: Dictionary) -> float:
	if t["done"]:
		return 1.0
	var v := _daily_stat(t["id"])
	if t["id"] == "elim":
		return 1.0 if v <= float(t["goal"]) else 0.0
	return clampf((v - float(t["base"])) / maxf(float(t["goal"]), 0.001), 0.0, 1.0)

## Tamamlanan görevlerin ödülü verilir. Dönüş: yeni tamamlananlar [{text, reward}]
func check_daily() -> Array:
	ensure_daily()
	var out: Array = []
	for t in daily:
		if not t["done"] and daily_progress(t) >= 1.0:
			t["done"] = true
			var r := int(daily_def(t["id"])["reward"])
			money += r
			out.append({"text": daily_text(t), "reward": r})
	if not out.is_empty():
		save_data()
	return out

## Başarımları denetler; yeni açılanlar için ödül verir. Dönüş: yeni açılan başarımlar [{name, reward}]
func check_achievements() -> Array:
	var fresh: Array = []
	for a in Achievements.LIST:
		if achievements.has(a["id"]):
			continue
		if Achievements.met(a["id"], self):
			achievements[a["id"]] = true
			money += int(a["reward"])
			fresh.append(a)
	if not fresh.is_empty():
		save_data()
	return fresh

func race_weather() -> int:
	return int(event().get("weather", weather))

func race_tod() -> int:
	if is_world_track():
		if career_event >= 0:  # kariyerde akşam yarışları gün batımında
			return TOD_DUSK if int(event().get("tod", 0)) == TOD_DUSK else TOD_DAY
		return clampi(saat, 0, 2)
	return clampi(int(event().get("tod", tod)), 0, 1)

func is_world_track(i: int = -1) -> bool:
	return Track.LAYOUTS[race_track() if i < 0 else clampi(i, 0, Track.LAYOUTS.size() - 1)].has("dunya")

func race_track() -> int:
	return clampi(int(event().get("track", track_id)), 0, Track.LAYOUTS.size() - 1)

func track_name(i: int = -1) -> String:
	return Track.LAYOUTS[clampi(track_id if i < 0 else i, 0, Track.LAYOUTS.size() - 1)]["name"]

func cycle_track() -> void:
	track_id = (track_id + 1) % Track.LAYOUTS.size()
	save_data()

func tod_name(t: int = -1) -> String:
	return ["GECE", "GÜN BATIMI", "GÜNDÜZ"][clampi(saat if t < 0 else t, 0, 2)]

func cycle_saat() -> void:
	saat = posmod(saat - 1, 3)
	save_data()

## Pistin en iyi turu ve en iyi yarışı [tur, yarış]. MERKEZ eski kayıtları kullanır.
func best_for(i: int) -> Array:
	if i <= 0:
		return [best_lap, best_race]
	var v = track_bests.get(Track.LAYOUTS[clampi(i, 0, Track.LAYOUTS.size() - 1)]["id"], [0.0, 0.0])
	return [float(v[0]), float(v[1])]

func _set_best(i: int, lap_t: float, race_t: float) -> void:
	if i <= 0:
		best_lap = lap_t
		best_race = race_t
	else:
		track_bests[Track.LAYOUTS[i]["id"]] = [lap_t, race_t]

## Kariyer yıldızları (0..3). Yarış/düello: ilk 3 = 1, galibiyet = 2, galibiyet + puan hedefi = 3.
## Zamana karşı: en iyi tur bronz/gümüş/altın sürelerinin altında.
static func stars_for(ev: Dictionary, position: int, points: int, best: float) -> int:
	if ev.is_empty():
		return 0
	if ev["type"] == "drift":
		var sd := 0
		for sc in ev["scores"]:
			if points >= int(sc):
				sd += 1
		return sd
	if ev["type"] == "elim":
		return 3 if position == 1 else (2 if position == 2 else (1 if position == 3 else 0))
	if ev["type"] == "time":
		var st := 0
		for t in ev["times"]:
			if best > 0.0 and best <= float(t):
				st += 1
		return st
	var s := 0
	var podium := 1 if ev["type"] == "duel" else 3
	if position >= 1 and position <= podium:
		s = 1
	if position == 1:
		s = 2
		if points >= int(ev.get("pts", 0)):
			s = 3
	return s

## Kariyer sonucunu kaydeder (en iyi yıldız kalır); yeni yıldız başına etkinlik ödülünün üçte biri. Dönüş: [yıldız, ödül]
func finish_career(position: int, points: int, best: float) -> Array:
	var ev := event()
	if ev.is_empty():
		return [0, 0]
	var st := stars_for(ev, position, points, best)
	var old := int(career_stars.get(ev["id"], 0))
	var reward := 0
	if st > old:
		reward = int(ev["reward"]) * (st - old) / 3
		career_stars[ev["id"]] = st
	money += reward
	save_data()
	return [st, reward]

## Oyun kolu kullanılıyor mu (son girdi koldan geldiyse true; dokunuş gelince false)
var pad_active := false
signal input_mode_changed(pad: bool)

var _native_pad_audit := false
var _bridge_pad_pressed: Dictionary = {}
var _bridge_pad_axis: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_native_pad_audit = OS.has_feature("android") and OS.has_feature("sekiz") and FileAccess.file_exists("user://fspeed_native_input_audit.enabled")
	_setup_input()
	if OS.has_feature("android") and Engine.has_singleton("FSpeedPadBridge"):
		var bridge := Engine.get_singleton("FSpeedPadBridge")
		bridge.connect("nativePadControl", _native_pad_control)
		bridge.connect("nativePadAxis", _native_pad_axis)
		bridge.enableNativePadBridge()
	load_data()
	unlock_all_cars()
	apply_deadzone()
	low_gpu = (RenderingServer.get_rendering_device() == null and not OS.has_feature("editor")) or OS.get_environment("FSPEED_LOW_GPU") == "1"
	if low_gpu and not _tv_tuned:
		_tv_tuned = true
		save_data()
	if not kalite_secili:
		quality = _telefona_gore(RenderingServer.get_video_adapter_name(), low_gpu)
	pad_active = Input.get_connected_joypads().size() > 0
	Input.joy_connection_changed.connect(_on_joy_changed)

# Canonical shoulder, directional and digital trigger keys bypass the raw Android SDL mapping,
# retaining exact engine seat identity from the stock Android registration map.
func _native_pad_control(device: int, button: int, pressed: bool) -> void:
	if device < 0 or button not in [9, 10, 11, 12, 13, 14, 15, 16]:
		return
	var key := Vector2i(device, button)
	if pressed:
		if _bridge_pad_pressed.has(key):
			return
		_bridge_pad_pressed[key] = true
	else:
		if not _bridge_pad_pressed.erase(key):
			return
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	event.pressure = 1.0 if pressed else 0.0
	Input.parse_input_event(event)

func _native_pad_axis(device: int, axis: int, value: float) -> void:
	if device < 0 or axis not in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] or not is_finite(value):
		return
	value = clampf(value, 0.0, 1.0)
	var key := Vector2i(device, axis)
	if value > 0.0:
		_bridge_pad_axis[key] = value
	else:
		_bridge_pad_axis.erase(key)
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)

func _release_bridge_pad(device: int = -1) -> void:
	for key in _bridge_pad_pressed.keys():
		if device < 0 or key.x == device:
			_native_pad_control(key.x, key.y, false)
	for key in _bridge_pad_axis.keys():
		if device < 0 or key.x == device:
			_native_pad_axis(key.x, key.y, 0.0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release_bridge_pad()

func _on_joy_changed(_device: int, connected: bool) -> void:
	if not connected:
		_release_bridge_pad(_device)
	var any_pad := connected or Input.get_connected_joypads().size() > 0
	if not any_pad:
		_set_pad(false)
		_touch_override = control == CONTROL_PAD
	elif control == CONTROL_PAD and connected:
		_touch_override = false
		_set_pad(true)

func _set_pad(on: bool) -> void:
	if on != pad_active:
		pad_active = on
		input_mode_changed.emit(on)

func _input(event: InputEvent) -> void:
	var pad_event: bool = false
	if event is InputEventJoypadButton:
		pad_event = (event as InputEventJoypadButton).pressed
		# Sekiz phone test flavour, device-local only: trace canonical pad actions (not typed text).
		# This makes Android controller regression evidence possible without exporting test scenes.
		if _native_pad_audit:
			var b := event as InputEventJoypadButton
			var matches: PackedStringArray = []
			for name in ["throttle", "brake", "steer_left", "steer_right", "nitro", "handbrake", "reset_car", "pause", "camera", "shift_up", "shift_down", "ui_accept", "ui_cancel", "ui_select", "ui_left", "ui_right", "ui_up", "ui_down"]:
				if event.is_action(name):
					matches.append("%s:%d" % [name, int(Input.is_action_pressed(name))])
			var scene := get_tree().current_scene
			print("FSPEED_NATIVE_PAD scene=%s device=%d button=%d down=%d actions=%s" % [scene.scene_file_path if scene else "-", b.device, b.button_index, int(b.pressed), ",".join(matches)])
	elif event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		pad_event = absf(motion.axis_value) > 0.5
		if _native_pad_audit and motion.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
			print("FSPEED_NATIVE_AXIS device=%d axis=%d value=%f nitro=%d handbrake=%d" % [motion.device, motion.axis, motion.axis_value, int(Input.is_action_pressed("nitro")), int(Input.is_action_pressed("handbrake"))])
		elif _native_pad_audit and motion.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
			print("FSPEED_NATIVE_STICK device=%d axis=%d value=%f" % [motion.device, motion.axis, motion.axis_value])
	if pad_event:
		_touch_override = false
		_set_pad(true)
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		# Ekran dokunuşu koldan geri döner; kayıtlı seçim (özellikle OYUN KOLU) değişmez.
		_touch_override = true
		_set_pad(false)

## Bağlı tüm kollarda titreşim (zayıf/güçlü motor 0..1, süre sn)
func rumble(weak: float, strong: float, duration: float) -> void:
	for d in Input.get_connected_joypads():
		Input.start_joy_vibration(d, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), duration)

## Aracın garaj kaydı (yoksa varsayılan; başlangıç aracı hep sahipli)
## 7.5: 40 aracın tamamı ilk açılışta ve eski kayıtlarda kullanılabilir olsun.
## Eski kayıt dosyalarında da sahiplikleri bir defaya mahsus günceller.
func unlock_all_cars() -> void:
	var changed := false
	for car_data in CarCatalog.CARS:
		var id := str(car_data.get("id", ""))
		if id.is_empty():
			continue
		var cfg := car_cfg(id)
		if not bool(cfg.get("owned", false)):
			cfg["owned"] = true
			changed = true
	if not owns(car_id):
		car_id = CarCatalog.CARS[0]["id"]
		changed = true
	if changed:
		save_data()

func car_cfg(id: String = "") -> Dictionary:
	if id == "":
		id = car_id
	if not garage.has(id):
		var car := CarCatalog.by_id(id)
		garage[id] = {"owned": id == CarCatalog.CARS[0]["id"], "paint": int(car.get("paint", CarCatalog.index_of(id))) % PAINTS.size(), "rim": 0,
			"wing": int(car["body"]["wing"]), "neon": 0, "motor": 0, "nitro": 0, "lastik": 0}
	return garage[id]

## 4.4: eski araç kimlikleri yeni lüks filoya taşınır (sahiplik ve en yüksek parça seviyeleri korunur)
func _migrate_fleet() -> void:
	var olds: Array = []
	for k in garage.keys():
		if CarCatalog.LEGACY.has(k):
			olds.append(k)
	for k in olds:
		var old: Dictionary = garage[k] if garage[k] is Dictionary else {}
		var nid: String = CarCatalog.LEGACY[k]
		var cfg := car_cfg(nid)
		if bool(old.get("owned", false)):
			cfg["owned"] = true
		for part in ["motor", "nitro", "lastik"]:
			cfg[part] = maxi(int(cfg.get(part, 0)), int(old.get(part, 0)))
		garage.erase(k)
	if CarCatalog.LEGACY.has(car_id):
		car_id = CarCatalog.LEGACY[car_id]

func car() -> Dictionary:
	return CarCatalog.by_id(car_id)

func car_stats(id: String = "") -> Dictionary:
	if id == "":
		id = car_id
	return CarCatalog.final_stats(CarCatalog.by_id(id), car_cfg(id))

func owns(id: String) -> bool:
	return bool(car_cfg(id).get("owned", false))

func buy_car(id: String) -> bool:
	var c := CarCatalog.by_id(id)
	if owns(id) or money < int(c["price"]):
		return false
	money -= int(c["price"])
	car_cfg(id)["owned"] = true
	car_id = id
	save_data()
	return true

func select_car(id: String) -> void:
	if owns(id):
		car_id = id
		save_data()

func upgrade_price(part: String, id: String = "") -> int:
	var lvl := int(car_cfg(id).get(part, 0))
	return int(CarCatalog.UPGRADES[part]["price"]) * (lvl + 1)

func buy_upgrade(part: String, id: String = "") -> bool:
	var cfg := car_cfg(id)
	var lvl := int(cfg.get(part, 0))
	var price := upgrade_price(part, id)
	if lvl >= CarCatalog.MAX_LEVEL or money < price:
		return false
	money -= price
	cfg[part] = lvl + 1
	save_data()
	return true

## Görsel seçenekler (ücretsiz): paint / rim / wing / neon döngüsü
func cycle_style(key: String, id: String = "") -> void:
	var n: int = {"paint": PAINTS.size(), "rim": CarCatalog.RIMS.size(), "wing": CarCatalog.WINGS.size(), "neon": CarCatalog.NEONS.size(), "livery": CarCatalog.LIVERIES.size(), "lcolor": CarCatalog.LIVERY_COLORS.size()}[key]
	var cfg := car_cfg(id)
	cfg[key] = (int(cfg.get(key, 0)) + 1) % n
	save_data()

func style_for(id: String = "") -> Dictionary:
	var cfg := car_cfg(id)
	return {"paint": PAINTS[int(cfg["paint"]) % PAINTS.size()]["color"], "rim": CarCatalog.RIMS[int(cfg["rim"]) % CarCatalog.RIMS.size()]["color"],
		"wing": int(cfg["wing"]), "neon": CarCatalog.NEONS[int(cfg["neon"]) % CarCatalog.NEONS.size()]["color"],
		"livery": int(cfg.get("livery", 0)) % CarCatalog.LIVERIES.size(), "lcolor": CarCatalog.LIVERY_COLORS[int(cfg.get("lcolor", 0)) % CarCatalog.LIVERY_COLORS.size()]["color"]}

## Yarış ödülü: sıraya ve tur sayısına göre
func race_reward(position: int, total: int) -> int:
	var base := [3000, 1800, 1100, 700, 500, 400]
	var r := int(base[clampi(position - 1, 0, base.size() - 1)] * (0.6 + 0.4 * race_laps() / 3.0 * (1.0 if total > 1 else 0.3)))
	money += r
	save_data()
	return r

func paint_color() -> Color:
	return style_for()["paint"]

func paint_name() -> String:
	return PAINTS[int(car_cfg()["paint"]) % PAINTS.size()]["name"]

func next_paint() -> void:
	cycle_style("paint")

func quality_name() -> String:
	return ["DÜŞÜK", "ORTA", "YÜKSEK", "ULTRA", "MAKSİMUM"][clampi(quality, 0, 4)]

func weather_name() -> String:
	return WEATHER_NAMES[clampi(weather, 0, 2)]

func cycle_weather() -> void:
	weather = (weather + 1) % 3
	save_data()

func control_name() -> String:
	return ["DİREKSİYON", "JİROSKOP", "OYUN KOLU"][clampi(control, 0, 2)]

## Ekran direksiyonu / jiroskop / oyun kolu (kol her modda da çalışır)
func set_control(value: int) -> void:
	control = clampi(value, CONTROL_WHEEL, CONTROL_PAD)
	_touch_override = false
	if control != CONTROL_PAD:
		_set_pad(false)
	save_data()

func cycle_control() -> void:
	set_control((control + 1) % 3)

## The wheel remains usable if a selected gamepad disconnects or the user touches the screen.
func effective_control() -> int:
	if control == CONTROL_PAD and (_touch_override or Input.get_connected_joypads().is_empty()):
		return CONTROL_WHEEL
	return control

func sens_name() -> String:
	return ["DÜŞÜK", "ORTA", "YÜKSEK"][clampi(steer_sens, 0, 2)]

func cycle_sens() -> void:
	steer_sens = (steer_sens + 1) % 3
	save_data()

func ai_name() -> String:
	return ["KOLAY", "NORMAL", "ZOR"][clampi(ai_level, 0, 2)]

func cycle_ai() -> void:
	ai_level = (ai_level + 1) % 3
	save_data()

func ai_skill_offset() -> float:
	return [-0.06, 0.0, 0.04][clampi(ai_level, 0, 2)]

func dead_name() -> String:
	return ["KÜÇÜK", "ORTA", "BÜYÜK"][clampi(pad_dead, 0, 2)]

func cycle_dead() -> void:
	pad_dead = (pad_dead + 1) % 3
	apply_deadzone()
	save_data()

## Analog direksiyon ve tetiklerin ölü bölgesi
func apply_deadzone() -> void:
	var dz: float = PAD_DEADS[clampi(pad_dead, 0, 2)]
	for a in ["steer_left", "steer_right", "throttle", "brake"]:
		if InputMap.has_action(a):
			InputMap.action_set_deadzone(a, dz)

func assist_name() -> String:
	return ["KAPALI", "ORTA", "YÜKSEK"][clampi(assist, 0, 2)]

func kayma_name() -> String:
	return ["AZ", "ORTA", "ÇOK"][clampi(kayma, 0, 2)]

func toggle_cizgi() -> void:
	ideal_cizgi = not ideal_cizgi
	save_data()

func cycle_direksiyon() -> void:
	direksiyon = (direksiyon + 1) % DIREKSIYONLAR.size()
	save_data()

func toggle_ayna() -> void:
	ayna = not ayna
	save_data()

func cycle_kayma() -> void:
	kayma = (kayma + 1) % 3
	save_data()

func cycle_assist() -> void:
	assist = (assist + 2) % 3
	save_data()

func steer_scale() -> float:
	return STEER_SENS[clampi(steer_sens, 0, 2)]

## Dokunmatik kontroller gizli mi: OYUN KOLU seçiliyse ya da son girdi koldan geldiyse
func touch_hidden() -> bool:
	# 5.6.0 (sahip: "kol bağlı değil, hani gaz, direksiyon"): OYUN KOLU seçili kalsa da kol bağlı değilse ekran kontrolleri görünür
	return pad_active or (control == CONTROL_PAD and not _touch_override and Input.get_connected_joypads().size() > 0)

## Telefonun sağa/sola yatırılma açısı (radyan; sağ taraf aşağı = +). Godot yerçekimini ekran yönüne göre verir:
## x ekranın sağı, aşağıyı gösteren vektör. Yerçekimi sensörü yoksa ivmeölçer.
func tilt_roll() -> float:
	var g := Input.get_gravity()
	if g.length() < 1.0:
		g = Input.get_accelerometer()
	if g.length() < 1.0:
		return 0.0
	return asin(clampf(g.x / g.length(), -1.0, 1.0)) * (-1.0 if tilt_invert else 1.0)

## Yarış başında telefonun o anki duruşu düz kabul edilir.
func calibrate_tilt() -> void:
	_tilt_zero = tilt_roll()
	_tilt_smooth = 0.0

## Jiroskop direksiyonu -1..1: 30° yatırma tam dönüş, küçük titremeler ölü bölgede.
func tilt_steer(delta: float) -> float:
	var a := tilt_roll() - _tilt_zero
	# 40° tam dönüş, %8 ölü bölge, titremeye karşı yumuşatma (sahip: "jiroskop çok kötü")
	var v := clampf(a / deg_to_rad(40.0), -1.0, 1.0)
	if absf(v) < 0.08:
		v = 0.0
	else:
		v = signf(v) * (absf(v) - 0.08) / 0.92
	_tilt_smooth = lerpf(_tilt_smooth, v, clampf(delta * 7.0, 0.0, 1.0))
	return _tilt_smooth

## Ekran kartının adından başlangıç kalitesi: güçlü telefon YÜKSEK, orta sınıf ORTA, zayıf DÜŞÜK
static func _telefona_gore(kart: String, zayif: bool) -> int:
	if zayif:
		return 0
	var k := kart.to_lower()
	var n := 0
	var m := RegEx.create_from_string("(\\d{2,4})").search(k)
	if m:
		n = int(m.get_string(1))
	if k.contains("adreno"):
		return 2 if n >= 725 else (1 if n >= 640 else 0)
	if k.contains("immortalis"):
		return 2
	if k.contains("mali"):
		if k.contains("-t") or k.contains(" t"):
			return 0
		return 2 if n >= 715 else (1 if n in [76, 77, 78, 610, 615, 710] else 0)
	if k.contains("xclipse"):
		return 2 if n >= 940 else 1
	if k.contains("powervr") or k.contains("maleoon") or k.contains("img"):
		return 1 if k.contains("maleoon") else 0
	return DEFAULT_QUALITY

func cycle_quality() -> void:
	kalite_secili = true
	quality = (quality + 1) % (2 if low_gpu else 5)
	save_data()

## Grafik kalitesini viewport'a uygular (MSAA, gölge, çözünürlük ölçeği).
## Zayıf grafik (sahip 2026-11-29 TCL Google TV videoları: oyun donuk, saniyede ~1 kare): Vulkan yoksa Godot OpenGL'e
## düşer; 4K TV'de tam çözünürlük + MSAA + gölge bu işlemciyi kilitler. O zaman sahne sabit, düşük bir çözünürlükte
## çizilip ekrana büyütülür, kenar yumuşatma ve pahalı gölgeler kapanır; ilk açılışta grafik DÜŞÜK seçilir.
var low_gpu := false

func apply_quality(vp: Viewport) -> void:
	if vp == null:
		return
	if low_gpu:
		# GLES/Compatibility: düşük iç çözünürlük, TV'ye ölçeklenmiş temiz görüntü.
		var safe_quality := clampi(quality, 0, 1)
		Engine.physics_ticks_per_second = 60
		Engine.max_physics_steps_per_frame = 4
		var win := vp.get_tree().root if vp.get_tree() else null
		if win:
			win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
			win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
			var sz: Vector2i = Vector2i(1024, 576) if safe_quality == 0 else Vector2i(1280, 720)
			win.content_scale_size = sz
			win.content_scale_factor = float(sz.y) / 1080.0
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		RenderingServer.directional_shadow_atlas_set_size(512, true)
		vp.positional_shadow_atlas_size = 0
		return
	match quality:
		0:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_scale = 0.75
		1:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.scaling_3d_scale = 0.9
		2:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.scaling_3d_scale = 1.0
		3:
			# ULTRA: ekran çözünürlüğünün %25 üstünde çizip küçültür (süper örnekleme)
			vp.msaa_3d = Viewport.MSAA_4X
			vp.scaling_3d_scale = 1.25
		_:
			# MAKSİMUM (sahip: "çözünürlük çok yüksek olsun"): 1,5 kat süper örnekleme, büyük gölge haritası
			vp.msaa_3d = Viewport.MSAA_8X
			vp.scaling_3d_scale = 1.5
	# Telefonda 1'in üstündeki 3D ölçek görüntüyü döndürüp bozuyor (sahip 2026-12-04: "maksimum grafikte görüntü
	# dönüyor"): Android'de ölçek en çok 1,0; ULTRA/MAKSİMUM kaliteyi MSAA + FXAA + büyük gölge haritası verir.
	if OS.has_feature("mobile"):
		vp.scaling_3d_scale = minf(vp.scaling_3d_scale, 1.0)
	var shadow := 4096 if quality >= 3 else 2048
	RenderingServer.directional_shadow_atlas_set_size(shadow, true)
	vp.positional_shadow_atlas_size = shadow
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if quality >= 2 else Viewport.SCREEN_SPACE_AA_DISABLED
	_dyn_max = vp.scaling_3d_scale
	_dyn_msaa = vp.msaa_3d
	_dyn_t = 0.0
	_dyn_frames = 0
	_dyn_good = 0

## 7.9: Telefonda otomatik akıcılık (sahip 2026-12-18 "sürekli geliştir"; hedef Samsung Galaxy A52s).
## Yarışta her 2 saniyede kare hızı ölçülür. 50'nin altına düşerse 3D çizim çözünürlüğü %10 azaltılır
## (en az %60). %60'ta hâlâ 45'in altındaysa kenar yumuşatma (MSAA) kapanır. Üst üste 2 ölçüm 58+ ise
## çözünürlük yavaşça kalite ayarının değerine geri çıkar. Arayüz yazıları hep tam çözünürlükte kalır.
var _dyn_max := 1.0
var _dyn_msaa := Viewport.MSAA_DISABLED
var _dyn_t := 0.0
var _dyn_frames := 0
var _dyn_good := 0
var _dyn_kotu := 0

func adaptive_enabled() -> bool:
	return (OS.has_feature("mobile") and not low_gpu) or OS.get_environment("FSPEED_DYNRES") == "1"

func adaptive_tick(vp: Viewport, delta: float) -> void:
	if vp == null or not adaptive_enabled():
		return
	_dyn_t += delta
	_dyn_frames += 1
	if _dyn_t < 2.0:
		return
	var fps := float(_dyn_frames) / _dyn_t
	_dyn_t = 0.0
	_dyn_frames = 0
	if fps < 50.0:
		_dyn_good = 0
		if vp.scaling_3d_scale > 0.61:
			vp.scaling_3d_scale = maxf(0.6, vp.scaling_3d_scale - 0.1)
		elif fps < 45.0 and vp.msaa_3d != Viewport.MSAA_DISABLED:
			vp.msaa_3d = Viewport.MSAA_DISABLED
		elif fps < 36.0 and quality > 0 and not kalite_secili:
			# 8.9: en düşük çözünürlükte de yetmiyor; sonraki yarış bir kademe hafif açılır
			_dyn_kotu += 1
			if _dyn_kotu >= 5:
				_dyn_kotu = 0
				quality -= 1
				kalite_secili = true
				save_data()
	elif fps >= 58.0:
		_dyn_good += 1
		if _dyn_good >= 2:
			_dyn_good = 0
			if vp.msaa_3d != _dyn_msaa and vp.scaling_3d_scale >= _dyn_max - 0.01:
				vp.msaa_3d = _dyn_msaa
			elif vp.scaling_3d_scale < _dyn_max - 0.01:
				vp.scaling_3d_scale = minf(_dyn_max, vp.scaling_3d_scale + 0.05)
	else:
		_dyn_good = 0

## 7.9: Kol bağlı değilken sert çarpışmada telefon kısa titrer (çarpmanın şiddetine göre 40-110 ms).
var _buzz_cd := 0.0

func crash_buzz(amount: float) -> void:
	if pad_active or not OS.has_feature("mobile"):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _buzz_cd:
		return
	_buzz_cd = now + 0.45
	var a := clampf(amount, 0.0, 1.0)
	Input.vibrate_handheld(int(40.0 + 70.0 * a), clampf(0.35 + 0.65 * a, 0.0, 1.0))

func record_lap(t: float) -> bool:
	if t <= 0.0:
		return false
	var tr := race_track()
	var b := best_for(tr)
	if b[0] <= 0.0 or t < b[0]:
		_set_best(tr, t, b[1])
		save_data()
		return true
	return false

func record_race(total: float, position: int) -> bool:
	races += 1
	if position == 1:
		wins += 1
	var record := false
	var tr := race_track()
	var b := best_for(tr)
	if position == 1 and (b[1] <= 0.0 or total < b[1]):
		_set_best(tr, b[0], total)
		record = true
	save_data()
	return record

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	paint_index = int(cfg.get_value("car", "paint", 0))
	# eski kayıtta (8.9 öncesi) kalite yazıyorsa oyuncunun seçimi sayılır
	kalite_secili = bool(cfg.get_value("settings", "kalite_secili", cfg.has_section_key("settings", "quality")))
	quality = clampi(int(cfg.get_value("settings", "quality", DEFAULT_QUALITY)), 0, 4)
	best_lap = float(cfg.get_value("records", "best_lap", 0.0))
	best_race = float(cfg.get_value("records", "best_race", 0.0))
	wins = int(cfg.get_value("records", "wins", 0))
	races = int(cfg.get_value("records", "races", 0))
	best_escape_heat = int(cfg.get_value("records", "best_escape_heat", 0))
	control = clampi(int(cfg.get_value("settings", "control", CONTROL_WHEEL)), CONTROL_WHEEL, CONTROL_PAD)
	if not bool(cfg.get_value("settings", "touch_back", false)):
		# 2.1.0: kol zorunluluğu kalktı; eski kayıtlar ekran direksiyonuna döner
		control = CONTROL_WHEEL
	assist = int(cfg.get_value("settings", "assist", 2))
	kayma = clampi(int(cfg.get_value("settings", "kayma", 1)), 0, 2)
	ayna = bool(cfg.get_value("settings", "ayna", true))
	direksiyon = clampi(int(cfg.get_value("settings", "direksiyon", 0)), 0, DIREKSIYONLAR.size() - 1)
	ideal_cizgi = bool(cfg.get_value("settings", "ideal_cizgi", false))
	tilt_invert = bool(cfg.get_value("settings", "tilt_invert", false))
	weather = int(cfg.get_value("settings", "weather", WEATHER_CLEAR))
	tod = int(cfg.get_value("settings", "tod", TOD_NIGHT))
	saat = clampi(int(cfg.get_value("settings", "saat", TOD_DAY)), 0, 2)
	track_id = clampi(int(cfg.get_value("settings", "track", 0)), 0, Track.LAYOUTS.size() - 1)
	var tb = cfg.get_value("records", "track_bests", {})
	track_bests = tb if tb is Dictionary else {}
	_tv_tuned = bool(cfg.get_value("settings", "tv_tuned", false))
	money = int(cfg.get_value("garage", "money", START_MONEY))
	if not bool(cfg.get_value("garage", "test_bonus", false)):
		money = maxi(money, START_MONEY)
	car_id = str(cfg.get_value("garage", "car", "meridian"))
	var g = cfg.get_value("garage", "cars", {})
	garage = g if g is Dictionary else {}
	_migrate_fleet()
	if not garage.has(car_id):
		# eski kayıt: tek rengi başlangıç aracına aktar
		car_cfg(car_id)["paint"] = paint_index
	if not owns(car_id):
		car_id = CarCatalog.CARS[0]["id"]
	steer_sens = int(cfg.get_value("settings", "steer_sens", 1))
	pad_dead = int(cfg.get_value("settings", "pad_dead", 1))
	ai_level = int(cfg.get_value("settings", "ai_level", 1))
	gearbox = int(cfg.get_value("settings", "gearbox", GEARBOX_AUTO))
	camera_mode = int(cfg.get_value("settings", "camera", 0))
	if not bool(cfg.get_value("settings", "cam_chase", false)):
		# 3.9.2 (sahip: "oyunda araba yok, tuhaf şeyler var"): araç içi kamerada araba görünmüyordu → arkadan takip
		camera_mode = 0
	xp = int(cfg.get_value("driver", "xp", 0))
	prec_total = int(cfg.get_value("driver", "prec", 0))
	agg_total = int(cfg.get_value("driver", "agg", 0))
	var cs = cfg.get_value("driver", "career", {})
	career_stars = cs if cs is Dictionary else {}
	top_kmh = float(cfg.get_value("stats", "top_kmh", 0.0))
	total_km = float(cfg.get_value("stats", "total_km", 0.0))
	elim_wins = int(cfg.get_value("stats", "elim_wins", 0))
	ghost_beats = int(cfg.get_value("stats", "ghost_beats", 0))
	near_misses = int(cfg.get_value("stats", "near_misses", 0))
	escapes = int(cfg.get_value("stats", "escapes", 0))
	photos = int(cfg.get_value("stats", "photos", 0))
	music_vol = int(cfg.get_value("settings", "music", 2))
	daily_date = str(cfg.get_value("daily", "date", ""))
	var dl = cfg.get_value("daily", "tasks", [])
	daily = dl if dl is Array else []
	day_drift = int(cfg.get_value("daily", "drift", 0))
	day_radar = float(cfg.get_value("daily", "radar", 0.0))
	day_elim_best = int(cfg.get_value("daily", "elim", 99))
	for pair in [["drift_best", "drift"], ["radar_best", "radar"], ["achievements", "achievements"]]:
		var v = cfg.get_value("stats", pair[1], {})
		set(pair[0], v if v is Dictionary else {})

func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("car", "paint", paint_index)
	cfg.set_value("settings", "quality", quality)
	cfg.set_value("settings", "kalite_secili", kalite_secili)
	cfg.set_value("settings", "control", control)
	cfg.set_value("settings", "touch_back", true)
	cfg.set_value("settings", "cam_chase", true)
	cfg.set_value("settings", "assist", assist)
	cfg.set_value("settings", "kayma", kayma)
	cfg.set_value("settings", "ayna", ayna)
	cfg.set_value("settings", "direksiyon", direksiyon)
	cfg.set_value("settings", "ideal_cizgi", ideal_cizgi)
	cfg.set_value("settings", "tilt_invert", tilt_invert)
	cfg.set_value("settings", "weather", weather)
	cfg.set_value("settings", "tod", tod)
	cfg.set_value("settings", "saat", saat)
	cfg.set_value("settings", "track", track_id)
	cfg.set_value("records", "track_bests", track_bests)
	cfg.set_value("settings", "tv_tuned", _tv_tuned)
	cfg.set_value("garage", "money", money)
	cfg.set_value("garage", "test_bonus", true)
	cfg.set_value("garage", "car", car_id)
	cfg.set_value("garage", "cars", garage)
	cfg.set_value("settings", "steer_sens", steer_sens)
	cfg.set_value("settings", "pad_dead", pad_dead)
	cfg.set_value("settings", "ai_level", ai_level)
	cfg.set_value("settings", "gearbox", gearbox)
	cfg.set_value("settings", "camera", camera_mode)
	cfg.set_value("driver", "xp", xp)
	cfg.set_value("driver", "prec", prec_total)
	cfg.set_value("driver", "agg", agg_total)
	cfg.set_value("driver", "career", career_stars)
	cfg.set_value("stats", "top_kmh", top_kmh)
	cfg.set_value("stats", "total_km", total_km)
	cfg.set_value("stats", "elim_wins", elim_wins)
	cfg.set_value("stats", "ghost_beats", ghost_beats)
	cfg.set_value("stats", "near_misses", near_misses)
	cfg.set_value("stats", "drift", drift_best)
	cfg.set_value("stats", "radar", radar_best)
	cfg.set_value("stats", "achievements", achievements)
	cfg.set_value("stats", "escapes", escapes)
	cfg.set_value("stats", "photos", photos)
	cfg.set_value("settings", "music", music_vol)
	cfg.set_value("daily", "date", daily_date)
	cfg.set_value("daily", "tasks", daily)
	cfg.set_value("daily", "drift", day_drift)
	cfg.set_value("daily", "radar", day_radar)
	cfg.set_value("daily", "elim", day_elim_best)
	cfg.set_value("records", "best_lap", best_lap)
	cfg.set_value("records", "best_race", best_race)
	cfg.set_value("records", "wins", wins)
	cfg.set_value("records", "races", races)
	cfg.set_value("records", "best_escape_heat", best_escape_heat)
	cfg.save(SAVE_PATH)

static func format_money(v: int) -> String:
	var t := str(absi(v))
	var out := ""
	while t.length() > 3:
		out = "." + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return ("-" if v < 0 else "") + t + out

static func format_time(t: float) -> String:
	if t <= 0.0:
		return "--:--.--"
	var m := int(t / 60.0)
	var s := fmod(t, 60.0)
	return "%d:%05.2f" % [m, s]

func _setup_input() -> void:
	# 8.0 kol düzeni (sahip 2026-12-18): R1 gaz, R2 nitro, L1 fren, L2 el freni (fren ve el freni durunca geri vites),
	# Select/Back kamera, A onay, B el freni. Bazı Android kollar L2/R2'yi eksen değil tuş olarak gönderir:
	# Godot Android bunları 15 (L2) / 16 (R2) numaralı kol tuşu yapar → tetik ekseninin yanında onlar da bağlı
	_bind("throttle", [KEY_W, KEY_UP], [JOY_BUTTON_RIGHT_SHOULDER], -1)
	_bind("brake", [KEY_S, KEY_DOWN], [JOY_BUTTON_LEFT_SHOULDER], -1)
	_bind("steer_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], -1, JOY_AXIS_LEFT_X, -1.0)
	_bind("steer_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], -1, JOY_AXIS_LEFT_X, 1.0)
	_bind("nitro", [KEY_SHIFT, KEY_N], [16, JOY_BUTTON_X], JOY_AXIS_TRIGGER_RIGHT)
	_bind("handbrake", [KEY_SPACE], [JOY_BUTTON_B, 15], JOY_AXIS_TRIGGER_LEFT)
	_bind("reset_car", [KEY_R], [JOY_BUTTON_Y], -1)
	_bind("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], -1)
	_bind("camera", [KEY_C], [JOY_BUTTON_BACK], -1)
	# Manuel vites: D-pad yukarı / aşağı (sahip 2026-12-04: Shift tarzı)
	_bind("shift_up", [KEY_E], [JOY_BUTTON_DPAD_UP], -1)
	_bind("shift_down", [KEY_Q], [JOY_BUTTON_DPAD_DOWN], -1)
	_bind_extra_axis("throttle", JOY_AXIS_RIGHT_Y, -1.0)
	_bind_extra_axis("brake", JOY_AXIS_RIGHT_Y, 1.0)
	_bind_extra_axis("steer_left", JOY_AXIS_RIGHT_X, -1.0)
	_bind_extra_axis("steer_right", JOY_AXIS_RIGHT_X, 1.0)
	# Menüde çalışan her yön/onay girdisi yarışta da çalışsın: ui_* eylemlerinin kol olaylarını kopyala
	# Menü gezinmesi: Godot varsayılanı yalnız kol 0'ı dinler ve ui_accept'te A yoktu (sahip: "A onay olarak oyunu
	# başlatmıyor") → tüm kollar (device -1): A onay, B geri, Y seç, D-pad ve sol analog yön
	_ui_pad("ui_accept", [JOY_BUTTON_A], -1, 0.0)
	_ui_pad("ui_cancel", [JOY_BUTTON_B], -1, 0.0)
	_ui_pad("ui_select", [JOY_BUTTON_Y], -1, 0.0)
	_ui_pad("ui_left", [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_ui_pad("ui_right", [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_ui_pad("ui_up", [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_ui_pad("ui_down", [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	for pair in [["ui_left", "steer_left"], ["ui_right", "steer_right"]]:
		for e in InputMap.action_get_events(pair[0]):
			if e is InputEventKey and (e as InputEventKey).keycode == KEY_SPACE:
				continue
			if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
				continue  # D-pad ▲▼ manuel vites için
			if not InputMap.action_has_event(pair[1], e):
				InputMap.action_add_event(pair[1], e)

func _ui_pad(action: String, buttons: Array, axis: int, dir: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.5)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.device = -1
		jb.button_index = b
		if not InputMap.action_has_event(action, jb):
			InputMap.action_add_event(action, jb)
	if axis >= 0:
		var ja := InputEventJoypadMotion.new()
		ja.device = -1
		ja.axis = axis
		ja.axis_value = dir
		if not InputMap.action_has_event(action, ja):
			InputMap.action_add_event(action, ja)

func _bind(action: String, keys: Array, buttons: Array, trigger_axis: int, stick_axis: int = -1, stick_dir: float = 0.0) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.2)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
		# Android: bazı Bluetooth kollar tuş olayı gönderir ve physical_keycode boş gelir (sahip 2026-12-11 telefonda
		# "menüde çalışıyor, yarışta çalışmıyor": menünün ui_* eylemleri keycode ile eşleşiyordu) → keycode ile de eşle
		var ek := InputEventKey.new()
		ek.keycode = k
		InputMap.action_add_event(action, ek)
	# device = -1: HER kol (sahip 2026-11-29 TCL Google TV'de "kol çalışmıyor": TV kumandası 0 numaralı cihaz olunca
	# Bluetooth kol başka numara alıyor, yalnız 0'a bağlı tuşlar onu duymuyordu)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.device = -1
		jb.button_index = b
		InputMap.action_add_event(action, jb)
	if trigger_axis >= 0:
		var ja := InputEventJoypadMotion.new()
		ja.device = -1
		ja.axis = trigger_axis
		ja.axis_value = 1.0
		InputMap.action_add_event(action, ja)
	if stick_axis >= 0:
		var js := InputEventJoypadMotion.new()
		js.device = -1
		js.axis = stick_axis
		js.axis_value = stick_dir
		InputMap.action_add_event(action, js)

## Ek kol eşlemesi: tetiği olmayan/farklı kollar için sağ analog yukarı = gaz, aşağı = fren; sağ analog yatay = direksiyon
func _bind_extra_axis(action: String, axis: int, dir: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = -1
	e.axis = axis
	e.axis_value = dir
	InputMap.action_add_event(action, e)

var _fonts := {}

## Sistem fontu (Android'de Roboto); başlıklar için kalın + italik.
func ui_font(weight: int = 800, italic: bool = false) -> Font:
	var key := "%d_%s" % [weight, italic]
	if _fonts.has(key):
		return _fonts[key]
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Roboto", "Noto Sans", "DejaVu Sans", "sans-serif"])
	f.font_weight = weight
	f.font_italic = italic
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.oversampling = 1.0
	_fonts[key] = f
	return f
