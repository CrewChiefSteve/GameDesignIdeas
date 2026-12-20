extends SceneTree
## Headless balance report. From the game/ folder:
##   godot --headless --script tools/balance.gd
##   godot --headless --script tools/balance.gd -- --edge-only   (skips the slow part 2)
## Part 1 checks the GDD's "a 20% stat edge wins about 75%" target.
## Part 2 plays whole careers with a simple bot to measure deaths and cups per career.

const MATCHES := 2000
const CAREERS := 100


func _init() -> void:
	_edge_report()
	if not OS.get_cmdline_user_args().has("--edge-only"):
		_career_report()
	quit()


func _flat(level: float, name: String) -> Dictionary:
	var levels := {}
	for s in Data.STATS:
		levels[s] = level
	return {"name": name, "family": "heapling", "temperament": "diligent", "levels": levels, "traits": [], "palette": 0, "bond": 50.0}


func _edge_report() -> void:
	print("== Win rate with a 20% edge in every stat (target about 75%) ==")
	print("event    level   no cheers   auto cheers")
	for event in Data.EVENTS:
		for level in [10.0, 30.0, 50.0]:
			# Effective stats are level + 5, so scale that, not the raw level.
			var strong := _flat((level + 5.0) * 1.2 - 5.0, "A")
			var weak := _flat(level, "B")
			var a := Monsters.combatant(strong, Cups.default_stance(event))
			var b := Monsters.combatant(weak, Cups.default_stance(event))
			var plain := 0
			var cheered := 0
			for k in MATCHES:
				var sim = Cups.make_sim(event, strong, weak, {}, Cups.default_stance(event), k, 0.25)
				while not sim.finished:
					sim.step()
				plain += int(sim.winner == 0)
				var w := RaceSim.run(a, b, k) if event == "sprint" else BrawlSim.run(a, b, k)
				cheered += int(w == 0)
			print("%-8s %5d   %8.1f%%   %10.1f%%" % [event, int(level), 100.0 * plain / MATCHES, 100.0 * cheered / MATCHES])
	print("")


## Bot: trains the event's key stats, rests when tired, enters a cup once the
## estimate reaches the threshold or it is running out of Prime, always advances.
func _career(threshold: float, rng: RandomNumberGenerator) -> Dictionary:
	var state := Monsters.new_state()
	state["first_id"] = -99  # no onboarding protection: measure the real stakes
	var mon := Monsters.hatch(state, Monsters.new_egg("bot"), rng)
	state["monsters"].append(mon)
	var event := "brawl" if mon["family"] == "mulchkin" else "sprint"
	var drills := ["heavy_bag", "hop_course", "long_haul"] if event == "brawl" else ["sprint_track", "long_haul"]
	var cups := 0
	var turn := 0
	while mon["status"] == "active":
		if Career.can_enter(mon) and mon["fatigue"] <= 40:
			var days_left: int = mon["prime"] - mon["age"]
			var est: float = Cups.estimate(mon, event, 30)["cup"]
			if est >= threshold or days_left <= 2:
				cups += 1
				Career.start_cup(state, mon, event)
				var opps := Cups.offer(mon, event)
				while not state["cup"].is_empty():
					var heat: int = state["cup"]["heat"]
					var tier: int = state["cup"]["tier"]
					var sim = Cups.make_sim(event, mon, opps[heat], Cups.heat_ctx(tier, heat), Cups.default_stance(event), rng.randi(), 0.25)
					sim.auto = true
					while not sim.finished:
						sim.step()
					if sim.winner == 0:
						var res := Career.heat_won(state, mon, rng)
						if res["champion"]:
							Career.retire(state, mon)
							return {"end": "champion", "cups": cups, "age": mon["age"]}
					else:
						Career.heat_lost(state, mon, rng)
		while Garden.can_act(mon):
			if mon["fatigue"] >= 60:
				Garden.rest(state, mon)
			elif mon["mood"] < 2 or mon["bond"] < 50.0 and turn % 4 == 0:
				Garden.play(state, mon)
			else:
				# Train whichever key stat is lowest.
				var best: String = drills[0]
				for d in drills:
					if mon["levels"][Data.DRILLS[d]["main"]] < mon["levels"][Data.DRILLS[best]["main"]]:
						best = d
				Garden.train(state, mon, best, rng)
			turn += 1
		if mon["status"] == "active":
			Garden.feed(state, mon, rng)
			state["food"] = 5
			Garden.end_day(state, rng)
	var end := "dead" if mon["status"] == "dead" else "prime"
	return {"end": end, "cups": cups, "age": mon["age"], "highest": mon["highest_cup"]}


func _career_report() -> void:
	print("== %d bot careers per row (no onboarding protection) ==" % CAREERS)
	print("enter at   died   champion   retired at Prime   cups/career   avg days")
	var rng := RandomNumberGenerator.new()
	for threshold in [0.5, 0.7, 0.85, 0.95]:
		rng.seed = 12345
		var ends := {"dead": 0, "champion": 0, "prime": 0}
		var cups := 0
		var days := 0
		for k in CAREERS:
			var r := _career(threshold, rng)
			ends[r["end"]] += 1
			cups += r["cups"]
			days += r["age"]
		print("%7d%%  %4d%%   %7d%%   %15d%%   %11.1f   %8.1f" % [
			int(threshold * 100), 100 * ends["dead"] / CAREERS, 100 * ends["champion"] / CAREERS,
			100 * ends["prime"] / CAREERS, float(cups) / CAREERS, float(days) / CAREERS,
		])
