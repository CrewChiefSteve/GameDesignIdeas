class_name RaceSim
extends RefCounted
## Head-to-head Sprint Race. Pure logic: step() it for playback, or run() for a result.
## Side 0 is the player's monster and is the only side that gets cheers.

const LENGTH := 100.0
const PACE := 4.5  # units per second when evenly matched, so a race lasts about 22 s
const BOOST := 1.12
const BOOST_TIME := 2.0
const STANCES := {"front": "Front-run", "even": "Even pace", "closer": "Strong finish"}

var rng := RandomNumberGenerator.new()
var c: Array = []
var dt := 0.1
var t := 0.0
var pos := [0.0, 0.0]
var forms := [[], []]
var boost := [0.0, 0.0]
var cheers := [0, 0]
var cheers_used := 0
var wind := [false, false]
var norm := 1.0
var leader := -1
var finished := false
var winner := -1
var auto := false


func setup(a: Dictionary, b: Dictionary, seed_value: int, step := 0.1) -> void:
	rng.seed = seed_value
	c = [a, b]
	dt = step
	for i in 2:
		forms[i] = []
		# One form roll per third of the race, so the lead can change hands.
		for k in 3:
			forms[i].append(exp(rng.randfn(0.0, Data.RACE_FORM_SD * sqrt(3.0))))
	cheers = [Data.CHEERS + (1 if a["traits"].has("crowd_favorite") else 0), 0]
	norm = (_rating(0, 0.0) + _rating(1, 0.0)) / 2.0


static func cheer_chance(who: Dictionary) -> float:
	var p: float = 0.4 + 0.55 * float(who["bond"]) / 100.0
	if who["temperament"] == "hothead":
		p -= 0.15
	return p


## Speed counts most early, Stamina late. The stance shifts that balance.
func _rating(i: int, phase: float) -> float:
	var stats: Dictionary = c[i]["stats"]
	var late := phase >= 0.6
	var w := 0.5 if late else 0.85
	match c[i]["stance"]:
		"front":
			w += 0.1
		"closer":
			w -= 0.15
	var stamina: float = stats["stamina"]
	if late and c[i]["traits"].has("iron_lungs"):
		stamina *= 1.15
	return pow(stats["speed"], w) * pow(stamina, 1.0 - w)


func _speed(i: int) -> float:
	var who: Dictionary = c[i]
	var phase: float = clampf(pos[i] / LENGTH, 0.0, 0.999)
	var behind: bool = pos[i] < pos[1 - i]
	var v := PACE * sqrt(_rating(i, phase) / norm) * float(forms[i][int(phase * 3.0)])
	var jitter := 0.04
	match who["temperament"]:
		"bold":
			v *= 1.04 if phase < 0.33 else (0.97 if phase > 0.66 else 1.0)
		"timid":
			v *= 0.97 if phase < 0.33 else (1.04 if phase > 0.66 else 1.0)
		"lazy":
			if pos[i] - pos[1 - i] > 4.0:
				v *= 0.97
		"hothead":
			jitter = 0.08
		"diligent":
			jitter = 0.02
	v *= 1.0 + rng.randf_range(-jitter, jitter)
	if phase > 0.66:
		if who["traits"].has("photo_finish"):
			v *= 1.1
		if behind and who["traits"].has("cowardly"):
			v *= 0.95
	if wind[i]:
		v *= 1.06
	if boost[i] > 0.0:
		v *= BOOST
	return v


func cheer(i: int) -> Dictionary:
	if finished or cheers[i] <= 0 or boost[i] > 0.0:
		return {}
	cheers[i] -= 1
	cheers_used += 1
	var ok := rng.randf() < cheer_chance(c[i])
	if ok:
		boost[i] = BOOST_TIME
	return {"type": "cheer", "ok": ok, "who": i}


func step() -> Array:
	var events := []
	if finished:
		return events
	if auto and pos[0] / LENGTH >= 0.25 + 0.2 * cheers_used:
		var ev := cheer(0)
		if not ev.is_empty():
			events.append(ev)
	var v := [_speed(0), _speed(1)]
	for i in 2:
		if not wind[i] and c[i]["traits"].has("second_wind") and pos[i] > 75.0 and pos[i] < pos[1 - i]:
			wind[i] = true
			events.append({"type": "wind", "who": i})
		pos[i] += v[i] * dt
		boost[i] = maxf(0.0, boost[i] - dt)
	t += dt
	if pos[0] >= LENGTH or pos[1] >= LENGTH:
		finished = true
		# Whoever crossed the line earlier within this tick wins.
		var over0: float = (pos[0] - LENGTH) / v[0]
		var over1: float = (pos[1] - LENGTH) / v[1]
		if is_equal_approx(over0, over1):
			winner = rng.randi_range(0, 1)
		else:
			winner = 0 if over0 > over1 else 1
		events.append({"type": "finish", "who": winner, "gap": absf(over0 - over1)})
	else:
		var now := 0 if pos[0] >= pos[1] else 1
		if now != leader and absf(pos[0] - pos[1]) > 1.0:
			if leader != -1:
				events.append({"type": "lead", "who": now})
			leader = now
	return events


func describe(ev: Dictionary) -> String:
	var who: String = c[ev["who"]]["name"]
	match ev["type"]:
		"cheer":
			return "%s hears you and surges!" % who if ev["ok"] else "%s ignores the cheer." % who
		"wind":
			return "%s finds a second wind!" % who
		"lead":
			return "%s takes the lead." % who
		"finish":
			return "%s wins by %.1f s." % [who, ev["gap"]]
	return ""


static func run(a: Dictionary, b: Dictionary, seed_value: int) -> int:
	var sim := RaceSim.new()
	sim.setup(a, b, seed_value, 0.25)
	sim.auto = true
	while not sim.finished:
		sim.step()
	return sim.winner
