class_name Fair
extends RefCounted
## The Daily Fair: one minigame play per Garden Day, paid out from a reward table.
## Heap Dig is the first game. Nine mounds hide DIG_TRINKETS trinkets; you get
## DIG_DIGS digs. A dud shows how many trinkets touch it, so later digs can be
## reasoned out. Wits gives a chance to sniff out one mound before you start.

const SIDE := 3


static func can_play(state: Dictionary) -> bool:
	return state.get("fair_day", 0) != state["day"]


## Today's game id: a key of Data.FAIR_GAMES.
static func today(state: Dictionary) -> String:
	var ids: Array = Data.FAIR_GAMES.keys()
	return ids[int(state["day"]) % ids.size()]


static func peek_chance(mon: Dictionary) -> float:
	return clampf(Data.DIG_PEEK_BASE + (1.0 - Data.DIG_PEEK_BASE) * float(mon["levels"]["wits"]) / 99.0, 0.0, 1.0)


## A fresh Heap Dig board. "peek" is the mound the monster sniffed out, or -1.
static func new_dig(mon: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var cells := []
	for i in SIDE * SIDE:
		cells.append(i < Data.DIG_TRINKETS)
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: bool = cells[i]
		cells[i] = cells[j]
		cells[j] = swap
	var peek := -1
	if rng.randf() < peek_chance(mon):
		peek = rng.randi_range(0, cells.size() - 1)
	return {"cells": cells, "dug": [], "peek": peek, "found": 0}


## How many trinkets touch mound i, diagonals included.
static func near(game: Dictionary, i: int) -> int:
	var count := 0
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var x: int = i % SIDE + dx
			var y: int = i / SIDE + dy
			if (dx != 0 or dy != 0) and x >= 0 and x < SIDE and y >= 0 and y < SIDE and game["cells"][y * SIDE + x]:
				count += 1
	return count


static func digs_left(game: Dictionary) -> int:
	return Data.DIG_DIGS - game["dug"].size()


## Digs mound i. Returns false if that dig isn't allowed.
static func dig(game: Dictionary, i: int) -> bool:
	if digs_left(game) <= 0 or game["dug"].has(i) or i < 0 or i >= game["cells"].size():
		return false
	game["dug"].append(i)
	if game["cells"][i]:
		game["found"] += 1
	return true


## 0 Bronze, 1 Silver, 2 Gold.
static func result(game: Dictionary) -> int:
	return clampi(game["found"] - 1, 0, 2)


static func roll_kind(tier: int, rng: RandomNumberGenerator) -> String:
	var kinds: Array = Data.FAIR_ODDS.keys()
	var weights := []
	for k in kinds:
		weights.append(Data.FAIR_ODDS[k][tier])
	return kinds[Monsters.weighted(weights, rng)]


## Ends today's play: marks the day used, rolls a reward and applies it.
## `stat` is the game's stat (Spark raises it). Returns {tier, kind, text}.
static func finish(state: Dictionary, mon: Dictionary, tier: int, stat: String, rng: RandomNumberGenerator) -> Dictionary:
	state["fair_day"] = state["day"]
	var kind := roll_kind(tier, rng)
	var dry: int = state.get("fair_dry", 0) + 1
	if dry >= Data.FAIR_PITY and not kind.ends_with("egg"):
		kind = "mystery_egg"
	if kind == "spark" and mon.get("sparks", 0) >= Data.SPARK_CAP:
		kind = "pep"
	state["fair_dry"] = 0 if kind.ends_with("egg") else dry
	var text := ""
	match kind:
		"coins":
			state["coins"] += Data.FAIR_COINS[tier]
			text = "%d coins" % Data.FAIR_COINS[tier]
		"food":
			state["food"] += Data.FAIR_FOOD[tier]
			text = "%d food" % Data.FAIR_FOOD[tier]
		"jelly":
			state["jelly"] += 1
			text = "an Energy Jelly"
		"pep":
			var pep_stat: String = Monsters.pick(Data.STATS, rng)
			mon["pep"] = {"stat": pep_stat, "days": Data.PEP_DAYS}
			text = "Pep: %s feels +%d%% %s for %d days or its next cup" % [mon["name"], int(round((Data.PEP_BONUS - 1.0) * 100.0)), pep_stat.capitalize(), Data.PEP_DAYS]
		"spark":
			mon["sparks"] = mon.get("sparks", 0) + 1
			mon["levels"][stat] = minf(99.0, mon["levels"][stat] + 1.0)
			text = "a Spark: %s gains +1 %s for good (%d of %d)" % [mon["name"], stat.capitalize(), mon["sparks"], Data.SPARK_CAP]
		"runt_egg":
			text = "a runt egg (%s)" % Career.add_egg(state, Monsters.new_egg("fair", "", "runt"))
		"mystery_egg":
			text = "a mystery egg (%s)" % Career.add_egg(state, Monsters.new_egg("fair"))
		"prize_egg":
			text = "a prize egg (%s)" % Career.add_egg(state, Monsters.new_egg("fair", "", "prize"))
	return {"tier": tier, "kind": kind, "text": text}
