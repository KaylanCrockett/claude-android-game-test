extends Node
## Every sound is made here from sine waves, so there are no audio files.

const RATE := 22050
const SCALE := [0, 3, 5, 7, 10, 12, 15, 17, 19, 22, 24]
var on := true
var _players: Array = []
var _cache := {}

func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = -9
		add_child(p)
		_players.append(p)

func _tone(freq: float, length: float, soft: bool) -> AudioStreamWAV:
	var key := "%d_%d_%s" % [int(freq), int(length * 100), soft]
	if _cache.has(key): return _cache[key]
	var n := int(RATE * length)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.008) * exp(-t * (7.0 if soft else 5.0) / length)
		var v := sin(TAU * freq * t) * 0.7 + sin(TAU * freq * 2.0 * t) * 0.2 * exp(-t * 9.0) + sin(TAU * freq * 3.01 * t) * 0.1 * exp(-t * 14.0)
		bytes.encode_s16(i * 2, int(clampf(v * env, -1, 1) * 20000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	_cache[key] = w
	return w

func note(step: int, length := 0.7, soft := false) -> void:
	if not on: return
	var s: int = SCALE[posmod(step, SCALE.size())]
	for p in _players:
		if not p.playing:
			p.stream = _tone(220.0 * pow(2.0, s / 12.0), length, soft)
			p.play()
			return
