class_name SirenAudio
extends AudioStreamPlayer
## Sentetik polis sireni (dosya yok): iki tonlu yükselip alçalan uğultu; ses en yakın polisin uzaklığına göre.

var level := 0.0 # 0..1, yarış sahnesi ayarlar
var _pb: AudioStreamGeneratorPlayback
var _phase := 0.0
var _t := 0.0
var _rate := 22050.0

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = _rate
	gen.buffer_length = 0.15
	stream = gen
	volume_db = -9.0
	play()
	_pb = get_stream_playback() as AudioStreamGeneratorPlayback

func _process(_delta: float) -> void:
	if _pb == null:
		return
	var frames := _pb.get_frames_available()
	if frames <= 0:
		return
	var buf := PackedVector2Array()
	buf.resize(frames)
	for i in frames:
		_t += 1.0 / _rate
		var sweep := 0.5 + 0.5 * sin(_t * TAU * 0.45)
		var f := 620.0 + sweep * 680.0
		_phase = fmod(_phase + f / _rate, 1.0)
		var tri := 1.0 - 4.0 * absf(_phase - 0.5)
		var s := tri * 0.35 * level
		buf[i] = Vector2(s, s)
	_pb.push_buffer(buf)

func _exit_tree() -> void:
	stop()
	_pb = null
	stream = null
