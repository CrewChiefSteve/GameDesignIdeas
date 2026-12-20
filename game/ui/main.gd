extends Control
## Greybox UI. Every screen is rebuilt from Game.state by refresh(); all rules live in sim/.

const NAV := [["garden", "Garden"], ["fusion", "Fuse"], ["sanctuary", "Sanctuary"], ["grove", "Grove"], ["market", "Market"]]
const NO_NAV := ["starter", "cup_confirm", "heat", "match", "cup_won", "cup_lost", "fusion_confirm", "retire_confirm", "wipe_confirm"]
const NEEDS_ACTIVE := ["monster", "cup", "cup_confirm", "retire_confirm"]
const WARN := Color(1.0, 0.6, 0.5)
const GOOD := Color(0.65, 0.9, 0.65)
const DIM := Color(0.75, 0.75, 0.78)
const BOND_WORDS := ["wary", "warming up", "friendly", "close", "devoted"]

var header: Label
var content: VBoxContainer
var nav: HBoxContainer

var screen := "garden"
var arg = null
var message := ""

var stance_choice := ""
var jelly_choice := false
var fuse_a := 0
var fuse_b := 0
var fuse_cat := 0

var sim = null
var match_event := ""
var match_view: MatchView
var match_log: Label
var match_lines: Array = []
var match_accum := 0.0
var match_over := false
var match_done: Callable
var cheer_btn: Button


func _ready() -> void:
	theme = Theme.new()
	theme.default_font_size = 18
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)
	var root := VBoxContainer.new()
	margin.add_child(root)
	header = Label.new()
	header.add_theme_font_size_override("font_size", 15)
	root.add_child(header)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)
	nav = HBoxContainer.new()
	root.add_child(nav)
	for item in NAV:
		var b := _button(item[1], go.bind(item[0]), nav)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
	go("garden")
	if OS.get_cmdline_user_args().has("--smoke"):
		_smoke()


# --- helpers ---------------------------------------------------------------

func go(to: String, with = null) -> void:
	screen = to
	arg = with
	Game.save()
	refresh()


func _clear() -> void:
	sim = null
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	var s: Dictionary = Game.state
	header.text = "Day %d    Coins %d    Food %d    Embers %d    Jelly %d\nRenown: %s" % [
		s["day"], s["coins"], s["food"], s["embers"], s["jelly"], Renown.title(s["renown"])]


