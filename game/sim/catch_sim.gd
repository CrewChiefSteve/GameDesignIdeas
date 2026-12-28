class_name CatchSim
extends RefCounted
## Jelly Catch (Daily Fair). Jellies and rotten ones fall for CATCH_SECONDS; the
## monster runs along the ground to be under the good ones. The field is 0..1
## wide and items fall from y 0 to y 1. Speed raises how fast the monster runs.
## Seeded and headless: step() for playback, run() for a bot's result.

const REACH := 0.085  # how far from the monster an item still lands on it
const STUN := 0.5

var rng := RandomNumberGenerator.new()
var x := 0.5
var run_speed := 0.5
var time := 0.0
var next_spawn := 0.6
var items: Array = []  # {x, y, kind, fall}: kind is "jelly", "gold" or "rotten"
var score := 0
var caught := 0
var stun := 0.0
var finished := false


func setup(mon: Dictionary, seed_value: int) -> void:
	rng.seed = seed_value
	run_speed = Data.CATCH_RUN_BASE * (1.0 + Data.CATCH_RUN_BONUS * float(mon["levels"]["speed"]) / 99.0)


func progress() -> float:
	return clampf(time / Data.CATCH_SECONDS, 0.0, 1.0)


func time_left() -> float:
	return maxf(0.0, Data.CATCH_SECONDS - time)


## 0 Bronze, 1 Silver, 2 Gold.
func result() -> int:
	return int(score >= Data.CATCH_SILVER) + int(score >= Data.CATCH_GOLD)


func _spawn() -> void:
	var p := progress()
	var roll := rng.randf()
	var kind := "jelly"
	if roll < 0.06:
		kind = "gold"
	elif roll < 0.06 + lerpf(0.2, 0.34, p):
		kind = "rotten"
	items.append({"x": rng.randf_range(0.05, 0.95), "y": 0.0, "kind": kind, "fall": lerpf(2.1, 1.45, p)})
	next_spawn = time + lerpf(0.85, 0.5, p) * rng.randf_range(0.8, 1.2)


## Advances by dt with the monster heading for target_x. Returns what happened:
## {type: "catch", kind, x, points} or {type: "splat", kind, x}.
func step(dt: float, target_x: float) -> Array:
	var events := []
	if finished:
		return events
	time += dt
	stun = maxf(0.0, stun - dt)
	if stun <= 0.0:
		x = clampf(move_toward(x, clampf(target_x, 0.0, 1.0), run_speed * dt), 0.0, 1.0)
	if time >= next_spawn and time < Data.CATCH_SECONDS:
		_spawn()
	for item in items:
		item["y"] += dt / float(item["fall"])
		if item["y"] < 1.0:
			continue
		if absf(item["x"] - x) <= REACH:
			var points := 1
			match item["kind"]:
				"gold":
					points = 3
				"rotten":
					points = -mini(2, score)
					stun = STUN
			score += points
			caught += int(item["kind"] != "rotten")
			events.append({"type": "catch", "kind": item["kind"], "x": item["x"], "points": points})
		else:
			events.append({"type": "splat", "kind": item["kind"], "x": item["x"]})
	items = items.filter(func(item): return item["y"] < 1.0)
	if time >= Data.CATCH_SECONDS and items.is_empty():
		finished = true
	return events


## Where a tidy player would head: under the good item that lands soonest and
## can still be reached, stepping out from under rotten ones about to land.
func bot_target() -> float:
	var best := x
	var soonest := INF
	for item in items:
		var eta: float = (1.0 - item["y"]) * float(item["fall"])
		if item["kind"] != "rotten" and eta < soonest and absf(item["x"] - x) - REACH * 0.6 <= run_speed * eta:
			soonest = eta
			best = item["x"]
	for item in items:
		var eta: float = (1.0 - item["y"]) * float(item["fall"])
		if item["kind"] == "rotten" and eta < 0.45 and absf(item["x"] - best) < REACH * 1.3 and eta < soonest:
			best = item["x"] + (REACH * 1.6 if x >= item["x"] else -REACH * 1.6)
	return best


## Plays a whole game for a bot. lag is its reaction delay in seconds and aim
## its random error; 0 and 0 is a perfect player.
static func run(mon: Dictionary, seed_value: int, lag := 0.0, aim := 0.0) -> CatchSim:
	var sim := CatchSim.new()
	sim.setup(mon, seed_value)
	var noise := RandomNumberGenerator.new()
	noise.seed = seed_value + 1
	var target := 0.5
	var think := 0.0
	while not sim.finished:
		think -= 1.0 / 30.0
		if think <= 0.0:
			target = sim.bot_target() + noise.randf_range(-aim, aim)
			think = lag
		sim.step(1.0 / 30.0, target)
	return sim
