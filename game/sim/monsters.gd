class_name Monsters
extends RefCounted
## Monster and egg data. Monsters are plain Dictionaries so they save as-is.

static func new_state() -> Dictionary:
	return {
		"version": 1,
		"day": 1,
		"coins": 100,
		"food": 5,
		"embers": 0,
		"jelly": 0,
		"renown": 0.0,
		"next_id": 1,
		"eggs_since_rare": 0,
		"echo_trait": "",
		"starter_done": false,
		"first_id": -1,
		"monsters": [],
		"eggs": [],
		"grove": [],
		"cup": {},
	}


static func weighted(weights: Array, rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for w in weights:
		total += w
	var roll := rng.randf() * total
	for i in weights.size():
		roll -= weights[i]
		if roll < 0.0:
			return i
	return weights.size() - 1


static func pick(arr: Array, rng: RandomNumberGenerator):
	return arr[rng.randi_range(0, arr.size() - 1)]


static func roll_grades(family: String, rng: RandomNumberGenerator) -> Dictionary:
	var fam = Data.FAMILIES[family]
	var out := {}
	for s in Data.STATS:
		var g := weighted(Data.GRADE_WEIGHTS, rng)
		if s == fam["strong"]:
			g += 2
		elif s == fam["secondary"]:
			g += 1
		elif s == fam["weak"]:
			g -= 1
		if family == "heapling":
			g = maxi(g, 1)
		out[s] = clampi(g, 0, fam["cap"])
	return out


static func traits_of_rarity(rarity: int, exclude: Array) -> Array:
	var out := []
	for id in Data.TRAITS:
		var t = Data.TRAITS[id]
		if t["rarity"] == rarity and t["kind"] != "flawed" and not exclude.has(id):
			out.append(id)
	return out


static func rarest(traits: Array) -> int:
	var best := -1
	for id in traits:
		if Data.TRAITS[id]["kind"] != "flawed":
			best = maxi(best, Data.TRAITS[id]["rarity"])
	return best


## Rolls one new trait. Renown and lineage raise the rare, epic and mythic odds.
## rare_mult scales those odds: 0 for a runt egg, 2 for a prize egg.
static func roll_trait(renown: float, lineage: float, exclude: Array, rng: RandomNumberGenerator, min_rarity := 0, rare_mult := 1.0) -> String:
	var p_mythic := Renown.odds("mythic", renown, lineage) * rare_mult
	var p_epic := Renown.odds("epic", renown, lineage) * rare_mult
	var p_rare := Renown.odds("rare", renown, lineage) * rare_mult
	var roll := rng.randf()
	var rarity := 0
	if roll < p_mythic:
		rarity = 4
	elif roll < p_mythic + p_epic:
		rarity = 3
	elif roll < p_mythic + p_epic + p_rare:
		rarity = 2
	elif roll < p_mythic + p_epic + p_rare + Data.UNCOMMON_CHANCE:
		rarity = 1
	rarity = maxi(rarity, min_rarity)
	while rarity >= 0:
		var pool := traits_of_rarity(rarity, exclude)
		if not pool.is_empty():
			return pick(pool, rng)
		rarity -= 1
	return ""


## A plain egg. Fusion eggs carry a "blueprint" that fixes most of the result.
## kind is "" (ordinary), "runt" (grades capped at C, no rare traits) or
## "prize" (one grade of B or better, double rare-trait odds).
static func new_egg(source: String, family := "", kind := "") -> Dictionary:
	return {"source": source, "family": family, "lineage": 0.0, "generation": 0, "kind": kind}


static func hatch(state: Dictionary, egg: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var bp: Dictionary = egg.get("blueprint", {})
	var family: String = egg.get("family", "")
	if family == "":
		family = pick(Data.FAMILIES.keys(), rng)
	var lineage: float = egg.get("lineage", 0.0)
	var renown: float = state["renown"]
	var kind: String = egg.get("kind", "")
	var rare_mult := 1.0
	if kind == "runt":
		rare_mult = 0.0
	elif kind == "prize":
		rare_mult = Data.PRIZE_RARE_MULT

	var traits: Array = bp.get("traits", []).duplicate()
	var inherited := traits.size()
	var slots: int = bp.get("slots", 2 + int(rng.randf() < 0.35) + int(rng.randf() < 0.1))
	var echo: String = state["echo_trait"]
	if echo != "" and not traits.has(echo) and traits.size() < 4:
		traits.append(echo)
		inherited += 1
		state["echo_trait"] = ""
	while traits.size() < slots:
		var t := roll_trait(renown, lineage, traits, rng, 0, rare_mult)
		if t == "":
			break
		traits.append(t)

	# Bad-luck protection: a Rare-or-better trait at least every PITY_EGGS eggs.
	# Runt eggs sit outside it: they never roll rare and don't use up the pity.
	if kind == "runt":
		pass
	elif rarest(traits) >= 2:
		state["eggs_since_rare"] = 0
	else:
		state["eggs_since_rare"] += 1
		if state["eggs_since_rare"] >= Data.PITY_EGGS:
			var rare := roll_trait(renown, lineage, traits, rng, 2)
			if traits.size() > inherited:
				traits[traits.size() - 1] = rare
			else:
				traits.append(rare)
			state["eggs_since_rare"] = 0

	var levels := {}
	for s in Data.STATS:
		levels[s] = float(rng.randi_range(1, 4))

	var grades: Dictionary = bp.get("grades", {})
	if grades.is_empty():
		grades = roll_grades(family, rng)
		if kind == "runt":
			for s in Data.STATS:
				grades[s] = mini(grades[s], Data.RUNT_GRADE_CAP)
		elif kind == "prize":
			var lucky: String = pick(Data.STATS, rng)
			grades[lucky] = maxi(grades[lucky], mini(Data.PRIZE_GRADE_MIN, Data.FAMILIES[family]["cap"]))

	var mon := {
		"id": state["next_id"],
		"name": pick(Data.NAMES, rng),
		"family": family,
		"temperament": bp.get("temperament", pick(Data.TEMPERAMENTS.keys(), rng)),
		"grades": grades,
		"levels": levels,
		"traits": traits,
		"bond": 20.0,
		"palette": bp.get("palette", rng.randi_range(0, Data.PALETTES.size() - 1)),
		"size": bp.get("size", rng.randf_range(0.85, 1.15)),
		"stage": "hatchling",
		"dominant": "",
		"age": 0,
		"prime": rng.randi_range(Data.PRIME_MIN, Data.PRIME_MAX),
		"ap": Data.AP_PER_DAY,
		"fatigue": 0,
		"mood": 2,
		"fed_today": false,
		"injured_days": 0,
		"status": "active",
		"tier": 0,
		"highest_cup": -1,
		"wins": 0,
		"bronze_wins": 0,
		"lineage": lineage,
		"generation": egg.get("generation", 0),
		"cup_seed": rng.randi(),
		"coach": -1,
		"record": [],
	}
	state["next_id"] += 1
	return mon


static func by_id(state: Dictionary, id: int):
	for m in state["monsters"]:
		if m["id"] == id:
			return m
	return null


static func with_status(state: Dictionary, status: String) -> Array:
	var out := []
	for m in state["monsters"]:
		if m["status"] == status:
			out.append(m)
	return out


static func total_levels(mon: Dictionary) -> float:
	var total := 0.0
	for s in Data.STATS:
		total += mon["levels"][s]
	return total


static func best_stat(mon: Dictionary) -> String:
	var best := "speed"
	for s in Data.STATS:
		if mon["levels"][s] > mon["levels"][best]:
			best = s
	return best


static func has_trait(mon: Dictionary, id: String) -> bool:
	return mon["traits"].has(id)


## Stats as the sims see them: level + 5, then traits, mood, fatigue and context.
## ctx keys: final_heat, lethal, jelly.
static func effective(mon: Dictionary, ctx := {}) -> Dictionary:
	var all := 0.96 + 0.02 * float(mon.get("mood", 2))
	var fatigue: float = mon.get("fatigue", 0)
	if fatigue > 50.0:
		all *= 1.0 - (fatigue - 50.0) / 250.0
	if ctx.get("final_heat", false) and has_trait(mon, "clutch"):
		all *= 1.15
	if ctx.get("lethal", false) and has_trait(mon, "champions_heart"):
		all *= 1.1
	if ctx.get("jelly", false):
		all *= Data.JELLY_BONUS
	var pep: Dictionary = mon.get("pep", {})
	var out := {}
	for s in Data.STATS:
		var v: float = float(mon["levels"][s]) + 5.0
		if pep.get("stat", "") == s:
			v *= Data.PEP_BONUS
		for id in mon["traits"]:
			var mult: Dictionary = Data.TRAITS[id].get("mult", {})
			v *= mult.get(s, 1.0)
		out[s] = v * all
	return out


## What a sim needs to know about one side of a match.
static func combatant(mon: Dictionary, stance: String, ctx := {}) -> Dictionary:
	return {
		"name": mon["name"],
		"stats": effective(mon, ctx),
		"traits": mon["traits"],
		"temperament": mon["temperament"],
		"bond": mon.get("bond", 0.0),
		"stance": stance,
		"look": look(mon),
	}


static func look(mon: Dictionary) -> Dictionary:
	return {
		"family": mon["family"],
		"color": Data.PALETTES[mon["palette"]],
		"stage": mon.get("stage", "adult"),
		"dominant": mon.get("dominant", ""),
		"size": mon.get("size", 1.0),
		"temperament": mon["temperament"],
		"mood": mon.get("mood", 2),
		"marking": rarest(mon["traits"]),
	}


static func describe(mon: Dictionary) -> String:
	return "%s the %s %s" % [mon["name"], Data.TEMPERAMENTS[mon["temperament"]], Data.FAMILIES[mon["family"]]["name"]]
