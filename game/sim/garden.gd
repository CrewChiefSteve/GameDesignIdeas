class_name Garden
extends RefCounted
## Garden Day actions (GDD: Garden and care). Each returns a line for the UI.

static func can_act(mon: Dictionary, cost := 1) -> bool:
	return mon["status"] == "active" and mon["ap"] >= cost and mon["injured_days"] == 0


static func mood_mult(mon: Dictionary) -> float:
	return 0.8 + 0.1 * float(mon["mood"])


static func _fatigue_scale(mon: Dictionary) -> float:
	match mon["temperament"]:
		"diligent":
			return 0.75
		"lazy":
			return 1.25
	return 1.0


static func _train_mult(state: Dictionary, mon: Dictionary, stat: String) -> float:
	var m := mood_mult(mon) * (1.0 - float(mon["fatigue"]) / 200.0)
	for id in mon["traits"]:
		m *= Data.TRAITS[id].get("train", 1.0)
	if mon["temperament"] == "clever":
		m *= 1.05
	var coach = Monsters.by_id(state, mon["coach"])
	if coach != null and coach["status"] == "retired" and Monsters.best_stat(coach) == stat:
		m *= Data.COACH_BONUS
	return m


static func _gain(state: Dictionary, mon: Dictionary, stat: String, base: float) -> float:
	var grade: int = mon["grades"][stat]
	var gain: float = base * Data.GRADE_MULT[grade] * _train_mult(state, mon, stat)
	var before: float = mon["levels"][stat]
	mon["levels"][stat] = minf(99.0, before + gain)
	return mon["levels"][stat] - before


static func train(state: Dictionary, mon: Dictionary, drill_id: String, rng: RandomNumberGenerator) -> String:
	if not can_act(mon):
		return "%s can't train right now." % mon["name"]
	var drill = Data.DRILLS[drill_id]
	mon["ap"] -= 1
	if mon["fatigue"] > Data.INJURY_FATIGUE and rng.randf() < Data.INJURY_CHANCE:
		mon["injured_days"] = Data.INJURY_DAYS
		mon["mood"] = maxi(0, mon["mood"] - 1)
		return "%s pulled something on the %s. Injured for %d days." % [mon["name"], drill["name"].to_lower(), Data.INJURY_DAYS]
	var main := _gain(state, mon, drill["main"], Data.TRAIN_MAIN)
	var side := _gain(state, mon, drill["side"], Data.TRAIN_SIDE)
	mon["fatigue"] = mini(100, mon["fatigue"] + int(round(Data.TRAIN_FATIGUE * _fatigue_scale(mon))))
	return "%s: %s +%.1f, %s +%.1f." % [drill["name"], Data.STAT_SHORT[drill["main"]], main, Data.STAT_SHORT[drill["side"]], side]


static func feed(state: Dictionary, mon: Dictionary, rng: RandomNumberGenerator) -> String:
	if mon["status"] != "active":
		return ""
	if state["food"] <= 0:
		return "No food. Forage or visit the market."
	if mon["fed_today"]:
		return "%s is full for today." % mon["name"]
	state["food"] -= 1
	mon["fed_today"] = true
	mon["mood"] = mini(4, mon["mood"] + 1)
	var stat: String = Monsters.pick(Data.STATS, rng)
	var gain := _gain(state, mon, stat, 0.4)
	return "%s munches happily. %s +%.1f, mood up." % [mon["name"], Data.STAT_SHORT[stat], gain]


static func play(_state: Dictionary, mon: Dictionary) -> String:
	if not can_act(mon):
		return "%s can't play right now." % mon["name"]
	mon["ap"] -= 1
	mon["bond"] = minf(100.0, mon["bond"] + 6.0)
	mon["mood"] = mini(4, mon["mood"] + 1)
	mon["fatigue"] = maxi(0, mon["fatigue"] - 10)
	return "You play with %s. Bond and mood up." % mon["name"]


static func rest(_state: Dictionary, mon: Dictionary) -> String:
	if mon["status"] != "active" or mon["ap"] < 1:
		return "%s has no action points left." % mon["name"]
	mon["ap"] -= 1
	var amount := 100 if mon["temperament"] == "lazy" else Data.REST_FATIGUE
	mon["fatigue"] = maxi(0, mon["fatigue"] - amount)
	return "%s naps in the sun. Fatigue down." % mon["name"]


static func forage(state: Dictionary, mon: Dictionary, rng: RandomNumberGenerator) -> String:
	if not can_act(mon):
		return "%s can't forage right now." % mon["name"]
	mon["ap"] -= 1
	var food := rng.randi_range(1, 3)
	var coins := rng.randi_range(5, 15)
	state["food"] += food
	state["coins"] += coins
	var found := "%s brings back %d food and %d coins" % [mon["name"], food, coins]
	if rng.randf() < 0.08:
		found += ", plus an egg: " + Career.add_egg(state, Monsters.new_egg("forage"))
	elif rng.randf() < 0.05:
		state["jelly"] += 1
		found += ", plus an Energy Jelly"
	return found + "."


## Ends the Garden Day for everyone. Returns the day's news.
static func end_day(state: Dictionary, rng: RandomNumberGenerator) -> Array:
	var news := []
	state["day"] += 1
	for mon in Monsters.with_status(state, "active"):
		mon["age"] += 1
		mon["ap"] = Data.AP_PER_DAY
		mon["fed_today"] = false
		if mon.has("pep"):
			mon["pep"]["days"] -= 1
			if mon["pep"]["days"] <= 0:
				mon.erase("pep")
		mon["fatigue"] = maxi(0, mon["fatigue"] - 15)
		if mon["injured_days"] > 0:
			mon["injured_days"] -= 1
			if mon["injured_days"] == 0:
				news.append("%s has recovered." % mon["name"])
		if mon["mood"] > 2 and rng.randf() < 0.35:
			mon["mood"] -= 1
		elif mon["mood"] < 2 and rng.randf() < 0.35:
			mon["mood"] += 1
		if mon["stage"] == "hatchling" and mon["age"] >= Data.ADULT_AGE:
			mon["stage"] = "adult"
			mon["dominant"] = Monsters.best_stat(mon)
			news.append("%s grew up! Its %s shows in its shape." % [mon["name"], mon["dominant"].capitalize()])
		if mon["age"] >= mon["prime"]:
			news.append(Career.retire(state, mon, true))
	return news
