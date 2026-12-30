class_name Career
extends RefCounted
## Cup results and the three career endings (GDD: Death, retirement and legacy).

const ECHO_CHANCE := 0.15  # TUNE: the GDD says "a small chance"


static func add_egg(state: Dictionary, egg: Dictionary) -> String:
	if state["eggs"].size() >= Data.NURSERY_SLOTS:
		state["coins"] += 40
		return "the nursery is full, so it was sold for 40 coins"
	state["eggs"].append(egg)
	return "it waits in the nursery"


static func owned(state: Dictionary) -> int:
	return Monsters.with_status(state, "active").size() + Monsters.with_status(state, "retired").size()


## True while the onboarding rule keeps this monster alive.
static func is_protected(state: Dictionary, mon: Dictionary) -> bool:
	return mon["id"] == state["first_id"] and owned(state) < Data.PROTECT_UNTIL_OWNED


static func can_enter(mon: Dictionary) -> bool:
	return mon["status"] == "active" and mon["injured_days"] == 0 and mon["ap"] >= 1


static func start_cup(state: Dictionary, mon: Dictionary, event: String) -> void:
	state["cup"] = {"mon": mon["id"], "event": event, "tier": mon["tier"], "heat": 0, "seed": mon["cup_seed"]}
	mon["ap"] = 0


static func cup_name(cup: Dictionary) -> String:
	return "%s %s" % [Data.TIERS[cup["tier"]]["name"], Data.EVENTS[cup["event"]]["name"]]


static func heat_won(state: Dictionary, mon: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var cup: Dictionary = state["cup"]
	var tier: int = cup["tier"]
	var result := {"cup_won": false, "whisper": "", "rewards": "", "champion": false}
	mon["wins"] += 1
	# Bronze counts toward Renown only for a monster's first three heat wins.
	if tier > 0 or mon["bronze_wins"] < Data.HEATS:
		var before := Renown.title_index(state["renown"])
		state["renown"] += Renown.heat_value(tier)
		if Renown.title_index(state["renown"]) > before:
			result["whisper"] = "Breeders whisper that your eggs glow brighter lately. You are now a %s." % Renown.title(state["renown"])
	if tier == 0:
		mon["bronze_wins"] += 1
	cup["heat"] += 1
	if cup["heat"] < Data.HEATS:
		return result

	result["cup_won"] = true
	mon.erase("pep")
	var coins: int = Data.TIERS[tier]["coins"]
	state["coins"] += coins
	var rewards := "%d coins" % coins
	match tier:
		0:
			rewards += ", an egg (%s)" % add_egg(state, Monsters.new_egg("cup"))
		1:
			state["food"] += 3
			state["jelly"] += 1
			rewards += ", 3 food, an Energy Jelly"
		_:
			state["embers"] += 1
			rewards += ", a Soul Ember, an egg (%s)" % add_egg(state, Monsters.new_egg("cup"))
	result["rewards"] = rewards
	mon["record"].append("Won the %s" % cup_name(cup))
	mon["highest_cup"] = maxi(mon["highest_cup"], tier)
	mon["fatigue"] = mini(100, mon["fatigue"] + 20)
	mon["bond"] = minf(100.0, mon["bond"] + 5.0)
	mon["cup_seed"] = rng.randi()
	state["cup"] = {}
	if tier + 1 < Data.TIERS.size():
		mon["tier"] = tier + 1
	else:
		result["champion"] = true
	return result


## Outcome is one of: injured, deathless, protected, dead.
static func heat_lost(state: Dictionary, mon: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var cup: Dictionary = state["cup"]
	var where := "heat %d of the %s" % [cup["heat"] + 1, cup_name(cup)]
	state["cup"] = {}
	mon.erase("pep")
	mon["cup_seed"] = rng.randi()
	mon["record"].append("Lost %s" % where)
	if not Data.TIERS[cup["tier"]]["lethal"]:
		mon["injured_days"] = Data.INJURY_DAYS
		return {"outcome": "injured", "text": "%s lost %s. Bronze is safe: it limps home, injured for %d days." % [mon["name"], where, Data.INJURY_DAYS]}
	if Monsters.has_trait(mon, "deathless_lineage"):
		mon["traits"].erase("deathless_lineage")
		mon["injured_days"] = Data.INJURY_DAYS
		return {"outcome": "deathless", "text": "%s lost %s, and the Heap refused it. Deathless Lineage is spent." % [mon["name"], where]}
	if is_protected(state, mon):
		mon["injured_days"] = Data.INJURY_DAYS
		return {"outcome": "protected", "text": "%s lost %s. The Heap spits your first monster back out. That protection ends once you own %d monsters." % [mon["name"], where, Data.PROTECT_UNTIL_OWNED]}
	return _die(state, mon, cup, rng)


static func release_coach(state: Dictionary, id: int) -> void:
	for m in state["monsters"]:
		if m["coach"] == id:
			m["coach"] = -1


static func _die(state: Dictionary, mon: Dictionary, cup: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	mon["status"] = "dead"
	mon["coach"] = -1
	state["embers"] += 1
	var epitaph := "%s: %d wins, went to the Heap after the %s" % [mon["name"], mon["wins"], cup_name(cup)]
	state["grove"].append({
		"name": mon["name"],
		"epitaph": epitaph,
		"day": state["day"],
		"look": Monsters.look(mon),
		"about": Monsters.describe(mon),
	})
	var text := "A tiny procession carries %s off to the Great Heap, halo wobbling, kazoos droning. Its wins stay in your Renown, and it leaves a Soul Ember." % mon["name"]
	var best := Monsters.rarest(mon["traits"])
	if best >= 1 and rng.randf() < ECHO_CHANCE:
		for id in mon["traits"]:
			if Data.TRAITS[id]["rarity"] == best and Data.TRAITS[id]["kind"] != "flawed":
				state["echo_trait"] = id
				text += " An Echo of %s will ring in your next egg." % Data.TRAITS[id]["name"]
				break
	return {"outcome": "dead", "text": text, "epitaph": epitaph}


static func retire(state: Dictionary, mon: Dictionary, end_of_prime := false) -> String:
	mon["status"] = "retired"
	mon["coach"] = -1
	var tier: int = mon["highest_cup"]
	var coins := 20 + 30 * (tier + 1) * (tier + 1)
	if end_of_prime:
		coins = int(coins * 0.75)
	state["coins"] += coins
	var text := "%s retires to the Sanctuary" % mon["name"]
	if end_of_prime:
		text = "%s is past its Prime and retires to the Sanctuary" % mon["name"]
	text += ". You get %d coins" % coins
	if tier >= 1:
		text += " and an egg (%s)" % add_egg(state, Monsters.new_egg("retirement"))
	if tier >= 2:
		state["embers"] += 1
		text += ", plus a Soul Ember"
	return text + "."
