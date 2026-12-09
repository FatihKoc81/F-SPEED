class_name DriftScore
extends Node
## Drift yarışması puanı (3.1.0): kayarken puan akar (kayma × hız), kesintisiz drift çarpanı büyütür (×1..×5).
## Drift bitince 0,8 sn sonra kombo bankaya geçer; duvara/araca çarpmak komboyu siler.

signal combo_banked(points: int, mult: int)
signal combo_lost()

const BANK_DELAY := 0.8
const MULT_STEP := 1.6   # bu kadar saniye kesintisiz drift = +1 çarpan
const MAX_MULT := 5

var car: RaceCar
var score := 0
var combo := 0.0
var mult := 1
var best_combo := 0
var _chain := 0.0
var _idle := 0.0
var _wall_prev := 0.0

func bind(p: RaceCar) -> void:
	car = p

func tick(delta: float) -> void:
	if car == null:
		return
	var hit := car.wall_time > 0.15 or car.car_touch_time > 0.15
	if hit and combo > 0.0:
		combo = 0.0
		mult = 1
		_chain = 0.0
		combo_lost.emit()
		return
	if car.drifting and car.speed > 11.0:
		_idle = 0.0
		_chain += delta
		mult = mini(1 + int(_chain / MULT_STEP), MAX_MULT)
		combo += car.drift_amount * car.speed * delta * 6.0 * mult
	elif combo > 0.0:
		_idle += delta
		if _idle >= BANK_DELAY:
			bank()

func bank() -> void:
	if combo <= 0.0:
		return
	var pts := int(combo)
	score += pts
	best_combo = maxi(best_combo, pts)
	combo_banked.emit(pts, mult)
	combo = 0.0
	mult = 1
	_chain = 0.0
	_idle = 0.0
