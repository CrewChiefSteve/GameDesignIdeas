class_name BrawlSim
extends RefCounted
## 1v1 arena Brawl. Pure logic: each step() is one round in which both sides strike.
## Side 0 is the player's monster and is the only side that gets cheers.

const MAX_ROUNDS := 40
const STANCES := {"aggressive": "Aggressive", "balanced": "Balanced", "evasive": "Evasive"}

var rng := RandomNumberGenerator.new()
var c: Array = []
var hp := [0.0, 0.0]
var max_hp := [0.0, 0.0]
var form := [1.0, 1.0]
var cheers := [0, 0]
var primed := [false, false]
var wind := [false, false]
var round_no := 0
var finished := false
var winner := -1
var auto := false


func setup(a: Dictionary, b: Dictionary, seed_value: int) -> void:
	rng.seed = seed_value
	c = [a, b]
	for i in 2:
		max_hp[i] = 30.0 * sqrt(c[i]["stats"]["stamina"])
		hp[i] = max_hp[i]
		form[i] = exp(rng.randfn(0.0, Data.BRAWL_FORM_SD))
	cheers = [Data.CHEERS + (1 if a["traits"].has("crowd_favorite") else 0), 0]


func set_stance(i: int, stance: String) -> void:
	c[i]["stance"] = stance


## A cheer that lands primes the next strike: it can't miss and hits harder.
func cheer(i: int) -> Dictionary:
	if finished or cheers[i] <= 0 or primed[i]:
		return {}
	cheers[i] -= 1
	var ok := rng.randf() < RaceSim.cheer_chance(c[i])
	primed[i] = ok
	return {"type": "cheer", "ok": ok, "who": i}


func step() -> Array:
	var events := []
	if finished:
		return events
	round_no += 1
	if auto and round_no % 3 == 1:
		var ev := cheer(0)
		if not ev.is_empty():
			events.append(ev)
	var agi0: float = c[0]["stats"]["agility"] * rng.randf_range(0.8, 1.2)
	var agi1: float = c[1]["stats"]["agility"] * rng.randf_range(0.8, 1.2)
	var order := [0, 1] if agi0 >= agi1 else [1, 0]
	for atk in order:
		if not finished:
			events.append_array(_strike(atk))
	if not finished and round_no >= MAX_ROUNDS:
		finished = true
		winner = 0 if hp[0] / max_hp[0] >= hp[1] / max_hp[1] else 1
		events.append({"type": "timeout", "who": winner})
	return events


func _strike(atk: int) -> Array:
	var dfn := 1 - atk
	var a: Dictionary = c[atk]
	var d: Dictionary = c[dfn]
	var sa: Dictionary = a["stats"]
	var sd: Dictionary = d["stats"]

	if a["traits"].has("cowardly") and hp[atk] < 0.5 * max_hp[atk] and rng.randf() < 0.25:
		return [{"type": "hesitate", "who": atk}]

	var dodge: float = clampf(0.12 + 0.3 * (sd["agility"] - sa["agility"]) / (sd["agility"] + sa["agility"]), 0.03, 0.45)
	if d["stance"] == "evasive":
		dodge += 0.12
	if d["temperament"] == "timid":
		dodge += 0.05
	var dmg: float = 2.0 * sqrt(sa["power"]) * float(form[atk]) * rng.randf_range(0.75, 1.25)
	if primed[atk]:
		primed[atk] = false
		dodge = 0.0
		dmg *= 1.4
	if rng.randf() < dodge:
		return [{"type": "miss", "who": atk}]

	match a["stance"]:
		"aggressive":
			dmg *= 1.2
		"evasive":
			dmg *= 0.8
	if d["stance"] == "aggressive":
		dmg *= 1.15
	match a["temperament"]:
		"bold":
			dmg *= 1.1
		"timid":
			dmg *= 0.9
	if d["temperament"] == "bold":
		dmg *= 1.1
	if d["traits"].has("thick_hide"):
		dmg *= 0.88

	var crit := rng.randf() < (0.18 if a["temperament"] == "hothead" else 0.08)
	if crit:
		dmg *= 1.6
	# Wits: reading the opponent opens a counter.
	var read_chance: float = clampf(0.1 + 0.25 * (sa["wits"] - sd["wits"]) / (sa["wits"] + sd["wits"]), 0.02, 0.35)
	if a["temperament"] == "clever":
		read_chance *= 1.5
	var read := rng.randf() < read_chance
	if read:
		dmg *= 1.3

	hp[dfn] -= dmg
	var events := [{"type": "hit", "who": atk, "dmg": dmg, "crit": crit, "read": read}]
	if hp[dfn] > 0.0 and hp[dfn] < 0.2 * max_hp[dfn] and not wind[dfn] and d["traits"].has("second_wind"):
		wind[dfn] = true
		hp[dfn] += 0.3 * max_hp[dfn]
		events.append({"type": "wind", "who": dfn})
	if hp[dfn] <= 0.0:
		hp[dfn] = 0.0
		finished = true
		winner = atk
		events.append({"type": "ko", "who": atk})
	return events


func describe(ev: Dictionary) -> String:
	var who: String = c[ev["who"]]["name"]
	var other: String = c[1 - ev["who"]]["name"]
	match ev["type"]:
		"cheer":
			return "%s hears you and winds up!" % who if ev["ok"] else "%s ignores the cheer." % who
		"hesitate":
			return "%s loses its nerve and backs off." % who
		"miss":
			return "%s swings, %s dodges." % [who, other]
		"hit":
			var extra := ""
			if ev["crit"]:
				extra += " Critical!"
			if ev["read"]:
				extra += " Read it coming!"
			return "%s hits for %d.%s" % [who, int(round(ev["dmg"])), extra]
		"wind":
			return "%s finds a second wind!" % who
		"ko":
			return "%s wins the Brawl!" % who
		"timeout":
			return "Time! %s wins on stamina left." % who
	return ""


static func run(a: Dictionary, b: Dictionary, seed_value: int) -> int:
	var sim := BrawlSim.new()
	sim.setup(a, b, seed_value)
	sim.auto = true
	while not sim.finished:
		sim.step()
	return sim.winner