func _label(text: String, font_size := 18, color = null, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", font_size)
	if color != null:
		l.add_theme_color_override("font_color", color)
	(parent if parent != null else content).add_child(l)
	return l


func _button(text: String, cb: Callable, parent: Node = null, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.custom_minimum_size.y = 48
	b.pressed.connect(cb)
	(parent if parent != null else content).add_child(b)
	return b


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	content.add_child(row)
	return row


func _grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	content.add_child(grid)
	return grid


func _card(look: Dictionary, lines: Array, button_text := "", cb := Callable()) -> void:
	var panel := PanelContainer.new()
	content.add_child(panel)
	var row := HBoxContainer.new()
	panel.add_child(row)
	row.add_child(MonsterView.new(look, 84.0))
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	for i in lines.size():
		_label(lines[i], 18 if i == 0 else 14, null if i == 0 else DIM, box)
	if button_text != "":
		_button(button_text, cb, row)


func _pct(p: float) -> String:
	return "about %d%%" % int(round(p * 100.0))


func _family(mon: Dictionary) -> String:
	return Data.FAMILIES[mon["family"]]["name"]


func _temper(mon: Dictionary) -> String:
	return Data.TEMPERAMENTS[mon["temperament"]]


func _key_stats(mon: Dictionary, event: String) -> String:
	var parts := []
	for s in Data.EVENTS[event]["keys"]:
		parts.append("%s %d" % [Data.STAT_SHORT[s], int(round(mon["levels"][s]))])
	return "  ".join(parts)


func _trait_names(mon: Dictionary) -> String:
	var parts := []
	for id in mon["traits"]:
		parts.append(Data.TRAITS[id]["name"])
	return ", ".join(parts) if not parts.is_empty() else "no traits"


func _tier_text(tier: int) -> String:
	var t = Data.TIERS[tier]
	return "%s cup (%s)" % [t["name"], "lethal" if t["lethal"] else "safe"]


func _monster_picker(current: int, exclude: int, none_text: String, pool: Array, on_pick: Callable) -> void:
	var ob := OptionButton.new()
	ob.custom_minimum_size.y = 48
	ob.add_item(none_text, 0)
	for m in pool:
		if m["id"] == exclude:
			continue
		ob.add_item("%s (%s, %s, %d wins)" % [m["name"], _family(m), m["status"], m["wins"]], m["id"])
		if m["id"] == current:
			ob.select(ob.item_count - 1)
	ob.item_selected.connect(func(idx): on_pick.call(ob.get_item_id(idx)))
	content.add_child(ob)


# --- screens ---------------------------------------------------------------

func refresh() -> void:
	_clear()
	var s: Dictionary = Game.state
	if not s["starter_done"]:
		screen = "starter"
	elif not s["cup"].is_empty() and screen != "heat":
		screen = "heat"
	elif NEEDS_ACTIVE.has(screen):
		var m = Game.mon(arg["id"] if arg is Dictionary else arg)
		if m == null or m["status"] != "active":
			screen = "garden"
	nav.visible = not NO_NAV.has(screen)
	if message != "":
		_label(message, 16, GOOD)
		message = ""
	match screen:
		"starter":
			_starter()
		"garden":
			_garden()
		"monster":
			_monster(Game.mon(arg))
		"retire_confirm":
			_retire_confirm(Game.mon(arg))
		"cup":
			_cup(Game.mon(arg))
		"cup_confirm":
			_cup_confirm(Game.mon(arg["id"]), arg["event"], arg["est"])
		"heat":
			_heat()
		"cup_won":
			_cup_won(arg)
		"cup_lost":
			_cup_lost(arg)
		"fusion":
			_fusion()
		"fusion_confirm":
			_fusion_confirm()
		"sanctuary":
			_sanctuary()
		"grove":
			_grove()
		"market":
			_market()
		"wipe_confirm":
			_wipe_confirm()


func _starter() -> void:
	_label("Monster Garden", 28)
	_label("Three eggs sit steaming at the foot of the Great Heap. They look identical. Pick one.")
	var families: Array = Data.FAMILIES.keys()
	families.shuffle()
	var row := _row()
	for i in families.size():
		var b := _button("Egg %d" % (i + 1), _pick_starter.bind(families[i]), row)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 120


func _pick_starter(family: String) -> void:
	var m := Game.pick_starter(family)
	message = "It hatched! Meet %s." % Monsters.describe(m)
	go("monster", m["id"])


func _garden() -> void:
	var s: Dictionary = Game.state
	var note := Game.ensure_playable()
	if note != "":
		_label(note, 16, GOOD)
	_label("Garden (%d of %d slots)" % [Game.active().size(), Data.ACTIVE_SLOTS], 22)
	for mon in Game.active():
		var status := "Next: " + _tier_text(mon["tier"])
		if mon["injured_days"] > 0:
			status = "Injured for %d more days" % mon["injured_days"]
		_card(Monsters.look(mon), [
			"%s · %s · %s" % [mon["name"], _family(mon), _temper(mon)],
			"Day %d of %d · AP %d · Fatigue %d · %s" % [mon["age"], mon["prime"], mon["ap"], mon["fatigue"], Data.MOODS[mon["mood"]]],
			status,
		], "Open", go.bind("monster", mon["id"]))
	_label("Nursery: %d of %d eggs" % [s["eggs"].size(), Data.NURSERY_SLOTS], 16, DIM)
	if not s["eggs"].is_empty():
		_button("Hatch an egg", _hatch, null, not Game.has_free_slot())
	_button("End Garden Day", _end_day)


func _hatch() -> void:
	var m := Game.hatch(Game.state["eggs"][0])
	message = "The egg cracks open. Meet %s." % Monsters.describe(m)
	go("monster", m["id"])


func _end_day() -> void:
	var news := Garden.end_day(Game.state, Game.rng)
	message = "Day %d begins. %s" % [Game.state["day"], " ".join(news)]
	go("garden")


func _monster(mon: Dictionary) -> void:
	var s: Dictionary = Game.state
	var top := _row()
	top.add_child(MonsterView.new(Monsters.look(mon), 130.0))
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(box)
	var name_edit := LineEdit.new()
	name_edit.text = mon["name"]
	name_edit.max_length = 14
	name_edit.text_changed.connect(func(t: String): mon["name"] = t.strip_edges() if t.strip_edges() != "" else mon["name"])
	box.add_child(name_edit)
	_label("%s %s · %s" % [_temper(mon), _family(mon), mon["stage"].capitalize()], 15, DIM, box)
	_label("Day %d of %d (Prime) · %d wins" % [mon["age"], mon["prime"], mon["wins"]], 15, DIM, box)
	_label("AP %d · Fatigue %d · %s · Bond: %s" % [
		mon["ap"], mon["fatigue"], Data.MOODS[mon["mood"]], BOND_WORDS[mini(4, int(mon["bond"] / 20.0))]], 15, DIM, box)
	if mon["injured_days"] > 0:
		_label("Injured for %d more days: it can't train or compete." % mon["injured_days"], 15, WARN)

	for stat in Data.STATS:
		var row := _row()
		var short := _label(Data.STAT_SHORT[stat], 15, null, row)
		short.size_flags_horizontal = Control.SIZE_FILL
		short.custom_minimum_size.x = 44
		var grade := _label(Data.GRADES[mon["grades"][stat]], 15, GOOD, row)
		grade.size_flags_horizontal = Control.SIZE_FILL
		grade.custom_minimum_size.x = 22
		var bar := ProgressBar.new()
		bar.max_value = 99.0
		bar.value = mon["levels"][stat]
		bar.show_percentage = false
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.custom_minimum_size.y = 14
		row.add_child(bar)
		var level := _label("%d" % int(mon["levels"][stat]), 15, null, row)
		level.size_flags_horizontal = Control.SIZE_FILL
		level.custom_minimum_size.x = 30
	for id in mon["traits"]:
		var t = Data.TRAITS[id]
		_label("%s (%s): %s" % [t["name"], Data.RARITIES[t["rarity"]], t["desc"]], 14, WARN if t["kind"] in ["bad", "flawed"] else DIM)

	var can := Garden.can_act(mon)
	var grid := _grid(2)
	for drill_id in Data.DRILLS:
		var d = Data.DRILLS[drill_id]
		var text := "%s: %s, %s" % [d["name"], Data.STAT_SHORT[d["main"]], Data.STAT_SHORT[d["side"]].to_lower()]
		_action(text, func(): return Garden.train(s, mon, drill_id, Game.rng), grid, not can)
	_action("Feed (%d food left)" % s["food"], func(): return Garden.feed(s, mon, Game.rng), grid, mon["fed_today"] or s["food"] <= 0)
	_action("Play", func(): return Garden.play(s, mon), grid, not can)
	_action("Rest", func(): return Garden.rest(s, mon), grid, mon["ap"] < 1)
	_action("Forage", func(): return Garden.forage(s, mon, Game.rng), grid, not can)
	for event in Data.EVENTS:
		_action("Spar: %s" % Data.EVENTS[event]["name"], _spar.bind(mon, event), grid, not can)

	_button("Enter the %s" % _tier_text(mon["tier"]), go.bind("cup", mon["id"]), null, not Career.can_enter(mon))
	var retirees := Monsters.with_status(s, "retired")
	if not retirees.is_empty():
		_label("Coach (bonus to training the coach's best stat):", 14, DIM)
		_monster_picker(mon["coach"], 0, "No coach", retirees, func(id: int):
			mon["coach"] = id if id > 0 else -1
			go("monster", mon["id"]))
	_button("Retire to the Sanctuary", go.bind("retire_confirm", mon["id"]))
	_button("Back to the garden", go.bind("garden"))


## Adds a button that runs a garden action and shows its result line.
func _action(text: String, action: Callable, parent: Node, disabled: bool) -> void:
	var b := _button(text, func():
		var result = action.call()
		if result is String:
			message = result
			go(screen, arg)
	, parent, disabled)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 15)


func _spar(mon: Dictionary, event: String) -> void:
	mon["ap"] -= 1
	mon["bond"] = minf(100.0, mon["bond"] + 2.0)
	var opp := Cups.opponent(mon["tier"], event, 1, mon["cup_seed"])
	var odds := Cups.win_rate(event, mon, opp, {}, 120, mon["cup_seed"])
	_start_match("Exhibition %s (safe)" % Data.EVENTS[event]["name"], event, mon, opp, {}, Cups.default_stance(event), func(won: bool):
		message = "%s %s the spar. Against %s, its odds are %s." % [mon["name"], "won" if won else "lost", opp["name"], _pct(odds)]
		go("monster", mon["id"]))


func _retire_confirm(mon: Dictionary) -> void:
	_label("Retire %s?" % mon["name"], 22)
	_label("It will live in the Sanctuary, safe forever. It can coach and be fused, but it can never enter a cup again.")
	_button("Retire %s" % mon["name"], func():
		message = Career.retire(Game.state, mon)
		go("garden"))
	_button("Keep training", go.bind("monster", mon["id"]))


func _cup(mon: Dictionary) -> void:
	var tier = Data.TIERS[mon["tier"]]
	_label("%s Cup: %d heats" % [tier["name"], Data.HEATS], 22)
	if not tier["lethal"]:
		_label("Bronze is safe. A loss ends the cup and injures %s for %d days." % [mon["name"], Data.INJURY_DAYS], 15, GOOD)
	elif Career.is_protected(Game.state, mon):
		_label("Lethal cup, but the Heap won't take your first monster until you own %d monsters." % Data.PROTECT_UNTIL_OWNED, 15, GOOD)
	else:
		_label("Lethal. If %s loses any heat, it goes to the Heap for good." % mon["name"], 15, WARN)
	for event in Data.EVENTS:
		var est := Cups.estimate(mon, event)
		var opps := Cups.offer(mon, event)
		var panel := PanelContainer.new()
		content.add_child(panel)
		var box := VBoxContainer.new()
		panel.add_child(box)
		_label("%s: win chance %s" % [Data.EVENTS[event]["name"], _pct(est["cup"])], 20, null, box)
		_label("%s has %s" % [mon["name"], _key_stats(mon, event)], 14, DIM, box)
		for heat in Data.HEATS:
			var opp: Dictionary = opps[heat]
			_label("Heat %d: %s (%s %s) %s, %s" % [
				heat + 1, opp["name"], _temper(opp), _family(opp), _key_stats(opp, event), _pct(est["heats"][heat])], 14, DIM, box)
		var enter := _start_cup.bind(mon, event)
		if tier["lethal"]:
			enter = go.bind("cup_confirm", {"id": mon["id"], "event": event, "est": est["cup"]})
		_button("Enter the %s %s" % [tier["name"], Data.EVENTS[event]["name"]], enter, box)
	_button("Back", go.bind("monster", mon["id"]))


func _cup_confirm(mon: Dictionary, event: String, est: float) -> void:
	var tier = Data.TIERS[mon["tier"]]
	_label("Risk %s?" % mon["name"], 24)
	content.add_child(MonsterView.new(Monsters.look(mon), 150.0))
	_label("%s %s. Estimated win chance: %s." % [tier["name"], Data.EVENTS[event]["name"], _pct(est)])
	if Career.is_protected(Game.state, mon):
		_label("Your first monster is still protected. A loss will only injure it.", 16, GOOD)
	elif Monsters.has_trait(mon, "deathless_lineage"):
		_label("Deathless Lineage will save it from one lethal loss.", 16, GOOD)
	else:
		_label("If it loses a heat, %s goes to the Heap. There is no undo." % mon["name"], 16, WARN)
	_button("Enter the cup", _start_cup.bind(mon, event))
	_button("Not today", go.bind("cup", mon["id"]))


func _start_cup(mon: Dictionary, event: String) -> void:
	Career.start_cup(Game.state, mon, event)
	stance_choice = Cups.default_stance(event)
	jelly_choice = false
	go("heat")


func _heat() -> void:
	var s: Dictionary = Game.state
	var cup: Dictionary = s["cup"]
	var mon: Dictionary = Game.mon(cup["mon"])
	var event: String = cup["event"]
	var opp := Cups.opponent(cup["tier"], event, cup["heat"], cup["seed"])
	if not Cups.stances(event).has(stance_choice):
		stance_choice = Cups.default_stance(event)
	_label("%s: heat %d of %d" % [Career.cup_name(cup), cup["heat"] + 1, Data.HEATS], 22)
	_card(Monsters.look(mon), [mon["name"], _key_stats(mon, event), _trait_names(mon)])
	_label("versus", 14, DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card(Monsters.look(opp), ["%s · %s · %s" % [opp["name"], _family(opp), _temper(opp)], _key_stats(opp, event), _trait_names(opp)])
	_label("Strategy:", 15, DIM)
	var row := _row()
	var options: Dictionary = Cups.stances(event)
	for id in options:
		var b := _button(options[id], func():
			stance_choice = id
			refresh(), row)
		b.toggle_mode = true
		b.button_pressed = stance_choice == id
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
	if s["jelly"] > 0:
		var check := CheckBox.new()
		check.text = "Use an Energy Jelly (+10%% to all stats this heat, %d left)" % s["jelly"]
		check.button_pressed = jelly_choice
		check.toggled.connect(func(on: bool): jelly_choice = on)
		content.add_child(check)
	else:
		jelly_choice = false
	_button("Start the heat", func():
		if jelly_choice:
			s["jelly"] -= 1
		var ctx := Cups.heat_ctx(cup["tier"], cup["heat"], jelly_choice)
		jelly_choice = false
		_start_match("%s: heat %d" % [Career.cup_name(cup), cup["heat"] + 1], event, mon, opp, ctx, stance_choice, _heat_done))


func _heat_done(won: bool) -> void:
	var s: Dictionary = Game.state
	var mon: Dictionary = Game.mon(s["cup"]["mon"])
	var cup_name := Career.cup_name(s["cup"])
	if won:
		var res := Career.heat_won(s, mon, Game.rng)
		res["id"] = mon["id"]
		res["cup_name"] = cup_name
		if res["cup_won"]:
			go("cup_won", res)
		else:
			message = "Heat won! " + res["whisper"]
			go("heat")
	else:
		var res := Career.heat_lost(s, mon, Game.rng)
		res["look"] = Monsters.look(mon)
		go("cup_lost", res)


func _cup_won(res: Dictionary) -> void:
	var mon: Dictionary = Game.mon(res["id"])
	_label("%s won the %s!" % [mon["name"], res["cup_name"]], 24, GOOD)
	content.add_child(MonsterView.new(Monsters.look(mon), 150.0))
	_label("Rewards: %s." % res["rewards"])
	if res["whisper"] != "":
		_label(res["whisper"], 16, GOOD)
	if res["champion"]:
		_label("That is the top of the ladder in this build. %s retires a champion." % mon["name"])
		_button("To the Sanctuary", func():
			message = Career.retire(Game.state, mon)
			go("garden"))
		return
	_label("Retire now and bank it, or advance to the %s?" % _tier_text(mon["tier"]))
	_button("Advance: keep training for the %s" % _tier_text(mon["tier"]), go.bind("monster", mon["id"]))
	_button("Retire to the Sanctuary (safe forever)", func():
		message = Career.retire(Game.state, mon)
		go("garden"))


func _cup_lost(res: Dictionary) -> void:
	var dead: bool = res["outcome"] == "dead"
	_label("Gone to the Heap" if dead else "A loss", 24, WARN)
	var view := MonsterView.new(res["look"], 150.0)
	if dead:
		view.modulate = Color(0.6, 0.6, 0.65)
	content.add_child(view)
	_label(res["text"])
	if dead:
		_label(res["epitaph"], 16, DIM)
		_button("Visit the Memorial Grove", go.bind("grove"))
	_button("Back to the garden", go.bind("garden"))


func _fusion() -> void:
	var s: Dictionary = Game.state
	var pool := Fusion.eligible(s)
	_label("Fusion", 22)
	_label("Two monsters go in and are used up. One egg comes out. It always works, but the egg can come out worse than its parents.", 15, DIM)
	var a = Game.mon(fuse_a)
	var b = Game.mon(fuse_b)
	if a == null or not pool.has(a):
		fuse_a = 0
		a = null
	if b == null or not pool.has(b) or fuse_b == fuse_a:
		fuse_b = 0
		b = null
	_monster_picker(fuse_a, fuse_b, "First parent", pool, func(id: int):
		fuse_a = id
		refresh())
	_monster_picker(fuse_b, fuse_a, "Second parent", pool, func(id: int):
		fuse_b = id
		refresh())
	if a == null or b == null:
		return
	fuse_cat = clampi(fuse_cat, 0, mini(Fusion.MAX_CATALYSTS, s["embers"]))
	var p := Fusion.preview(a, b, fuse_cat)
	_label("Stability: %d%%" % p["stability"], 20)
	_label("If the stability roll fails, the egg gets one Flawed trait.", 14, DIM)
	if a["family"] == b["family"]:
		_label("Family: %s" % _family(a), 16)
	else:
		_label("Family: %s %d%% / %s %d%%" % [
			_family(a), int(round(p["family_a"] * 100.0)), _family(b), int(round((1.0 - p["family_a"]) * 100.0))], 16)
	var grades := []
	for stat in Data.STATS:
		var g: Array = p["grades"][stat]
		grades.append("%s %s" % [Data.STAT_SHORT[stat], Data.GRADES[g[0]] if g[0] == g[1] else "%s-%s" % [Data.GRADES[g[0]], Data.GRADES[g[1]]]])
	_label("Grades: " + "   ".join(grades), 15)
	_label("60%% the better grade, 40%% the worse. %d%% per stat to land one grade above both." % int(round(p["up_chance"] * 100.0)), 14, DIM)
	for pair in p["traits"]:
		_label("%s: %d%% to pass on" % [Data.TRAITS[pair[0]]["name"], int(pair[1] * 100.0)], 15)
	_label("Lineage: %.1f wins carried over · generation %d" % [p["lineage"], p["generation"]], 14, DIM)
	var row := _row()
	_button("-", func():
		fuse_cat -= 1
		refresh(), row, fuse_cat <= 0)
	_label("Soul Embers used: %d (you have %d). Each adds +10%% stability." % [fuse_cat, s["embers"]], 14, null, row)
	_button("+", func():
		fuse_cat += 1
		refresh(), row, fuse_cat >= mini(Fusion.MAX_CATALYSTS, s["embers"]))
	if s["eggs"].size() >= Data.NURSERY_SLOTS:
		_label("The nursery is full. Hatch an egg first.", 15, WARN)
	else:
		_button("Fuse %s and %s" % [a["name"], b["name"]], go.bind("fusion_confirm"))


func _fusion_confirm() -> void:
	var a = Game.mon(fuse_a)
	var b = Game.mon(fuse_b)
	if a == null or b == null:
		go("fusion")
		return
	_label("Fuse %s and %s?" % [a["name"], b["name"]], 24)
	var row := _row()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(MonsterView.new(Monsters.look(a), 130.0))
	row.add_child(MonsterView.new(Monsters.look(b), 130.0))
	_label("Both are used up for good. Stability: %d%%." % Fusion.stability(a, b, fuse_cat), 16, WARN)
	_button("Fuse them", func():
		var egg := Fusion.fuse(Game.state, a, b, fuse_cat, Game.rng)
		message = "The fusion %s. A new egg waits in the nursery." % ("held steady" if egg["stable"] else "wobbled: the egg is Flawed")
		fuse_a = 0
		fuse_b = 0
		fuse_cat = 0
		go("garden"))
	_button("Not yet", go.bind("fusion"))


func _sanctuary() -> void:
	_label("Sanctuary", 22)
	var retirees := Monsters.with_status(Game.state, "retired")
	if retirees.is_empty():
		_label("No retirees yet. Monsters that retire live here, safe forever.", 15, DIM)
	for mon in retirees:
		var best := "never won a cup"
		if mon["highest_cup"] >= 0:
			best = "best cup: %s" % Data.TIERS[mon["highest_cup"]]["name"]
		_card(Monsters.look(mon), [
			"%s · %s · %s" % [mon["name"], _family(mon), _temper(mon)],
			"%d wins · %s" % [mon["wins"], best],
			"Coaches %s · %s" % [Monsters.best_stat(mon).capitalize(), _trait_names(mon)],
		])


func _grove() -> void:
	_label("Memorial Grove", 22)
	var stones: Array = Game.state["grove"]
	if stones.is_empty():
		_label("No gravestones yet. The Heap is patient.", 15, DIM)
	for i in range(stones.size() - 1, -1, -1):
		var stone: Dictionary = stones[i]
		_card(stone["look"], [stone["epitaph"], stone["about"], "Day %d" % stone["day"]])


func _market() -> void:
	var s: Dictionary = Game.state
	_label("Breeder's Market", 22)
	_label("Renown: %s. The exact number stays hidden; winners make every new egg a little luckier." % Renown.title(s["renown"]), 15, DIM)
	var items := {
		"food": "%d food" % Data.FOOD_PER_BUY,
		"egg": "A mystery egg",
		"jelly": "An Energy Jelly (+10% for one heat)",
	}
	for item in items:
		_button("%s: %d coins" % [items[item], Data.PRICES[item]], func():
			message = Game.buy(item)
			refresh(), null, s["coins"] < Data.PRICES[item])
	_button("Start over (wipes the save)", go.bind("wipe_confirm"))


func _wipe_confirm() -> void:
	_label("Wipe the save and start over?", 22, WARN)
	_button("Wipe it", func():
		Game.new_game()
		go("garden"))
	_button("Keep playing", go.bind("market"))


# --- match playback --------------------------------------------------------

func _start_match(title: String, event: String, mon: Dictionary, opp: Dictionary, ctx: Dictionary, stance: String, done: Callable) -> void:
	screen = "match"
	_clear()
	nav.visible = false
	_label(title, 20)
	match_event = event
	match_view = MatchView.new()
	match_view.event = event
	content.add_child(match_view)
	sim = Cups.make_sim(event, mon, opp, ctx, stance, Game.rng.randi())
	match_view.sim = sim
	var row := _row()
	cheer_btn = _button("", _cheer, row)
	cheer_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if event == "brawl":
		for id in BrawlSim.STANCES:
			var b := _button(BrawlSim.STANCES[id], func(): sim.set_stance(0, id), row)
			b.add_theme_font_size_override("font_size", 14)
	match_log = _label("", 15)
	match_lines = ["%s against %s. Go!" % [mon["name"], opp["name"]]]
	match_accum = 0.0
	match_over = false
	match_done = done
	_update_match()


func _cheer() -> void:
	var ev: Dictionary = sim.cheer(0)
	if not ev.is_empty():
		_log_events([ev])
	_update_match()


func _log_events(events: Array) -> void:
	for ev in events:
		if ev["type"] == "hit":
			match_view.flash[1 - ev["who"]] = 0.25
		match_lines.append(sim.describe(ev))
	while match_lines.size() > 7:
		match_lines.pop_front()


func _update_match() -> void:
	cheer_btn.text = "Cheer! (%d left)" % sim.cheers[0]
	cheer_btn.disabled = match_over or sim.cheers[0] <= 0
	match_log.text = "\n".join(match_lines)


func _process(delta: float) -> void:
	if sim == null or match_over:
		return
	match_accum += delta
	var interval: float = sim.dt if match_event == "sprint" else 0.7
	while match_accum >= interval and not sim.finished:
		match_accum -= interval
		_log_events(sim.step())
	if sim.finished:
		match_over = true
		var won: bool = sim.winner == 0
		_button("Continue", func(): match_done.call(won))
	_update_match()


# --- smoke test ------------------------------------------------------------
# godot --path game -- --smoke --shots=/some/dir
# Plays through the main screens on a throwaway save and saves a PNG of each.

var _shots := ""


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if _shots != "":
		get_viewport().get_texture().get_image().save_png(_shots.path_join(shot_name + ".png"))
	print("smoke: ", shot_name)


func _play_out() -> void:
	sim.auto = true
	while not match_over:
		await get_tree().process_frame


func _smoke() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.trim_prefix("--shots=")
	var s: Dictionary = Game.state
	await _shot("01_starter")
	_pick_starter("skimmer")
	var mon: Dictionary = Game.active()[0]
	for i in 12:
		for k in 2:
			Garden.train(s, mon, "sprint_track", Game.rng)
		Garden.rest(s, mon)
		Garden.end_day(s, Game.rng)
	s["jelly"] = 1
	go("monster", mon["id"])
	await _shot("02_monster")
	go("garden")
	await _shot("03_garden")
	go("cup", mon["id"])
	await _shot("04_cup")
	_start_cup(mon, "sprint")
	await _shot("05_heat")
	Engine.time_scale = 6.0
	var cup: Dictionary = s["cup"]
	_start_match("Smoke race", "sprint", mon, Cups.opponent(0, "sprint", 0, cup["seed"]), {}, "even", _heat_done)
	await get_tree().create_timer(6.0).timeout
	await _shot("06_race")
	await _play_out()
	s["cup"] = {}
	_start_match("Smoke brawl", "brawl", mon, Cups.opponent(0, "brawl", 0, mon["cup_seed"]), {}, "balanced", func(_won): pass)
	await get_tree().create_timer(6.0).timeout
	await _shot("07_brawl")
	await _play_out()
	Engine.time_scale = 1.0
	var second := Game.hatch(Monsters.new_egg("smoke", "mulchkin"))
	fuse_a = mon["id"]
	fuse_b = second["id"]
	go("fusion")
	await _shot("08_fusion")
	Career.start_cup(s, second, "brawl")
	s["cup"]["tier"] = 1
	var lost := Career.heat_lost(s, second, Game.rng)
	lost["look"] = Monsters.look(second)
	go("cup_lost", lost)
	await _shot("09_cup_lost")
	go("grove")
	await _shot("10_grove")
	var third := Game.hatch(Monsters.new_egg("smoke", "heapling"))
	print("smoke: ", Garden.forage(s, third, Game.rng))
	Career.start_cup(s, third, "sprint")
	var won := {}
	var won_name := Career.cup_name(s["cup"])
	for i in Data.HEATS:
		won = Career.heat_won(s, third, Game.rng)
	won["id"] = third["id"]
	won["cup_name"] = won_name
	go("cup_won", won)
	await _shot("11_cup_won")
	print("smoke: ", Career.retire(s, third))
	mon["coach"] = third["id"]
	go("sanctuary")
	await _shot("12_sanctuary")
	go("market")
	await _shot("13_market")
	fuse_a = mon["id"]
	fuse_b = third["id"]
	go("fusion_confirm")
	await _shot("14_fusion_confirm")
	var egg := Fusion.fuse(s, mon, third, 0, Game.rng)
	var child := Game.hatch(egg)
	go("monster", child["id"])
	await _shot("15_fused_child")
	assert(Game.load_game() and Game.state["monsters"].size() == s["monsters"].size())
	print("smoke: OK")
	get_tree().quit()
