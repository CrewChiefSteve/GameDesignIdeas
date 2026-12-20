class_name Cups
extends RefCounted
## Cup offers, opponents and the win-chance estimate shown before entry.

const OPP_NAMES := [
	"Grub", "Brick", "Dash", "Knuckle", "Slick", "Tank", "Whisk", "Gravel", "Zip", "Bruise",
	"Flint", "Thud", "Streak", "Mauler", "Glide", "Rumble", "Bolt", "Crag", "Nettle", "Hob",
]


static func default_stance(event: String) -> String:
	return "even" if event == "sprint" else "balanced"


static func stances(event: String) -> Dictionary:
	return RaceSim.STANCES if event == "sprint" else BrawlSim.STANCES


static func _opp_stance(opp: Dictionary, event: String) -> String:
	match opp["temperament"]:
		"bold", "hothead":
			return "front" if event == "sprint" else "aggressive"
		"timid":
			return "closer" if event == "sprint" else "evasive"
	return default_stance(event)


## Opponents are fixed by the seed, so the odds shown match the cup you enter.
static func opponent(tier: int, event: String, heat: int, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, tier, event, heat])
	var base: float = Data.TIERS[tier]["base"] * Data.HEAT_SCALE[heat]
	var keys: Array = Data.EVENTS[event]["keys"]
	var levels := {}
	for s in Data.STATS:
		levels[s] = base * (rng.randf_range(0.9, 1.1) if keys.has(s) else rng.randf_range(0.5, 0.8))
	var pool := []
	for id in Data.TRAITS:
		var t = Data.TRAITS[id]
		if t["kind"] == "good" and t["rarity"] <= 1 and t.has("mult"):
			pool.append(id)
	var traits := []
	while traits.size() < tier:
		var id = Monsters.pick(pool, rng)
		if not traits.has(id):
			traits.append(id)
	return {
		"name": Monsters.pick(OPP_NAMES, rng),
		"family": Monsters.pick(Data.FAMILIES.keys(), rng),
		"temperament": Monsters.pick(Data.TEMPERAMENTS.keys(), rng),
		"levels": levels,
		"traits": traits,
		"palette": rng.randi_range(0, Data.PALETTES.size() - 1),
		"size": rng.randf_range(0.85, 1.15),
		"stage": "adult",
		"dominant": keys[0],
		"bond": 0.0,
	}


static func offer(mon: Dictionary, event: String) -> Array:
	var out := []
	for heat in Data.HEATS:
		out.append(opponent(mon["tier"], event, heat, mon["cup_seed"]))
	return out


## Builds a ready-to-step sim for one heat.
static func make_sim(event: String, mon: Dictionary, opp: Dictionary, ctx: Dictionary, stance: String, seed_value: int, step := 0.1):
	var a := Monsters.combatant(mon, stance, ctx)
	var b := Monsters.combatant(opp, _opp_stance(opp, event))
	if event == "sprint":
		var race := RaceSim.new()
		race.setup(a, b, seed_value, step)
		return race
	var brawl := BrawlSim.new()
	brawl.setup(a, b, seed_value)
	return brawl


static func heat_ctx(tier: int, heat: int, jelly := false) -> Dictionary:
	return {"final_heat": heat == Data.HEATS - 1, "lethal": Data.TIERS[tier]["lethal"], "jelly": jelly}


## Win chance against one opponent, by running the sim n times with auto-cheers.
static func win_rate(event: String, mon: Dictionary, opp: Dictionary, ctx: Dictionary, n: int, seed_value: int) -> float:
	var a := Monsters.combatant(mon, default_stance(event), ctx)
	var b := Monsters.combatant(opp, _opp_stance(opp, event))
	var wins := 0
	for k in n:
		var s := hash([seed_value, k])
		var w := RaceSim.run(a, b, s) if event == "sprint" else BrawlSim.run(a, b, s)
		if w == 0:
			wins += 1
	return float(wins) / float(n)


## Estimated chance to win each heat and the whole cup (the product of the heats).
static func estimate(mon: Dictionary, event: String, n := 120) -> Dictionary:
	var heats := []
	var cup := 1.0
	var opps := offer(mon, event)
	for heat in Data.HEATS:
		var p := win_rate(event, mon, opps[heat], heat_ctx(mon["tier"], heat), n, hash([mon["cup_seed"], heat]))
		heats.append(p)
		cup *= p
	return {"cup": cup, "heats": heats}
