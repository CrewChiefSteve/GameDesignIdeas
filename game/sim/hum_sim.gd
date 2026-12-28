class_name HumSim
extends RefCounted
## Kazoo Choir (Daily Fair). The choir's note drifts up and down; the monster's
## own note rises while you hold and falls when you let go. Staying in tune
## scores and slowly refills its breath; being off-key drains it, and the song
## keeps speeding up until nobody could follow. The round ends when the breath
## runs out. The score is the seconds spent in tune. Stamina gives more breath.
## Seeded and headless: step() for playback, run() for a bot's result.

const BAND := 0.13  # how far from the choir's note still counts as in tune
const GLIDE := 0.7  # how fast the note climbs or falls, in ranges per second
const EASE := 0.12  # seconds for the note to change direction

var breath_max := 4.0
var breath := 4.0
var time := 0.0
var in_tune := 0.0
var pitch := 0.5
var drift := 0.0
var tuned := false
var finished := false
var _a := 0.0
var _b := 0.0


func setup(mon: Dictionary, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_a = rng.randf() * TAU
	_b = rng.randf() * TAU
	breath_max = Data.HUM_BREATH * (1.0 + Data.HUM_BONUS * float(mon["levels"]["stamina"]) / 99.0)
	breath = breath_max
	pitch = target_at(0.0)


## The choir's note (0 low .. 1 high) at a given time. The song speeds up.
func target_at(at: float) -> float:
	var beat := at * (1.0 + Data.HUM_RAMP * at)
	return clampf(0.5 + 0.3 * sin(_a + beat * 1.1) + 0.12 * sin(_b + beat * 2.3), 0.04, 0.96)


func score() -> int:
	return int(in_tune)


## 0 Bronze, 1 Silver, 2 Gold.
func result() -> int:
	return int(score() >= Data.HUM_SILVER) + int(score() >= Data.HUM_GOLD)


func step(dt: float, holding: bool) -> void:
	if finished:
		return
	time += dt
	drift = lerpf(drift, GLIDE if holding else -GLIDE, minf(1.0, dt / EASE))
	pitch = clampf(pitch + drift * dt, 0.0, 1.0)
	tuned = absf(pitch - target_at(time)) <= BAND
	if tuned:
		in_tune += dt
		breath = minf(breath_max, breath + Data.HUM_REFILL * dt)
	else:
		breath -= dt
	if breath <= 0.0 or time >= Data.HUM_MAX_SECONDS:
		breath = maxf(breath, 0.0)
		finished = true


## What a player with `lag` seconds of reaction would do right now.
func bot_hold(lag: float) -> bool:
	return target_at(time + 0.1 - lag) > pitch + drift * 0.1


## Plays a whole game for a bot that re-decides every `lag` seconds and
## misjudges the note by up to `aim`. 0 and 0 is a perfect player.
static func run(mon: Dictionary, seed_value: int, lag := 0.0, aim := 0.0) -> HumSim:
	var sim := HumSim.new()
	sim.setup(mon, seed_value)
	var noise := RandomNumberGenerator.new()
	noise.seed = seed_value + 1
	var dt := 1.0 / 30.0
	var holding := false
	var think := 0.0
	while not sim.finished:
		think -= dt
		if think <= 0.0:
			holding = sim.target_at(sim.time + 0.1) + noise.randf_range(-aim, aim) > sim.pitch + sim.drift * 0.1
			think = lag
		sim.step(dt, holding)
	return sim
