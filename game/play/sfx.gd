extends Node
## Autoload "Sfx": every sound in the greybox, synthesised at startup so the
## project still ships no assets. One-shots go through a small pool of players;
## the two kazoo voices are loops whose pitch is steered every frame.

const RATE := 22050
const VOICES := 8

var sounds := {}
var pool: Array = []
var next := 0
var loops := {}


func _ready() -> void:
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	# name: notes as [start Hz, end Hz, seconds], then wave, volume, noise share.
	sounds = {
		"go": _make([[660, 660, 0.09], [990, 990, 0.16]], "square", 0.35),
		"dig": _make([[150, 60, 0.16]], "sine", 0.7, 0.6),
		"trinket": _make([[880, 880, 0.08], [1320, 1320, 0.22]], "sine", 0.5),
		"dud": _make([[260, 150, 0.2]], "square", 0.3),
		"catch": _make([[520, 900, 0.09]], "sine", 0.5),
		"gold": _make([[1050, 1050, 0.06], [1320, 1320, 0.06], [1760, 1760, 0.2]], "sine", 0.45),
		"yuck": _make([[300, 110, 0.32]], "saw", 0.4, 0.15),
		"splat": _make([[200, 90, 0.1]], "sine", 0.3, 0.8),
		"gust": _make([[500, 900, 0.35]], "sine", 0.3, 1.0),
		"drop": _make([[900, 220, 0.3], [120, 60, 0.14]], "sine", 0.45, 0.15),
		"tick": _make([[1200, 1200, 0.03]], "square", 0.22),
		"perfect": _make([[140, 70, 0.07], [1320, 1320, 0.16]], "sine", 0.6),
		"good": _make([[140, 70, 0.1]], "sine", 0.6, 0.1),
		"slip": _make([[420, 120, 0.25]], "saw", 0.35, 0.5),
		"bronze": _make([[392, 392, 0.14], [330, 330, 0.3]], "square", 0.3),
		"silver": _make([[523, 523, 0.11], [659, 659, 0.11], [784, 784, 0.32]], "square", 0.3),
		"gold_result": _make([[523, 523, 0.1], [659, 659, 0.1], [784, 784, 0.1], [1047, 1047, 0.14], [784, 784, 0.08], [1047, 1047, 0.4]], "square", 0.3),
	}
	# Loops hold a whole number of cycles so they repeat without a click.
	_loop("kazoo", "kazoo", 0.5)
	_loop("choir", "sine", 0.16)


func play(sound: String, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = pool[next]
	next = (next + 1) % VOICES
	p.stream = sounds[sound]
	p.pitch_scale = pitch
	p.play()


## The jingle for a fair result: 0 Bronze, 1 Silver, 2 Gold.
func result(tier: int) -> void:
	play(["bronze", "silver", "gold_result"][tier])


## Starts or steers a looping voice ("kazoo" or "choir"). note is 0 low .. 1
## high and spans an octave and a half.
func hum(voice: String, note: float, loud := 1.0) -> void:
	var p: AudioStreamPlayer = loops[voice]
	p.pitch_scale = pow(2.0, clampf(note, 0.0, 1.0) * 1.5)
	p.volume_db = linear_to_db(clampf(loud, 0.001, 1.0))
	if not p.playing:
		p.play()


func hush() -> void:
	for voice in loops:
		loops[voice].stop()


func _wave(shape: String, phase: float) -> float:
	var x := fposmod(phase, 1.0)
	match shape:
		"square":
			return 1.0 if x < 0.5 else -1.0
		"saw":
			return 2.0 * x - 1.0
		"kazoo":
			# A nasal buzz: a narrow pulse plus a bit of saw.
			return (0.7 if x < 0.22 else -0.25) + 0.3 * (2.0 * x - 1.0)
	return sin(x * TAU)


func _stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _make(notes: Array, shape: String, volume: float, noise := 0.0) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	for note in notes:
		var count := int(float(note[2]) * RATE)
		var phase := 0.0
		for i in count:
			var k := float(i) / count
			phase += lerpf(note[0], note[1], k) / RATE
			var v := _wave(shape, phase) * (1.0 - noise) + randf_range(-1.0, 1.0) * noise
			# Quick attack, then a fade, so notes don't click.
			samples.append(v * volume * minf(1.0, i / 60.0) * pow(1.0 - k, 1.5))
	return _stream(samples)


func _loop(voice: String, shape: String, volume: float) -> void:
	var cycle := 100  # samples per cycle: 220.5 Hz
	var samples := PackedFloat32Array()
	for i in cycle * 40:
		samples.append(_wave(shape, float(i) / cycle) * volume)
	var wav := _stream(samples)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = samples.size()
	var p := AudioStreamPlayer.new()
	p.stream = wav
	add_child(p)
	loops[voice] = p
