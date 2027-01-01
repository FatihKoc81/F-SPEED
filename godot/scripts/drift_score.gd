class_name DriftScore
extends Node
## Yarış ve drift modunda ölçülen açı ve hız üzerinden puan. Süre çarpanı 1–5.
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
var duration := 0.0
var _idle := 0.0


func bind(p: RaceCar) -> void:
	car = p

func tick(delta: float) -> void:
	if car == null:
		return
	var hit := car.wall_time > 0.15 or car.car_touch_time > 0.15
	if hit:
		if combo <= 0.0:
			return
		combo = 0.0
		mult = 1
		duration = 0.0
		_idle = 0.0
		combo_lost.emit()
		return
	if car.drifting and car.speed > 11.0 and not car.frozen and not car.is_finished:
		_idle = 0.0
		duration += delta
		mult = mini(1 + int(duration / MULT_STEP), MAX_MULT)
		# Integrate measured angle over time, independent of physics step and frame rate.
		var degrees := absf(rad_to_deg(car.slip_angle))
		var line := smoothstep(7.0, 39.0, degrees) * (1.0 - smoothstep(53.0, 68.0, degrees))
		var pace := clampf(car.speed / 27.0, 0.55, 1.6)
		combo += (60.0 + 415.0 * line) * pace * delta * mult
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
	duration = 0.0
	_idle = 0.0
