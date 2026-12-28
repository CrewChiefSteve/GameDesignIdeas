class_name ShoveSim
extends RefCounted
## Boulder Shove (Daily Fair). The monster shoves a boulder up a ramp in time
## with a beat that keeps speeding up. A tap on the beat shoves; a tap off it
## slips and the boulder slides back; all the while it rolls back on its own,
## faster the higher it is. The score is the highest point reached, in metres.
## Power makes every shove go further.
## Seeded and headless: step() and tap() for playback, run() for a bot's result.

const PERFECT := 0.07  # seconds either side of the beat
const GOOD := 0.15
const LEAD_IN := 1.6  # quiet time before the first beat

var beats: Array = []  # beat times, in seconds
var judged: Array = []  # per beat: already shoved or slipped on
var passed := 0  # beats whose window has closed
var shove := 1.0  # metres for a perfect shove
var time := 0.0
var height := 0.0
var peak := 0.0
var streak := 0
var finished := false


func setup(mon: Dictionary, _seed_value: int) -> void:
	shove = Data.SHOVE_BASE * (1.0 + Data.SHOVE_BONUS * float(mon["levels"]["power"]) / 99.0)
	var at := LEAD_IN
	while at < LEAD_IN + Data.SHOVE_SECONDS:
		beats.append(at)
		judged.append(false)
		at += lerpf(0.85, 0.5, (at - LEAD_IN) / Data.SHOVE_SECONDS)


func score() -> int:
	return int(peak)


## 0 Bronze, 1 Silver, 2 Gold.
func result() -> int:
	return int(score() >= Data.SHOVE_SILVER) + int(score() >= Data.SHOVE_GOLD)


func time_left() -> float:
	return maxf(0.0, beats[-1] + GOOD - time)


## The next beat that can still be hit, or -1.
func next_beat() -> int:
	return passed if passed < beats.size() else -1


## 1 just after a beat, falling to 0 as the next one lands: drives the closing ring.
func beat_gap() -> float:
	var i := next_beat()
	if i < 0:
		return 0.0
	var before: float = beats[i - 1] if i > 0 else 0.0
	return clampf((beats[i] - time) / (beats[i] - before), 0.0, 1.0)


## Advances by dt. Returns {type: "skip"} for each beat that went by untouched.
func step(dt: float) -> Array:
	var events := []
	if finished:
		return events
	time += dt
	height = maxf(0.0, height - (Data.SHOVE_ROLL + Data.SHOVE_STEEP * height) * dt)
	while passed < beats.size() and time > beats[passed] + GOOD:
		if not judged[passed]:
			streak = 0
			events.append({"type": "skip"})
		passed += 1
	if passed >= beats.size():
		finished = true
	return events


## A tap now. Returns {type: "perfect" | "good" | "slip", gain}.
func tap() -> Dictionary:
	if finished:
		return {}
	var best := -1
	for i in range(maxi(0, passed - 1), mini(beats.size(), passed + 2)):
		if best < 0 or absf(beats[i] - time) < absf(beats[best] - time):
			best = i
	var off: float = absf(beats[best] - time)
	if judged[best] or off > GOOD:
		streak = 0
		var lost := minf(height, Data.SHOVE_SLIP)
		height -= lost
		return {"type": "slip", "gain": -lost}
	judged[best] = true
	streak += 1
	var gain := shove * (1.0 if off <= PERFECT else 0.6)
	height += gain
	peak = maxf(peak, height)
	return {"type": "perfect" if off <= PERFECT else "good", "gain": gain}


## Plays a whole game for a bot whose taps land `error` seconds off the beat
## (standard deviation) and who sleeps through a share of beats.
static func run(mon: Dictionary, seed_value: int, error := 0.0, skip := 0.0) -> ShoveSim:
	var sim := ShoveSim.new()
	sim.setup(mon, seed_value)
	var noise := RandomNumberGenerator.new()
	noise.seed = seed_value
	var plan := []
	for b in sim.beats:
		if noise.randf() >= skip:
			plan.append(b + noise.randfn(0.0, error))
	var dt := 1.0 / 60.0
	while not sim.finished:
		sim.step(dt)
		while not plan.is_empty() and plan[0] <= sim.time:
			plan.pop_front()
			sim.tap()
	return sim
