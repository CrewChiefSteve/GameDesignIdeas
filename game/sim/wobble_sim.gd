class_name WobbleSim
extends RefCounted
## Egg Wobble (Daily Fair). An egg sits on the monster's head and tips further
## the more it leans; gusts knock it about. The player shuffles the monster
## under the egg to keep it up. tilt runs -1..1 and the egg drops at either end.
## Each egg gets harder to hold the longer it stays up, so every egg drops in
## the end. You get WOBBLE_EGGS eggs and the score is the total seconds they
## spent balanced. Agility calms the wobble and the gusts.
## Seeded and headless: step() for playback, run() for a bot's result.

const PUSH := 9.0  # how hard a full lean rights the egg
const DAMP := 1.2
const RESET := 1.0  # pause while the next egg is set down

var rng := RandomNumberGenerator.new()
var calm := 1.0  # 1 at 0 Agility, down to 1 - WOBBLE_CALM at 99
var time := 0.0
var balanced := 0.0
var age := 0.0  # seconds the current egg has been up
var tilt := 0.0
var spin := 0.0
var eggs_left := 0
var pause := 0.0
var next_gust := 1.2
var finished := false


func setup(mon: Dictionary, seed_value: int) -> void:
	rng.seed = seed_value
	calm = 1.0 - Data.WOBBLE_CALM * float(mon["levels"]["agility"]) / 99.0
	eggs_left = Data.WOBBLE_EGGS
	tilt = rng.randf_range(-0.08, 0.08)


func score() -> int:
	return int(balanced)


## 0 Bronze, 1 Silver, 2 Gold.
func result() -> int:
	return int(score() >= Data.WOBBLE_SILVER) + int(score() >= Data.WOBBLE_GOLD)


## Advances by dt with the monster leaning `lean` (-1 left .. 1 right); leaning
## toward the side the egg is tipping rights it. Returns what happened:
## {type: "gust", dir} or {type: "drop", dir}.
func step(dt: float, lean: float) -> Array:
	var events := []
	if finished:
		return events
	time += dt
	if pause > 0.0:
		pause -= dt
	else:
		age += dt
		if time >= next_gust:
			var dir := 1.0 if rng.randf() < 0.5 else -1.0
			spin += dir * (0.5 + Data.WOBBLE_GUST_RAMP * age) * calm
			next_gust = time + rng.randf_range(0.8, 1.6)
			events.append({"type": "gust", "dir": dir})
		spin += ((2.5 + Data.WOBBLE_TIP_RAMP * age) * calm * tilt - PUSH * clampf(lean, -1.0, 1.0)) * dt
		spin *= exp(-DAMP * dt)
		tilt += spin * dt
		balanced += dt
		if absf(tilt) >= 1.0:
			events.append({"type": "drop", "dir": signf(tilt)})
			eggs_left -= 1
			tilt = 0.0
			spin = 0.0
			age = 0.0
			pause = RESET
			next_gust = time + RESET + 1.0
	if eggs_left <= 0:
		finished = true
	return events


## Plays a whole game for a bot that leans against the tilt it saw `lag`
## seconds ago, with random error `aim`. 0 and 0 is a perfect player.
static func run(mon: Dictionary, seed_value: int, lag := 0.0, aim := 0.0) -> WobbleSim:
	var sim := WobbleSim.new()
	sim.setup(mon, seed_value)
	var noise := RandomNumberGenerator.new()
	noise.seed = seed_value + 1
	var seen := []
	var dt := 1.0 / 30.0
	while not sim.finished:
		seen.append([sim.tilt, sim.spin])
		var past: Array = seen[maxi(0, seen.size() - 1 - int(lag / dt))]
		sim.step(dt, clampf(2.0 * past[0] + 0.5 * past[1] + noise.randf_range(-aim, aim), -1.0, 1.0))
	return sim
