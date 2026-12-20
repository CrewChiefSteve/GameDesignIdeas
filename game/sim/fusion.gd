class_name Fusion
extends RefCounted
## Fusion v1 (GDD: Fusion). Uses up both parents and produces one egg.
## Not in the greybox: Codex recipes, hybrid bodies, the Habitat Totem.

const UP_CHANCE := 0.05
const MAX_CATALYSTS := 2
const PALETTE_MUTATION := 0.1
const TEMPER_COMPAT := {
	"bold|hothead": 1, "clever|diligent": 1, "bold|timid": -1, "clever|hothead": -1, "diligent|lazy": -2,
}


static func eligible(state: Dictionary) -> Array:
	var out := []
	for m in state["monsters"]:
		if m["status"] == "active" or m["status"] == "retired":
			out.append(m)
	return out


static func compat(a: Dictionary, b: Dictionary) -> int:
	var score := 0
	if a["family"] == b["family"]:
		score += 1
	if a["temperament"] == b["temperament"]:
		score += 1
	else:
		var pair := [a["temperament"], b["temperament"]]
		pair.sort()
		score += TEMPER_COMPAT.get("%s|%s" % pair, 0)
	return clampi(score, -2, 2)


static func stability(a: Dictionary, b: Dictionary, catalysts: int) -> int:
	var gen: int = maxi(a["generation"], b["generation"])
	return clampi(70 + 5 * compat(a, b) + 10 * catalysts - 5 * gen, 30, 95)


static func _family_bonus(a: Dictionary, b: Dictionary) -> int:
	# +1 per 3 total levels of difference, capped at +30. Positive favours a.
	var diff := Monsters.total_levels(a) - Monsters.total_levels(b)
	return int(signf(diff)) * mini(30, int(absf(diff) / 3.0))


## Chance the egg takes a's family. Exact: counts every pair of 0-100 rolls, ties rerolled.
static func family_odds(a: Dictionary, b: Dictionary) -> float:
	if a["family"] == b["family"]:
		return 1.0
	var bonus := _family_bonus(a, b)
	var wins := 0
	var ties := 0
	for ra in 101:
		for rb in 101:
			if ra + bonus > rb:
				wins += 1
			elif ra + bonus == rb:
				ties += 1
	return float(wins) / float(101 * 101 - ties)


static func lineage(a: Dictionary, b: Dictionary) -> float:
	return 0.25 * (a["wins"] + a["lineage"] + b["wins"] + b["lineage"])


static func _unique_traits(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = a["traits"].duplicate()
	for id in b["traits"]:
		if not out.has(id):
			out.append(id)
	return out


## The ranges shown on the confirm screen. Never hide these odds.
static func preview(a: Dictionary, b: Dictionary, catalysts: int) -> Dictionary:
	var grades := {}
	for s in Data.STATS:
		grades[s] = [mini(a["grades"][s], b["grades"][s]), maxi(a["grades"][s], b["grades"][s])]
	var traits := []
	for id in _unique_traits(a, b):
		traits.append([id, Data.TRAIT_INHERIT[Data.TRAITS[id]["rarity"]]])
	return {
		"stability": stability(a, b, catalysts),
		"family_a": family_odds(a, b),
		"grades": grades,
		"up_chance": UP_CHANCE * (1 + catalysts),
		"traits": traits,
		"lineage": lineage(a, b),
		"generation": maxi(a["generation"], b["generation"]) + 1,
	}


static func fuse(state: Dictionary, a: Dictionary, b: Dictionary, catalysts: int, rng: RandomNumberGenerator) -> Dictionary:
	catalysts = clampi(catalysts, 0, mini(MAX_CATALYSTS, state["embers"]))
	var stable := rng.randi_range(1, 100) <= stability(a, b, catalysts)

	# Family: opposed 0-100 rolls, the better-trained parent gets the bonus.
	var family: String = a["family"]
	if a["family"] != b["family"]:
		var bonus := _family_bonus(a, b)
		while true:
			var ra := rng.randi_range(0, 100) + bonus
			var rb := rng.randi_range(0, 100)
			if ra != rb:
				family = a["family"] if ra > rb else b["family"]
				break
	var cap: int = Data.FAMILIES[family]["cap"]

	var grades := {}
	for s in Data.STATS:
		var hi: int = maxi(a["grades"][s], b["grades"][s])
		var lo: int = mini(a["grades"][s], b["grades"][s])
		var g := hi if rng.randf() < 0.6 else lo
		if rng.randf() < UP_CHANCE * (1 + catalysts):
			g = hi + 1
		grades[s] = clampi(g, 0, cap)

	var traits := []
	for id in _unique_traits(a, b):
		if rng.randf() < Data.TRAIT_INHERIT[Data.TRAITS[id]["rarity"]]:
			traits.append(id)
	traits.sort_custom(func(x, y): return Data.TRAITS[x]["rarity"] > Data.TRAITS[y]["rarity"])
	if not stable:
		var flaws := []
		for id in Data.TRAITS:
			if Data.TRAITS[id]["kind"] == "flawed" and not traits.has(id):
				flaws.append(id)
		if not flaws.is_empty():
			traits.insert(0, Monsters.pick(flaws, rng))
	traits = traits.slice(0, 4)
	var slots := clampi(maxi(traits.size(), 2 + int(rng.randf() < 0.35) + int(rng.randf() < 0.1)), 2, 4)

	var palette: int = a["palette"] if rng.randf() < 0.5 else b["palette"]
	if rng.randf() < PALETTE_MUTATION * (1 + catalysts):
		palette = rng.randi_range(0, Data.PALETTES.size() - 1)

	var egg := Monsters.new_egg("fusion", family)
	egg["lineage"] = lineage(a, b)
	egg["generation"] = maxi(a["generation"], b["generation"]) + 1
	egg["stable"] = stable
	egg["blueprint"] = {
		"grades": grades,
		"traits": traits,
		"slots": slots,
		"temperament": a["temperament"] if rng.randf() < 0.5 else b["temperament"],
		"palette": palette,
		"size": clampf((a["size"] + b["size"]) / 2.0 + rng.randf_range(-0.05, 0.05), 0.85, 1.15),
	}

	state["embers"] -= catalysts
	for parent in [a, b]:
		Career.release_coach(state, parent["id"])
		state["monsters"].erase(parent)
	state["eggs"].append(egg)
	return egg
