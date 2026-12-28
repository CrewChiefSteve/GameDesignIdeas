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
	_fair_report()
	_catch_report()
	_wobble_report()
	_shove_report()
	_hum_report()
	if not OS.get_cmdline_user_args().has("--edge-only"):
		_career_report()
	quit()


## Every way to hide the trinkets that fits what the player has seen so far.
func _dig_boards(game: Dictionary, all_boards: Array) -> Array:
	var fits := []
	for board in all_boards:
		var probe := {"cells": board}
		var ok: bool = game["peek"] < 0 or board[game["peek"]] == game["cells"][game["peek"]]
		for i in game["dug"]:
			ok = ok and board[i] == game["cells"][i] and (board[i] or Fair.near(probe, i) == Fair.near(game, i))
		if ok:
			fits.append(board)
	return fits


## Plays one Heap Dig. A careful player digs the mound most likely to hold a trinket.
func _dig_once(wits: float, careful: bool, all_boards: Array, rng: RandomNumberGenerator) -> int:
	var game := Fair.new_dig({"levels": {"wits": wits}}, rng)
	while Fair.digs_left(game) > 0:
		var options := []
		for i in game["cells"].size():
			if not game["dug"].has(i):
				options.append(i)
		var choice: int = Monsters.pick(options, rng)
		if careful:
			var fits := _dig_boards(game, all_boards)
			var best := -1
			for i in options:
				var hits := 0
				for board in fits:
					hits += int(board[i])
				if hits > best:
					best = hits
					choice = i
		Fair.dig(game, choice)
	return Fair.result(game)


func _fair_report() -> void:
	var all_boards := []
	for mask in 1 << (Fair.SIDE * Fair.SIDE):
		var board := []
		var count := 0
		for i in Fair.SIDE * Fair.SIDE:
			board.append(mask & (1 << i) != 0)
			count += int(board[i])
		if count == Data.DIG_TRINKETS:
			all_boards.append(board)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	print("== Daily Fair: Heap Dig results over %d plays ==" % MATCHES)
	print("player     wits   bronze   silver   gold   eggs/100 plays   sparks/100 plays")
	for careful in [false, true]:
		for wits in [0.0, 50.0, 99.0]:
			var tiers := [0, 0, 0]
			var eggs := 0
			var sparks := 0
			var state := Monsters.new_state()
			for n in MATCHES:
				var tier := _dig_once(wits, careful, all_boards, rng)
				tiers[tier] += 1
				state["eggs"].clear()
				var kind: String = Fair.finish(state, {"name": "Bot", "levels": {"wits": wits}}, tier, "wits", rng)["kind"]
				eggs += int(kind.ends_with("egg"))
				sparks += int(kind == "spark")
			print("%-9s %5d   %5.1f%%   %5.1f%%  %5.1f%%   %14.1f   %16.1f" % ["careful" if careful else "random", int(wits), 100.0 * tiers[0] / MATCHES, 100.0 * tiers[1] / MATCHES, 100.0 * tiers[2] / MATCHES, 100.0 * eggs / MATCHES, 100.0 * sparks / MATCHES])
	print("")


func _catch_report() -> void:
	print("== Daily Fair: Jelly Catch results over 400 plays (Silver %d, Gold %d points) ==" % [Data.CATCH_SILVER, Data.CATCH_GOLD])
	print("player    speed   bronze   silver   gold   avg points")
	for bot in [["perfect", 0.0, 0.0], ["decent", 0.25, 0.04], ["sloppy", 0.5, 0.1]]:
		for speed in [0.0, 50.0, 99.0]:
			var tiers := [0, 0, 0]
			var total := 0
			for n in 400:
				var sim := CatchSim.run({"levels": {"speed": speed}}, 1000 + n, bot[1], bot[2])
				tiers[sim.result()] += 1
				total += sim.score
			print("%-8s %6d   %5.1f%%   %5.1f%%  %5.1f%%   %10.1f" % [bot[0], int(speed), tiers[0] / 4.0, tiers[1] / 4.0, tiers[2] / 4.0, total / 400.0])
	print("")


func _wobble_report() -> void:
	print("== Daily Fair: Egg Wobble results over 400 plays (Silver %d, Gold %d seconds) ==" % [Data.WOBBLE_SILVER, Data.WOBBLE_GOLD])
	print("player   agility   bronze   silver   gold   avg seconds   avg eggs dropped")
	for bot in [["perfect", 0.0, 0.0], ["decent", 0.15, 0.3], ["sloppy", 0.3, 0.6]]:
		for agility in [0.0, 50.0, 99.0]:
			var tiers := [0, 0, 0]
			var total := 0
			var drops := 0
			for n in 400:
				var sim := WobbleSim.run({"levels": {"agility": agility}}, 2000 + n, bot[1], bot[2])
				tiers[sim.result()] += 1
				total += sim.score()
				drops += Data.WOBBLE_EGGS - sim.eggs_left
			print("%-8s %7d   %5.1f%%   %5.1f%%  %5.1f%%   %11.1f   %16.1f" % [bot[0], int(agility), tiers[0] / 4.0, tiers[1] / 4.0, tiers[2] / 4.0, total / 400.0, drops / 400.0])
	print("")


func _shove_report() -> void:
	print("== Daily Fair: Boulder Shove results over 400 plays (Silver %d, Gold %d metres) ==" % [Data.SHOVE_SILVER, Data.SHOVE_GOLD])
	print("player     power   bronze   silver   gold   avg metres")
	for bot in [["perfect", 0.0, 0.0], ["decent", 0.06, 0.03], ["sloppy", 0.11, 0.1]]:
		for power in [0.0, 50.0, 99.0]:
			var tiers := [0, 0, 0]
			var total := 0
			for n in 400:
				var sim := ShoveSim.run({"levels": {"power": power}}, 3000 + n, bot[1], bot[2])
				tiers[sim.result()] += 1
				total += sim.score()
			print("%-8s %7d   %5.1f%%   %5.1f%%  %5.1f%%   %10.1f" % [bot[0], int(power), tiers[0] / 4.0, tiers[1] / 4.0, tiers[2] / 4.0, total / 400.0])
	print("")


func _hum_report() -> void:
	print("== Daily Fair: Kazoo Choir results over 400 plays (Silver %d, Gold %d seconds in tune) ==" % [Data.HUM_SILVER, Data.HUM_GOLD])
	print("player   stamina   bronze   silver   gold   avg in tune   avg length")
	for bot in [["perfect", 0.0, 0.0], ["decent", 0.15, 0.06], ["sloppy", 0.3, 0.14]]:
		for stamina in [0.0, 50.0, 99.0]:
			var tiers := [0, 0, 0]
			var total := 0
			var length := 0.0
			for n in 400:
				var sim := HumSim.run({"levels": {"stamina": stamina}}, 4000 + n, bot[1], bot[2])
				tiers[sim.result()] += 1
				total += sim.score()
				length += sim.time
			print("%-8s %7d   %5.1f%%   %5.1f%%  %5.1f%%   %11.1f   %10.1f" % [bot[0], int(stamina), tiers[0] / 4.0, tiers[1] / 4.0, tiers[2] / 4.0, total / 400.0, length / 400.0])
	print("")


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
