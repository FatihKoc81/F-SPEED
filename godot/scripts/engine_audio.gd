class_name EngineAudio
extends AudioStreamPlayer
## Sentetik motor sesi: devire bağlı harmonikler + egzoz gürültüsü, lastik sürtünmesi ve rüzgâr. Dosya gerekmez.

var car: RaceCar
var _pb: AudioStreamGeneratorPlayback
var _phase := 0.0
var _phase2 := 0.0
var _screech_phase := 0.0
var _lp := 0.0
var _noise_lp := 0.0
var _rate := 22050.0

func _ready() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = _rate
	gen.buffer_length = 0.12
	stream = gen
	volume_db = -6.0
	bus = "Master"
	play()
	_pb = get_stream_playback() as AudioStreamGeneratorPlayback

func _process(_delta: float) -> void:
	if _pb == null or car == null:
		return
	var frames := _pb.get_frames_available()
	if frames <= 0:
		return
	var rpm := car.rpm
	# 4.4: araca özgü motor: silindir sayısı (ateşleme frekansı = devir/60 × silindir/2), perde, hırıltı; 0 = elektrik
	var eng: Dictionary = car.car_spec.get("body", {}).get("eng", {})
	var cyl := int(eng.get("cyl", 4))
	var pitch := float(eng.get("pitch", 1.0))
	var growl := float(eng.get("growl", 0.5))
	var electric := cyl == 0
	var f := rpm / 60.0 * (maxf(float(cyl), 4.0) / 2.0) * pitch * (0.5 if cyl >= 12 else 1.0)
	if electric:
		f = 180.0 + car.speed * 14.0 * pitch
	var thr := clampf(car.in_throttle, 0.0, 1.0)
	var screech := clampf(car.drift_amount * 1.2, 0.0, 1.0) if car._grounded() else 0.0
	var wind := clampf(car.speed / 80.0, 0.0, 1.0)
	var amp := 0.22 + thr * 0.16
	var inc := f / _rate
	var inc2 := f * 0.5 / _rate
	var sinc := (1500.0 + car.speed * 6.0) / _rate
	var buf := PackedVector2Array()
	buf.resize(frames)
	for i in frames:
		_phase = fmod(_phase + inc, 1.0)
		_phase2 = fmod(_phase2 + inc2, 1.0)
		_screech_phase = fmod(_screech_phase + sinc, 1.0)
		var saw := _phase * 2.0 - 1.0
		var pulse := 1.0 if _phase < 0.3 else -0.4
		var sub := sin(_phase2 * TAU)
		var raw := saw * 0.35 + pulse * 0.22 * thr * (0.45 + growl) + sub * (0.28 + growl * 0.55)
		# Ek harmonikler: yük altında daha zengin, "racing" karakteri
		var harm3 := sin(_phase * TAU * 3.0) * 0.18 * thr
		var harm5 := sin(_phase * TAU * 5.0) * 0.08 * thr * (0.3 + growl)
		raw += harm3 + harm5
		if cyl >= 12:
			raw = saw * 0.25 + sin(_phase * TAU * 2.0) * 0.32 + sub * (0.22 + growl * 0.35) + pulse * 0.1 * thr + harm3 * 0.6
		if electric:
			raw = sin(_phase * TAU) * 0.5 + sin(_phase * TAU * 2.5) * 0.15 + sin(_phase * TAU * 4.0) * 0.08 + sub * 0.12
		# Yük (throttle) artınca daha "boğuk" ve güçlü, rölantide daha temiz
		var load_factor := 0.65 + thr * 0.55
		_lp += (raw * load_factor - _lp) * clampf(0.1 + thr * 0.4, 0.0, 1.0)
		var n := randf() * 2.0 - 1.0
		_noise_lp += (n - _noise_lp) * 0.08
		var s := _lp * amp * (0.6 if electric else 1.0) + _noise_lp * (0.02 if electric else (0.06 + thr * 0.08) * (0.4 + rpm / 9000.0))
		s += sin(_screech_phase * TAU) * screech * 0.12 * (0.6 + n * 0.4)
		s += _noise_lp * wind * 0.35
		s = clampf(s, -1.0, 1.0)
		buf[i] = Vector2(s, s)
	_pb.push_buffer(buf)
