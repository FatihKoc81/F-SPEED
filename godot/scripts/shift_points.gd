class_name ShiftPoints
extends Node
## SHIFT tarzı sürücü puanları (2.0.0). İki tür puan:
##  HASSAS  — temiz viraj, mükemmel viraj, temiz geçiş, temiz tur, liderlik, mükemmel vites
##  AGRESİF — draft, drift, sert geçiş, temas, yakın geçiş (trafik)
## Yarış sonunda toplam, sürücü XP'sine eklenir (GameState.add_points).

signal awarded(text: String, value: int, precision: bool)

const CORNER_IN := 44.0   # pist hedef hızı (m/s) bunun altındaysa viraj
const CORNER_OUT := 50.0

var player: RaceCar
var cars: Array = []       # yarışçılar
var others: Array = []     # trafik + polis (yakın geçiş)
var track: Track
var prec := 0
var agg := 0
var events := 0
var banked := false

var _in_corner := false
var _corner_dirty := false
var _corner_entry := 0.0
var _draft_time := 0.0
var _drift_score := 0.0
var _drift_gap := 0.0
var _lap_clean := true
var _rel := {}             # yarışçı -> +1 önde / -1 arkada
var _near := {}            # trafik -> önündeydi mi
var _touch_cool := 0.0
var _last_touch := -99.0
var _t := 0.0

func bind(p: RaceCar, racers: Array, rest: Array, tr: Track) -> void:
	player = p
	cars = racers
	others = rest
	track = tr
	player.gear_shifted.connect(_on_shift)
	player.lap_completed.connect(_on_lap)

func award(text: String, value: int, precision: bool) -> void:
	if value <= 0:
		return
	if precision:
		prec += value
	else:
		agg += value
	events += 1
	awarded.emit(text, value, precision)

func total() -> int:
	return prec + agg

## Yarış bitince bir kez XP'ye eklenir. Dönüş: [seviye artışı, ödül]
func bank() -> Array:
	if banked:
		return [0, 0]
	banked = true
	_flush()
	return GameState.add_points(prec, agg)

func _flush() -> void:
	if _draft_time >= 1.0:
		award("DRAFT", int(_draft_time * 40.0), false)
	_draft_time = 0.0
	if _drift_score >= 30.0:
		award("DRİFT", int(_drift_score), false)
	_drift_score = 0.0

func tick(delta: float, racing: bool) -> void:
	if player == null or not racing or player.is_finished:
		return
	_t += delta
	_touch_cool = maxf(0.0, _touch_cool - delta)
	if player.wall_time > 0.0:
		_corner_dirty = true
		_lap_clean = false
	if player.car_touch_time > 0.0:
		_last_touch = _t
		if _touch_cool <= 0.0 and player.speed > 10.0:
			_touch_cool = 1.5
			award("TEMAS", 25, false)
	# Draft
	if player.draft > 0.2:
		_draft_time += delta
	elif _draft_time > 0.0:
		if _draft_time >= 1.0:
			award("DRAFT", int(_draft_time * 40.0), false)
		_draft_time = 0.0
	# Drift
	if player.drifting:
		_drift_score += player.drift_amount * player.speed * delta * 2.0
		_drift_gap = 0.0
	elif _drift_score > 0.0:
		_drift_gap += delta
		if _drift_gap > 0.4:
			if _drift_score >= 30.0 and player.wall_time <= 0.0:
				award("DRİFT", int(_drift_score), false)
			_drift_score = 0.0
	_corners()
	_overtakes()
	_near_misses()

func _corners() -> void:
	if player.track_idx < 0:
		return
	var ts: float = track.target_speed[player.track_idx]
	if not _in_corner and ts < CORNER_IN:
		_in_corner = true
		_corner_dirty = player.wall_time > 0.0
		_corner_entry = ts
	elif _in_corner and ts > CORNER_OUT:
		_in_corner = false
		if not _corner_dirty and player.wrong_way_time <= 0.0:
			if player.speed >= _corner_entry * 0.92:
				award("MÜKEMMEL VİRAJ", 100, true)
			else:
				award("TEMİZ VİRAJ", 50, true)

func _overtakes() -> void:
	var pp := player.progress()
	for c in cars:
		if c == player or not is_instance_valid(c):
			continue
		var diff: float = pp - c.progress()
		var st := 0
		if diff > 2.0:
			st = 1
		elif diff < -2.0:
			st = -1
		if st == 0:
			continue
		var prev: int = _rel.get(c, st)
		_rel[c] = st
		if prev == -1 and st == 1 and player.global_position.distance_to(c.global_position) < 30.0:
			if _t - _last_touch > 2.0:
				award("TEMİZ GEÇİŞ", 150, true)
			else:
				award("SERT GEÇİŞ", 150, false)

func _near_misses() -> void:
	if player.speed < 25.0:
		return
	var b := player.global_transform.basis
	for o in others:
		if not is_instance_valid(o):
			continue
		var rel: Vector3 = o.global_position - player.global_position
		if rel.length_squared() > 400.0:
			_near.erase(o)
			continue
		var ahead := rel.dot(b.z) > 0.0
		var was: bool = _near.get(o, ahead)
		_near[o] = ahead
		if was and not ahead and absf(rel.dot(b.x)) < 3.2 and player.speed - o.speed > 10.0 and _t - _last_touch > 1.0:
			award("YAKIN GEÇİŞ", 75, false)
			GameState.near_misses += 1

func _on_shift(up: bool, perfect: bool) -> void:
	if up and perfect:
		award("MÜKEMMEL VİTES", 20, true)

func _on_lap(_car: RaceCar, _lt: float) -> void:
	if _lap_clean:
		award("TEMİZ TUR", 250, true)
	_lap_clean = true
	if cars.size() > 1:
		var lead := true
		for c in cars:
			if c != player and is_instance_valid(c) and c.progress() > player.progress():
				lead = false
		if lead:
			award("LİDERLİK", 100, true)
