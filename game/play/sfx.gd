extends Node
## Autoload "Sfx": every sound in the greybox, synthesised at startup so the
## project still ships no assets. One-shots go through a small pool of players;
## the two kazoo voices are loops whose pitch is steered every frame.
## It also owns the mute button, which sits in the top right corner over every
## screen and is remembered between runs.

const RATE := 22050
const VOICES := 8
const SETTINGS := "user://settings.cfg"

var sounds := {}
var pool: Array = []
var next := 0
var loops := {}
var muted := false
var mute_btn: Button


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
	_add_mute_button()


func set_muted(on: bool) -> void:
	muted = on
	AudioServer.set_bus_mute(0, on)
	mute_btn.queue_redraw()


func _add_mute_button() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		muted = cfg.get_value("sound", "muted", false)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	mute_btn = Button.new()
	mute_btn.flat = true
	mute_btn.focus_mode = Control.FOCUS_NONE
	mute_btn.size = Vector2(42, 42)
	mute_btn.tooltip_text = "Sound on/off"
	mute_btn.draw.connect(_draw_mute)
	mute_btn.pressed.connect(func():
		set_muted(not muted)
		var out := ConfigFile.new()
		out.set_value("sound", "muted", muted)
		out.save(SETTINGS))
	layer.add_child(mute_btn)
	get_viewport().size_changed.connect(_place_mute)
	_place_mute()
	set_muted(muted)


func _place_mute() -> void:
	var width := maxf(540.0, get_viewport().get_visible_rect().size.x)
	mute_btn.position = Vector2(width - 46.0, 4.0)


## A speaker, with sound waves when on and a red cross when muted.
func _draw_mute() -> void:
	var b := mute_btn
	var ink := Color(1, 1, 1, 0.45 if muted else 0.9)
	b.draw_circle(Vector2(21, 21), 19.0, Color(0, 0, 0, 0.35))
	b.draw_colored_polygon(PackedVector2Array([Vector2(9, 17), Vector2(14, 17), Vector2(21, 11), Vector2(21, 31), Vector2(14, 25), Vector2(9, 25)]), ink)
	if muted:
		var red := Color(1.0, 0.4, 0.35)
		b.draw_line(Vector2(25, 16), Vector2(35, 26), red, 2.5, true)
		b.draw_line(Vector2(35, 16), Vector2(25, 26), red, 2.5, true)
	else:
		b.draw_arc(Vector2(21, 21), 6.0, -0.8, 0.8, 8, ink, 2.0, true)
		b.draw_arc(Vector2(21, 21), 11.0, -0.8, 0.8, 10, ink, 2.0, true)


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
