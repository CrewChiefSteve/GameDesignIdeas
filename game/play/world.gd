extends Control
## The interactive garden: the whole greybox on one live screen.
## Drag monsters onto stations, drag food and the ball onto monsters, tap things.
## Every rule lives in sim/; this file only turns pointer input into those calls.

const BASE_W := 540.0
const BASE_H := 960.0
# Layout: the garden fills the screen. Positions are authored for the base size
# and spread by K (across) and KY (down) in _layout(); art keeps its size. When
# the size setting leaves too little height for that, the stations move into the
# three rows of COMPACT and the heap shrinks by HEAP_S to fit its sky.
var W := BASE_W
var H := BASE_H
var K := 1.0
var KY := 1.0
var CARD_Y := 795.0
var HORIZON := 330.0
var FIELD := Rect2(125, 410, 290, 280)
var FOOD_RECT := Rect2(398, 803, 62, 62)
var BALL_RECT := Rect2(466, 803, 62, 62)
var HEAP := Vector2(270, 300)
var HEAP_S := 1.0
var compact := false
var STARTER_X := [160.0, 270.0, 380.0]
var prop_pos := {}
# Kinds of text, by their name in the "menus" theme scope.
const TEXT := "text"
const WARN := "warn"
const GOOD := "good"
const DIM := "dim"
const SQUEAKS := ["meep!", "bwip!", "nyeh!", "pwee!", "blorp!", "eep!"]
const BOND_WORDS := ["wary", "warming up", "friendly", "close", "devoted"]
# id: [position, tap radius, label, hint]
const PROPS := {
	"grove": [Vector2(72, 292), 46.0, "Memorial Grove", ""],
	"gate": [Vector2(452, 372), 52.0, "Cup gate", "Drag a monster here to enter its next cup."],
	"hut": [Vector2(100, 402), 40.0, "Sanctuary", ""],
	"cart": [Vector2(212, 392), 46.0, "Market", ""],
	"tent": [Vector2(338, 392), 46.0, "Daily Fair", "Drag a monster here to play today's fair game for a prize."],
	"heavy_bag": [Vector2(62, 512), 44.0, "Heavy bag", "Trains Power, and a little Stamina."],
	"long_haul": [Vector2(62, 608), 44.0, "Long haul", "Trains Stamina, and a little Power."],
	"puzzle_box": [Vector2(62, 700), 44.0, "Puzzle box", "Trains Wits, and a little Agility."],
	"hop_course": [Vector2(478, 500), 44.0, "Hop course", "Trains Agility, and a little Speed."],
	"sprint_track": [Vector2(478, 600), 44.0, "Sprint track", "Trains Speed, and a little Stamina."],
	"bed": [Vector2(478, 700), 44.0, "Nap spot", "Rest here to clear Fatigue."],
	"bush": [Vector2(160, 768), 44.0, "Forage bush", "Forage here for food, coins and sometimes an egg."],
	"nest": [Vector2(270, 772), 44.0, "Nest", ""],
	"pot": [Vector2(385, 768), 44.0, "Fusion bin", "Drop two monsters in to fuse them into one egg."],
}
# id: [share of the width, row: 0 back, 1 middle, 2 front]
const COMPACT := {
	"grove": [0.1, 0], "hut": [0.28, 0], "cart": [0.5, 0], "tent": [0.72, 0], "gate": [0.9, 0],
	"puzzle_box": [0.08, 1], "hop_course": [0.92, 1],
	"long_haul": [0.07, 2], "heavy_bag": [0.21, 2], "bush": [0.355, 2], "nest": [0.5, 2],
	"pot": [0.645, 2], "bed": [0.79, 2], "sprint_track": [0.93, 2],
}

var actors: Node2D
var creatures := {}
var floaters: Array = []
var processions: Array = []
var selected_id := -1
var pot_id := -1
var press_c: Creature
var press_prop := ""
var press_pos := Vector2.ZERO
var press_card := false
var dragging := false
var drag_item := ""
var hover_prop := ""
var pointer := Vector2(270, 500)
var t := 0.0
var toast := ""
var toast_t := 0.0
var night := 0.0
var night_done := false
var crack := 0
var wobble := 0.0
var starter_order: Array = []
var modal: ColorRect
var end_btn: Button
var size_btn: Button
var fit_modal := Callable()
var stance_choice := ""
var jelly_choice := false
var fuse_cat := 0
var dig_pop := {}  # Heap Dig: mound index -> time it was dug, for the pop
const DIG_CELL := Vector2(140, 104)


func _ready() -> void:
	_style_menus()
	ThemeSwitcher.changed.connect(_style_menus)
	for id in PROPS:
		prop_pos[id] = PROPS[id][0]
	actors = Node2D.new()
	actors.y_sort_enabled = true
	add_child(actors)
	for id in PROPS:
		actors.add_child(Prop.new(id, prop_pos[id], _paint_prop))
	actors.add_child(Prop.new("starter", Vector2(270, 600), _paint_prop))
	add_child(Painter.new(_paint_hud))
	end_btn = Button.new()
	end_btn.text = "End day"
	end_btn.position = Vector2(398, 878)
	end_btn.size = Vector2(130, 66)
	end_btn.pressed.connect(_end_day)
	add_child(end_btn)
	size_btn = Button.new()
	size_btn.tooltip_text = "Display"
	size_btn.flat = true
	size_btn.size = Vector2(42, 42)
	size_btn.focus_mode = Control.FOCUS_NONE
	size_btn.draw.connect(_draw_size_btn)
	size_btn.pressed.connect(_display_panel)
	add_child(size_btn)
	add_child(Painter.new(_paint_fx))
	get_viewport().size_changed.connect(_layout)
	_layout()
	starter_order = Data.FAMILIES.keys()
	starter_order.shuffle()
	_sync()
	if not Game.state["starter_done"]:
		_toast("Three eggs sit steaming at the foot of the Great Heap. They look identical. Tap one.", 60.0)
	elif not Game.state["cup"].is_empty():
		_heat_panel.call_deferred("")
	if OS.get_cmdline_user_args().has("--smoke"):
		_smoke.call_deferred()


func _process(d: float) -> void:
	t += d
	toast_t = maxf(0.0, toast_t - d)
	wobble = maxf(0.0, wobble - d)
	for f in floaters:
		f["t"] -= d
		f["pos"] += Vector2(0, -22.0 * d)
	floaters = floaters.filter(func(f): return f["t"] > 0.0)
	for p in processions:
		p["p"] += d / 7.0
		if p["p"] >= 1.0:
			_float(HEAP + Vector2(0, -150.0 * HEAP_S), "The Heap remembers %s" % p["name"])
	processions = processions.filter(func(p): return p["p"] < 1.0)
	if night > 0.0:
		night -= d
		if night <= 1.0 and not night_done:
			night_done = true
			var news := Garden.end_day(Game.state, Game.rng)
			_sync()
			var note := Game.ensure_playable()
			if note != "":
				news.append(note)
			_toast("Day %d. %s" % [Game.state["day"], " ".join(news)], 5.0)
			Game.save()
	size_btn.disabled = night > 0.0
	end_btn.disabled = night > 0.0 or not Game.state["starter_done"]
	queue_redraw()


# --- helpers ---------------------------------------------------------------

func _ui(key: String) -> Color:
	return Themes.color("menus", key)


## Builds the look of panels, labels and buttons. Runs again when the theme
## changes, which also repaints whatever panel is open.
func _style_menus() -> void:
	var look := Theme.new()
	look.default_font_size = 17
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = _ui("button" if state == "normal" else "button_" + state)
		sb.set_corner_radius_all(10)
		sb.set_content_margin_all(8)
		look.set_stylebox(state, "Button", sb)
	var words := _ui("button_text")
	look.set_color("font_color", "Button", words)
	look.set_color("font_hover_color", "Button", words.lerp(_ui(TEXT), 0.6))
	look.set_color("font_focus_color", "Button", words.lerp(_ui(TEXT), 0.6))
	look.set_color("font_pressed_color", "Button", _ui(TEXT))
	look.set_color("font_hover_pressed_color", "Button", _ui(TEXT))
	look.set_color("font_disabled_color", "Button", Color(words, 0.5))
	look.set_color("font_color", "LineEdit", words)
	look.set_color("font_color", "Label", _ui(TEXT))
	for kind in [WARN, GOOD, DIM]:
		look.set_type_variation(kind, "Label")
		look.set_color("font_color", kind, _ui(kind))
	var panel_box := StyleBoxFlat.new()
	panel_box.bg_color = _ui("panel")
	panel_box.set_corner_radius_all(14)
	panel_box.set_border_width_all(2)
	panel_box.border_color = _ui("panel_edge")
	look.set_stylebox("panel", "PanelContainer", panel_box)
	theme = look
	if modal != null:
		modal.color = _ui("shade")


## Fits the garden to the screen and re-places everything. Called at start and
## whenever the screen changes (rotation, folding).
func _layout() -> void:
	var view := get_viewport_rect().size
	var old_k := K
	var old_ky := KY
	var old_field := FIELD
	var was_compact := compact
	W = maxf(BASE_W, view.x)
	H = maxf(ScreenSize.LEAST.y, view.y)
	K = W / BASE_W
	CARD_Y = H - 165.0
	KY = CARD_Y / 795.0
	HORIZON = 330.0 * KY
	compact = KY < 0.85
	if compact:
		HORIZON = 54.0 + (CARD_Y - 54.0) * 0.33
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(W, H)
	FIELD = Rect2(125.0 * K, 410.0 * KY, 290.0 * K, 280.0 * KY)
	HEAP = Vector2(W / 2.0, HORIZON - 30.0)
	HEAP_S = clampf((HORIZON - 62.0) / 200.0, 0.3, 1.0) if compact else 1.0
	FOOD_RECT = Rect2(W - 142.0, CARD_Y + 8.0, 62, 62)
	BALL_RECT = Rect2(W - 74.0, CARD_Y + 8.0, 62, 62)
	STARTER_X = [W / 2.0 - 110.0, W / 2.0, W / 2.0 + 110.0]
	end_btn.position = Vector2(W - 142.0, CARD_Y + 83.0)
	for id in PROPS:
		prop_pos[id] = PROPS[id][0] * Vector2(K, KY)
	if compact:
		var front := CARD_Y - 24.0
		var back := HORIZON + 40.0
		for id in COMPACT:
			prop_pos[id] = Vector2(W * COMPACT[id][0], lerpf(back, front, COMPACT[id][1] / 2.0))
		FIELD = Rect2(W * 0.22, back + 50.0, W * 0.56, maxf(20.0, front - back - 110.0))
	size_btn.position = Vector2(W - 46.0, 58.0 if compact or ScreenSize.short(H) else 114.0)
	var grow := Vector2(K / old_k, KY / old_ky)
	for node in actors.get_children():
		if node is Prop:
			node.position = Vector2(W / 2.0, 600.0 * KY) if node.id == "starter" else prop_pos[node.id]
		elif node is Creature:
			node.bounds = FIELD
			if compact or was_compact:
				# The two arrangements don't line up, so keep its place in the field.
				for at in ["position", "target", "anchor"]:
					node.set(at, FIELD.position + (node.get(at) - old_field.position) / old_field.size * FIELD.size)
			else:
				node.position *= grow
				node.target *= grow
				node.anchor *= grow
	if fit_modal.is_valid():
		fit_modal.call()


func _toast(text: String, secs := 4.5) -> void:
	toast = text
	toast_t = secs


## Outlined text over the garden. It keeps the Classic colours in every theme,
## since the outline is always dark.
func _float(pos: Vector2, text: String, kind := TEXT) -> void:
	floaters.append({"pos": pos, "text": text, "color": Themes.BASE["menus"][kind], "t": 2.6})


func _sync() -> void:
	var alive := {}
	for m in Game.state["monsters"]:
		if m["status"] == "active" or m["status"] == "retired":
			alive[m["id"]] = true
			if not creatures.has(m["id"]):
				var at := FIELD.position + Vector2(randf() * FIELD.size.x, randf() * FIELD.size.y)
				var c := Creature.new(m, at, FIELD)
				actors.add_child(c)
				creatures[m["id"]] = c
	for id in creatures.keys():
		if not alive.has(id):
			creatures[id].queue_free()
			creatures.erase(id)
	if not creatures.has(selected_id):
		selected_id = -1
	if not creatures.has(pot_id):
		pot_id = -1


func _select(c: Creature) -> void:
	selected_id = c.mon["id"] if c != null else -1
	for id in creatures:
		creatures[id].selected = id == selected_id


func _creature_at(p: Vector2, exclude: Creature = null) -> Creature:
	var best: Creature = null
	for id in creatures:
		var c: Creature = creatures[id]
		if c != exclude and c.hit(p) and (best == null or c.position.y > best.position.y):
			best = c
	return best


func _prop_at(p: Vector2) -> String:
	var best := ""
	var best_d := INF
	for id in PROPS:
		var d := p.distance_to(prop_pos[id] + Vector2(0, -22))
		if d < PROPS[id][1] and d < best_d:
			best = id
			best_d = d
	return best


func _family(mon: Dictionary) -> String:
	return Data.FAMILIES[mon["family"]]["name"]


func _temper(mon: Dictionary) -> String:
	return Data.TEMPERAMENTS[mon["temperament"]]


func _tier_text(tier: int) -> String:
	var tier_data = Data.TIERS[tier]
	return "%s cup (%s)" % [tier_data["name"], "lethal" if tier_data["lethal"] else "safe"]


func _pct(p: float) -> String:
	return "about %d%%" % int(round(p * 100.0))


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


# --- pointer input ---------------------------------------------------------

func _gui_input(ev: InputEvent) -> void:
	if night > 0.0:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		pointer = ev.position
		if ev.pressed:
			_press(ev.position)
		else:
			_release(ev.position)
	elif ev is InputEventMouseMotion:
		pointer = ev.position
		_move(ev.position)


func _press(p: Vector2) -> void:
	press_c = null
	press_prop = ""
	press_card = false
	dragging = false
	if not Game.state["starter_done"]:
		for i in 3:
			if Rect2(STARTER_X[i] - 40.0, 600.0 * KY - 80.0, 80, 100).has_point(p):
				_pick_starter(i)
		return
	if FOOD_RECT.has_point(p):
		drag_item = "food"
	elif BALL_RECT.has_point(p):
		drag_item = "ball"
	elif p.y > CARD_Y:
		press_card = true
	else:
		press_c = _creature_at(p)
		press_pos = p
		if press_c == null:
			press_prop = _prop_at(p)


func _move(p: Vector2) -> void:
	if press_c != null and not dragging and p.distance_to(press_pos) > 10.0 and press_c.state != "busy":
		dragging = true
		press_c.state = "held"
		_select(press_c)
	if dragging:
		press_c.position = p + Vector2(0, 24)
		hover_prop = _prop_at(p)


func _release(p: Vector2) -> void:
	if drag_item != "":
		var item := drag_item
		drag_item = ""
		var c := _creature_at(p)
		if c != null:
			_give(c, item)
		else:
			_toast("Drag the %s onto a monster." % item, 2.5)
	elif press_card:
		if creatures.has(selected_id):
			_detail_panel(creatures[selected_id].mon)
	elif press_c != null:
		var c := press_c
		if dragging:
			c.state = "idle"
			c.timer = 1.5
			var prop := _prop_at(p)
			var other := _creature_at(p, c)
			if prop != "":
				_drop(c, prop)
			elif other != null:
				_drop_on(c, other)
			if c.state != "busy":
				c.position = c.position.clamp(FIELD.position, FIELD.end)
				c.hop(90.0)
		else:
			_select(c)
			c.hop(140.0)
			c.say("heart" if c.mon["mood"] >= 2 else "...")
			_float(c.position + Vector2(0, -80), SQUEAKS.pick_random())
	elif press_prop != "":
		if _prop_at(p) == press_prop:
			_tap_prop(press_prop)
	else:
		_select(null)
	press_c = null
	press_prop = ""
	press_card = false
	dragging = false
	hover_prop = ""


func _why_not(c: Creature) -> void:
	var mon := c.mon
	c.say("sweat")
	if mon["injured_days"] > 0:
		_toast("%s is injured for %d more days. Let it rest and end the day." % [mon["name"], mon["injured_days"]])
	else:
		_toast("%s is out of actions for today. Tap End day." % mon["name"])


func _give(c: Creature, item: String) -> void:
	var mon := c.mon
	var s: Dictionary = Game.state
	_select(c)
	if c.is_retired():
		c.say("heart")
		_toast("%s is retired and only wants naps." % mon["name"], 2.5)
	elif c.state == "busy":
		pass
	elif item == "food":
		if s["food"] <= 0:
			_toast("No food left. Forage at the bush or visit the market.")
		elif mon["fed_today"]:
			c.say("...")
			_float(c.position + Vector2(0, -80), "full!")
		else:
			var msg := Garden.feed(s, mon, Game.rng)
			c.busy("eat", c.position, 1.1, _float.bind(c.position + Vector2(0, -80), msg, GOOD))
	elif not Garden.can_act(mon):
		_why_not(c)
	else:
		var msg := Garden.play(s, mon)
		c.say("heart", 1.6)
		c.busy("play", c.position, 1.4, _float.bind(c.position + Vector2(0, -80), msg, GOOD))
	Game.save()


func _drop(c: Creature, prop: String) -> void:
	var mon := c.mon
	var s: Dictionary = Game.state
	var at: Vector2 = prop_pos[prop] + Vector2(34.0 if prop_pos[prop].x < W / 2.0 else -34.0, 12)
	if prop == "pot":
		_pot_drop(c)
	elif c.is_retired():
		_toast("%s is retired. Drop it on a trainee to coach, or in the fusion bin." % mon["name"])
	elif prop == "tent":
		_fair_drop(c)
	elif Data.DRILLS.has(prop):
		if not Garden.can_act(mon):
			_why_not(c)
			return
		var msg := Garden.train(s, mon, prop, Game.rng)
		var hurt: bool = mon["injured_days"] > 0
		c.busy("train", at, 1.5, _float.bind(at + Vector2(0, -80), msg, WARN if hurt else GOOD))
	elif prop == "bed":
		if mon["ap"] < 1:
			_why_not(c)
			return
		var msg := Garden.rest(s, mon)
		c.say("zz", 1.8)
		c.busy("rest", at, 1.8, _float.bind(at + Vector2(0, -80), msg, GOOD))
	elif prop == "bush":
		if not Garden.can_act(mon):
			_why_not(c)
			return
		var msg := Garden.forage(s, mon, Game.rng)
		c.busy("forage", prop_pos[prop] + Vector2(0, 6), 1.5, _float.bind(at + Vector2(0, -80), msg, GOOD))
	elif prop == "gate":
		if Career.can_enter(mon):
			_cup_panel(mon)
		else:
			_why_not(c)
	elif prop == "hut":
		_retire_panel(mon)
	else:
		_tap_prop(prop)
	Game.save()


func _drop_on(c: Creature, other: Creature) -> void:
	if c.is_retired() and not other.is_retired():
		other.mon["coach"] = c.mon["id"]
		other.say("heart")
		c.say("!")
		_toast("%s now coaches %s: +15%% when it trains %s." % [c.mon["name"], other.mon["name"], Monsters.best_stat(c.mon).capitalize()])
		Game.save()


func _pot_drop(c: Creature) -> void:
	if pot_id == -1:
		pot_id = c.mon["id"]
		c.visible = false
		_toast("%s hops into the fusion bin. Drop in a second monster to see the odds, or tap the bin to let it out." % c.mon["name"], 6.0)
	elif pot_id != c.mon["id"]:
		fuse_cat = 0
		_fusion_panel(creatures[pot_id].mon, c.mon)


func _pot_release() -> void:
	if creatures.has(pot_id):
		var c: Creature = creatures[pot_id]
		c.visible = true
		c.position = prop_pos["pot"] + Vector2(0, -78)
		c.hop(200.0)
	pot_id = -1


func _tap_prop(prop: String) -> void:
	match prop:
		"cart":
			_market_panel()
		"grove":
			_grove_panel()
		"hut":
			_sanctuary_panel()
		"nest":
			_tap_nest()
		"tent":
			if Fair.can_play(Game.state):
				_toast("The Daily Fair is open: %s today. Drag a monster here to play. It costs no actions." % Data.FAIR_GAMES[Fair.today(Game.state)]["name"])
			else:
				_toast("The fair is packed up for today. It opens again tomorrow.")
		"pot":
			if pot_id != -1:
				_pot_release()
			else:
				_toast(PROPS[prop][3])
		_:
			_toast(PROPS[prop][3])


func _tap_nest() -> void:
	var s: Dictionary = Game.state
	if s["eggs"].is_empty():
		_toast("The nest is empty. Win cups, forage, or buy an egg at the market.")
	elif not Game.has_free_slot():
		_toast("The garden is full. Retire or fuse a monster first.")
	else:
		crack += 1
		wobble = 0.4
		if crack >= 3:
			crack = 0
			_hatch(Game.hatch(s["eggs"][0]), prop_pos["nest"] + Vector2(0, -70))


func _hatch(mon: Dictionary, at: Vector2) -> void:
	_sync()
	var c: Creature = creatures[mon["id"]]
	c.position = at.clamp(FIELD.position, FIELD.end)
	c.hop(240.0)
	c.say("!")
	_select(c)
	_toast("Crack! Meet %s. Tap its card to rename it." % Monsters.describe(mon), 6.0)


func _pick_starter(i: int) -> void:
	var mon := Game.pick_starter(starter_order[i])
	_hatch(mon, Vector2(STARTER_X[i], 600.0 * KY))
	_toast("Meet %s! Drag it onto a station to train. It gets 3 actions a day. Drag food or the ball onto it too." % Monsters.describe(mon), 9.0)


func _end_day() -> void:
	for id in creatures:
		if creatures[id].state == "busy":
			return
	night = 2.0
	night_done = false


# --- drawing ---------------------------------------------------------------

func _draw() -> void:
	Art.use_ink("overworld")
	draw_rect(Rect2(0, 0, W, HORIZON), Themes.color("overworld", "sky"))
	draw_circle(Vector2(W - 90.0, 100.0 if compact else 110.0 * KY), 34.0, Themes.color("overworld", "sun"))
	for i in 3:
		var cx := fposmod(t * (6.0 + i * 3.0) + i * 210.0 * K, W + 160.0) - 80.0
		var cy := 78.0 + i * 22.0 if compact else (95.0 + i * 38.0) * KY
		for k in 3:
			Art.blob(self, Vector2(cx + k * 22.0, cy - (6.0 if k == 1 else 0.0)), 24.0, 13.0, Themes.color("overworld", "cloud"), 0.0, TAU, 0.0)
	Art.blob(self, Vector2(60, HORIZON + 15.0), 190.0, 90.0, Themes.color("overworld", "hill"), PI, TAU, 0.0)
	Art.blob(self, Vector2(W - 40.0, HORIZON + 15.0), 170.0, 70.0, Themes.color("overworld", "hill"), PI, TAU, 0.0)
	_draw_heap()
	draw_rect(Rect2(0, HORIZON, W, CARD_Y - HORIZON + 5.0), Themes.color("overworld", "ground"))
	Art.blob(self, FIELD.get_center(), 190.0 * K, 165.0 * KY, Themes.color("overworld", "field"), 0.0, TAU, 0.0)
	var grass := Themes.color("overworld", "grass")
	var flowers: Array = Themes.of("overworld", "flowers")
	for k in int(46.0 * K * KY):
		var g := Vector2(15.0 + (k * 97) % int(W - 30.0), HORIZON + 15.0 + (k * 61) % int(CARD_Y - HORIZON - 25.0))
		draw_line(g, g + Vector2(-3, -7), grass, 2.0)
		draw_line(g, g + Vector2(3, -7), grass, 2.0)
		if k % 5 == 0:
			draw_circle(g + Vector2(9, -3), 3.0, flowers[k % flowers.size()])


## The Great Heap: ancient, steaming, slightly sentient. A theme can repaint it,
## make it a cone, light it up and change what rises from it; its eyes, place
## and size stay, so it is always the same character.
func _draw_heap() -> void:
	var heap: Dictionary = Themes.of("overworld", "heap")
	var fill: Color = heap["fill"]
	var foot := HEAP + Vector2(0, 30)
	draw_set_transform(foot * (1.0 - HEAP_S), 0.0, Vector2(HEAP_S, HEAP_S))
	var cone: bool = heap["shape"] == "cone"
	var glow: Color = heap["glow"]
	if glow.a > 0.0:
		for k in 3:
			Art.blob(self, foot, 175.0 + k * 22.0 + sin(t * 1.2) * 6.0, 215.0 + k * 22.0 + sin(t * 1.2) * 6.0, Color(glow, glow.a / 3.0), PI, TAU, 0.0)
	if cone:
		# Three tiers, widest at the bottom, each tucked under the next.
		for k in 3:
			var y := -k * 55.0
			var half := 150.0 - k * 32.0
			var tier := PackedVector2Array([foot + Vector2(-half, y), foot + Vector2(half, y), foot + Vector2(half * 0.3, y - 80.0), foot + Vector2(-half * 0.3, y - 80.0)])
			if k == 2:
				tier = PackedVector2Array([foot + Vector2(-half, y), foot + Vector2(half, y), foot + Vector2(0, y - 85.0)])
			draw_colored_polygon(tier, fill)
			tier.append(tier[0])
			draw_polyline(tier, Art.pen, 3.0, true)
			draw_line(foot + Vector2(-half + 14.0, y - 7.0), foot + Vector2(half - 14.0, y - 7.0), heap["layers"], 3.0, true)
	else:
		Art.blob(self, foot, 150.0, 190.0, fill, PI, TAU, 3.0)
		for k in 4:
			Art.arc(self, foot, 150.0 - k * 26.0, 190.0 - k * 42.0, PI + 0.15, TAU - 0.15, heap["layers"], 3.0)
	var scraps: Array = heap["scraps"]
	for k in 14:
		var a := PI + 0.25 + k * 0.19
		var bit := Vector2(cos(a) * (60.0 + (k * 37) % 70), sin(a) * (70.0 + (k * 53) % 90))
		if cone:
			bit.x *= 0.8 * (1.0 + bit.y / 200.0)
		var col: Color = scraps[k % scraps.size()]
		if heap["twinkle"]:
			col = col.lightened(0.6 * maxf(0.0, sin(t * 1.6 + k * 2.4)))
		Art.blob(self, foot + bit, 6.0, 3.5, col, 0.0, TAU, 1.5)
	Flare.rise(self, HEAP + Vector2(0, -165), Themes.of("overworld", "heap_flare"), t)
	var blink := fmod(t, 5.0) > 4.85
	for side: float in [-1.0, 1.0]:
		var eye := HEAP + Vector2(side * 34.0, -95.0)
		if blink:
			draw_line(eye + Vector2(-13, 0), eye + Vector2(13, 0), Art.INK, 3.0, true)
		else:
			Art.blob(self, eye, 13.0, 15.0, heap["eyes"])
			draw_circle(eye + (pointer - eye).limit_length(260.0) / 260.0 * 6.0, 6.0, Art.INK)
			draw_rect(Rect2(eye + Vector2(-14, -16), Vector2(28, 9)), fill)
	draw_set_transform(Vector2.ZERO)


func _label_prop(ci: CanvasItem, id: String) -> void:
	if hover_prop == id:
		Art.blob(ci, Vector2(0, -20), 52.0, 46.0, Color(1, 1, 0.5, 0.35), 0.0, TAU, 0.0)
		Art.arc(ci, Vector2(0, -20), 52.0, 46.0, 0.0, TAU, Color(1, 1, 0.6), 3.0)
	Art.text(ci, Vector2(0, 17), PROPS[id][2], 12, Color.WHITE, true, Art.INK)


func _paint_prop(ci: Prop, id: String) -> void:
	var s: Dictionary = Game.state
	var wood := Themes.color("overworld", "wood")
	if id == "starter":
		if not s["starter_done"]:
			for i in 3:
				Art.egg(ci, Vector2(STARTER_X[i] - W / 2.0, 0), 1.7, sin(t * 3.0 + i * 2.0) * 0.08)
		return
	Art.blob(ci, Vector2(0, 2), 36.0, 8.0, Color(0, 0, 0, 0.14), 0.0, TAU, 0.0)
	match id:
		"grove":
			Art.blob(ci, Vector2(0, 0), 70.0, 34.0, Themes.color("overworld", "grove"), PI, TAU)
			for i in mini(6, s["grove"].size()):
				var g := Vector2(-42.0 + i * 17.0, -14.0 - (8.0 if i % 2 == 0 else 16.0))
				ci.draw_rect(Rect2(g + Vector2(-5, -12), Vector2(10, 14)), Themes.color("overworld", "stone"))
				Art.blob(ci, g + Vector2(0, -12), 5.0, 5.0, Themes.color("overworld", "stone"), PI, TAU, 0.0)
				ci.draw_rect(Rect2(g + Vector2(-5, -12), Vector2(10, 14)), Art.pen, false, 1.5)
		"gate":
			for side: float in [-1.0, 1.0]:
				ci.draw_rect(Rect2(side * 36.0 - 5.0, -84, 10, 84), wood)
				ci.draw_rect(Rect2(side * 36.0 - 5.0, -84, 10, 84), Art.pen, false, 2.0)
			var bunting: Array = Themes.of("overworld", "bunting")
			for k in 6:
				var x := -30.0 + k * 12.0
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, -80), Vector2(x + 6, -80), Vector2(x, -66.0 + sin(t * 3.0 + k) * 2.0)]), bunting[k % bunting.size()])
			ci.draw_line(Vector2(-36, -80), Vector2(36, -80), Art.pen, 2.0)
			Art.text(ci, Vector2(0, -40), "CUPS", 17, Color(1, 0.9, 0.4), true, Art.INK)
		"hut":
			ci.draw_rect(Rect2(-30, -44, 60, 44), Themes.color("overworld", "hut_wall"))
			ci.draw_rect(Rect2(-30, -44, 60, 44), Art.pen, false, 2.5)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-38, -44), Vector2(38, -44), Vector2(0, -76)]), Themes.color("overworld", "hut_roof"))
			ci.draw_polyline(PackedVector2Array([Vector2(-38, -44), Vector2(0, -76), Vector2(38, -44), Vector2(-38, -44)]), Art.pen, 2.5, true)
			ci.draw_rect(Rect2(-8, -26, 16, 26), wood.darkened(0.2))
		"cart":
			ci.draw_rect(Rect2(-34, -30, 68, 22), wood)
			ci.draw_rect(Rect2(-34, -30, 68, 22), Art.pen, false, 2.5)
			for k in 6:
				ci.draw_rect(Rect2(-36.0 + k * 12.0, -66, 12, 16), Themes.color("overworld", "awning") if k % 2 == 0 else Color.WHITE)
			ci.draw_rect(Rect2(-36, -66, 72, 16), Art.pen, false, 2.5)
			ci.draw_line(Vector2(-32, -50), Vector2(-32, -30), Art.pen, 2.5)
			ci.draw_line(Vector2(32, -50), Vector2(32, -30), Art.pen, 2.5)
			for side: float in [-1.0, 1.0]:
				Art.blob(ci, Vector2(side * 22.0, -4), 8.0, 8.0, Color(0.3, 0.25, 0.22))
			Art.egg(ci, Vector2(-12, -30), 0.5)
			Art.blob(ci, Vector2(12, -36), 7.0, 6.0, Color(0.9, 0.3, 0.3))
		"tent":
			for k in 6:
				var x0 := -36.0 + k * 12.0
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x0, -34), Vector2(x0 + 12.0, -34), Vector2(0, -78)]), Themes.color("overworld", "tent") if k % 2 == 0 else Themes.color("overworld", "canvas"))
			ci.draw_polyline(PackedVector2Array([Vector2(-36, -34), Vector2(0, -78), Vector2(36, -34)]), Art.pen, 2.5, true)
			ci.draw_rect(Rect2(-32, -34, 64, 34), Themes.color("overworld", "canvas"))
			ci.draw_rect(Rect2(-32, -34, 64, 34), Art.pen, false, 2.5)
			ci.draw_rect(Rect2(-9, -26, 18, 26), Color(0.3, 0.22, 0.3))
			ci.draw_line(Vector2(0, -78), Vector2(0, -96), Art.pen, 2.0)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(0, -96), Vector2(0, -86), Vector2(14.0 + sin(t * 4.0) * 2.0, -91)]), Color(1.0, 0.8, 0.25))
			if s["starter_done"] and Fair.can_play(s):
				var bob := absf(sin(t * 3.0)) * 6.0
				ci.draw_circle(Vector2(30, -70.0 - bob), 11.0, Color(1.0, 0.85, 0.25))
				ci.draw_arc(Vector2(30, -70.0 - bob), 11.0, 0.0, TAU, 20, Art.pen, 2.0, true)
				Art.text(ci, Vector2(30, -64.0 - bob), "!", 17, Art.INK)
		"heavy_bag":
			ci.draw_line(Vector2(-22, 0), Vector2(-22, -84), wood, 6.0)
			ci.draw_line(Vector2(-22, -84), Vector2(12, -84), wood, 6.0)
			var sway := sin(t * 2.0) * 4.0
			ci.draw_line(Vector2(10, -84), Vector2(10 + sway, -66), Art.pen, 2.0)
			Art.blob(ci, Vector2(10 + sway * 1.6, -42), 13.0, 25.0, Color(0.8, 0.35, 0.3))
		"long_haul":
			Art.blob(ci, Vector2(-4, -22), 26.0, 22.0, Themes.color("overworld", "boulder"))
			ci.draw_line(Vector2(18, -18), Vector2(38, -4), wood.darkened(0.2), 4.0)
			Art.arc(ci, Vector2(-8, -26), 12.0, 9.0, PI, TAU, Color(0.5, 0.5, 0.54), 2.0)
		"puzzle_box":
			ci.draw_rect(Rect2(-20, -40, 40, 40), Color(0.5, 0.45, 0.8))
			ci.draw_rect(Rect2(-20, -40, 40, 40), Art.pen, false, 2.5)
			Art.text(ci, Vector2(0, -11), "?", 26, Color(1, 0.95, 0.5), true, Art.INK)
		"hop_course":
			for k in 3:
				var hgt := 14.0 + k * 12.0
				ci.draw_rect(Rect2(-32.0 + k * 22.0, -hgt, 18, hgt), wood)
				ci.draw_rect(Rect2(-32.0 + k * 22.0, -hgt, 18, hgt), Art.pen, false, 2.0)
				Art.blob(ci, Vector2(-23.0 + k * 22.0, -hgt), 9.0, 3.5, wood.lightened(0.3), 0.0, TAU, 2.0)
		"sprint_track":
			ci.draw_rect(Rect2(-38, -22, 76, 22), Themes.color("overworld", "track"))
			ci.draw_rect(Rect2(-38, -22, 76, 22), Art.pen, false, 2.0)
			for k in 4:
				ci.draw_line(Vector2(-28.0 + k * 18.0, -11), Vector2(-18.0 + k * 18.0, -11), Color.WHITE, 2.0)
			ci.draw_line(Vector2(30, -22), Vector2(30, -62), Art.pen, 2.5)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(30, -62), Vector2(30, -46), Vector2(8.0 + sin(t * 4.0) * 3.0, -54)]), Color(0.9, 0.3, 0.3))
		"bed":
			Art.blob(ci, Vector2(0, -8), 34.0, 12.0, Themes.color("overworld", "bed"))
			Art.blob(ci, Vector2(-16, -16), 13.0, 8.0, Color.WHITE)
			Art.text(ci, Vector2(18.0, -28.0 - fmod(t, 2.0) * 8.0), "z", 14, Color(1, 1, 1, 0.8), true, Art.INK)
		"bush":
			for o: Vector2 in [Vector2(-16, -16), Vector2(16, -16), Vector2(0, -30)]:
				Art.blob(ci, o, 20.0, 18.0, Themes.color("overworld", "bush"))
			for o: Vector2 in [Vector2(-18, -20), Vector2(6, -34), Vector2(18, -12), Vector2(-4, -10)]:
				ci.draw_circle(o, 3.5, Themes.color("overworld", "berries"))
		"nest":
			Art.blob(ci, Vector2(0, -8), 36.0, 13.0, Themes.color("overworld", "nest"))
			for i in mini(4, s["eggs"].size()):
				var first := i == 0
				Art.egg(ci, Vector2(-24.0 + i * 16.0, -8), 0.7, sin(t * 40.0) * 0.25 * wobble / 0.4 if first else 0.0, crack if first else 0)
			Art.arc(ci, Vector2(0, -8), 36.0, 13.0, 0.0, PI, Color(0.6, 0.48, 0.25), 4.0)
		"pot":
			ci.draw_rect(Rect2(-26, -46, 52, 46), Themes.color("overworld", "bin"))
			ci.draw_rect(Rect2(-26, -46, 52, 46), Art.pen, false, 2.5)
			Art.blob(ci, Vector2(0, -46), 26.0, 7.0, Color(0.3, 0.22, 0.16))
			for k in 3:
				var ph := fmod(t * 0.7 + k * 0.33, 1.0)
				ci.draw_circle(Vector2(-12.0 + k * 12.0, -48.0 - ph * 22.0), 3.0 + 3.0 * ph, Color(0.7, 1.0, 0.6, 0.7 * (1.0 - ph)))
			if creatures.has(pot_id):
				Art.monster(ci, Vector2(0, -44), 0.5, Monsters.look(creatures[pot_id].mon), {"t": t, "lift": absf(sin(t * 4.0)) * 4.0})
	_label_prop(ci, id)


func _bar(ci: CanvasItem, rect: Rect2, frac: float, col: Color) -> void:
	ci.draw_rect(rect, _ui("meter"))
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(frac, 0.0, 1.0), rect.size.y)), col)


func _paint_hud(ci: Painter) -> void:
	var s: Dictionary = Game.state
	ci.draw_rect(Rect2(0, 0, W, 54), Color(_ui("bar"), 0.92))
	Art.text(ci, Vector2(12, 24), "Day %d" % s["day"], 18, _ui(TEXT), false)
	Art.text(ci, Vector2(12, 44), "Renown: %s" % Renown.title(s["renown"]), 13, _ui(DIM), false)
	var x := 150.0
	for item in [["Coins", s["coins"], Color(1.0, 0.82, 0.25)], ["Food", s["food"], Color(0.9, 0.35, 0.3)], ["Embers", s["embers"], Color(1.0, 0.55, 0.2)], ["Jelly", s["jelly"], Color(0.6, 0.85, 1.0)]]:
		ci.draw_circle(Vector2(x, 20), 8.0, item[2])
		ci.draw_arc(Vector2(x, 20), 8.0, 0.0, TAU, 16, Art.INK, 2.0, true)
		Art.text(ci, Vector2(x + 14.0, 26), str(item[1]), 17, _ui(TEXT), false)
		Art.text(ci, Vector2(x - 8.0, 46), item[0], 11, _ui(DIM), false)
		x += 98.0 * (W - 150.0) / 390.0
	ci.draw_rect(Rect2(0, CARD_Y, W, 165), Color(_ui("bar"), 0.95))
	# Tray: drag these onto a monster.
	for rect: Rect2 in [FOOD_RECT, BALL_RECT]:
		ci.draw_rect(rect, _ui("slot"))
		ci.draw_rect(rect, _ui("slot_edge"), false, 2.0)
	_draw_item(ci, "food", FOOD_RECT.get_center() + Vector2(0, -4))
	_draw_item(ci, "ball", BALL_RECT.get_center() + Vector2(0, -4))
	Art.text(ci, FOOD_RECT.get_center() + Vector2(0, 27), "Food %d" % s["food"], 11, _ui(DIM))
	Art.text(ci, BALL_RECT.get_center() + Vector2(0, 27), "Play", 11, _ui(DIM))
	# The rest of the card is authored for a card top of 795.
	ci.draw_set_transform(Vector2(0, CARD_Y - 795.0))
	if not creatures.has(selected_id):
		ci.draw_multiline_string(ThemeDB.fallback_font, Vector2(14, 830), "Drag a monster onto a station to train it.\nDrag food or the ball onto a monster.\nDrag it to the cup gate when it is ready.\nTap anything to see what it does.", HORIZONTAL_ALIGNMENT_LEFT, 370, 15, -1, _ui(DIM))
		return
	var mon: Dictionary = creatures[selected_id].mon
	Art.text(ci, Vector2(14, 820), mon["name"], 20, _ui(TEXT), false)
	var retired: bool = mon["status"] == "retired"
	Art.text(ci, Vector2(14, 838), "%s %s · %s · tap for details" % [_temper(mon), _family(mon), "Retired" if retired else mon["stage"].capitalize()], 12, _ui(DIM), false)
	var y := 852.0
	for stat in Data.STATS:
		Art.text(ci, Vector2(14, y + 10.0), Data.STAT_SHORT[stat], 12, _ui(TEXT), false)
		Art.text(ci, Vector2(48, y + 10.0), Data.GRADES[mon["grades"][stat]], 12, _ui(GOOD), false)
		_bar(ci, Rect2(64, y, 112, 11), float(mon["levels"][stat]) / 99.0, _ui("stat"))
		Art.text(ci, Vector2(182, y + 10.0), "%d" % int(mon["levels"][stat]), 12, _ui(TEXT), false)
		y += 19.0
	if retired:
		Art.text(ci, Vector2(215, 866), "%d wins. Coaches %s." % [mon["wins"], Monsters.best_stat(mon).capitalize()], 13, _ui(TEXT), false)
		Art.text(ci, Vector2(215, 886), "Drop on a trainee to coach.", 12, _ui(DIM), false)
		return
	Art.text(ci, Vector2(215, 862), "Actions", 12, _ui(DIM), false)
	for i in Data.AP_PER_DAY:
		ci.draw_circle(Vector2(278.0 + i * 18.0, 858), 6.5, _ui("action") if i < mon["ap"] else _ui("action_used"))
	Art.text(ci, Vector2(215, 881), "Fatigue", 12, _ui(DIM), false)
	_bar(ci, Rect2(270, 871, 112, 11), mon["fatigue"] / 100.0, _ui(WARN if mon["fatigue"] > Data.INJURY_FATIGUE else "fatigue"))
	Art.text(ci, Vector2(215, 900), "Prime", 12, _ui(DIM), false)
	_bar(ci, Rect2(270, 890, 112, 11), float(mon["age"]) / float(mon["prime"]), _ui("prime"))
	Art.text(ci, Vector2(215, 919), "%s · Bond: %s" % [Data.MOODS[mon["mood"]], BOND_WORDS[mini(4, int(mon["bond"] / 20.0))]], 12, _ui(TEXT), false)
	var next := "Injured: %d days" % mon["injured_days"] if mon["injured_days"] > 0 else "Next: " + _tier_text(mon["tier"])
	Art.text(ci, Vector2(215, 938), next, 12, _ui(WARN if mon["injured_days"] > 0 or Data.TIERS[mon["tier"]]["lethal"] else GOOD), false)


func _draw_item(ci: CanvasItem, item: String, at: Vector2) -> void:
	if item == "food":
		Art.blob(ci, at, 13.0, 12.0, Color(0.9, 0.3, 0.3))
		ci.draw_line(at + Vector2(0, -11), at + Vector2(4, -18), Color(0.3, 0.5, 0.2), 3.0)
	else:
		Art.blob(ci, at, 13.0, 13.0, Color(0.35, 0.6, 0.95))
		Art.arc(ci, at, 13.0, 5.0, 0.0, PI, Color.WHITE, 2.5)


func _paint_fx(ci: Painter) -> void:
	Flare.drift(ci, Rect2(0, 54, W, CARD_Y - 54.0), Themes.of("overworld", "ambient"), t)
	for p in processions:
		# A tiny procession carries the loser to the Heap, halo wobbling.
		var k: float = p["p"]
		var at: Vector2 = Vector2(430.0 * K, 440.0 * KY).lerp(HEAP + Vector2(0, -30), k) + Vector2(0, sin(k * 60.0) * 3.0)
		for i in 3:
			var foot := at + Vector2(-22.0 + i * 22.0, 0)
			ci.draw_line(foot + Vector2(-3, 0), foot + Vector2(-3.0 + sin(t * 14.0 + i) * 3.0, 9), Art.INK, 2.0)
			ci.draw_line(foot + Vector2(3, 0), foot + Vector2(3.0 - sin(t * 14.0 + i) * 3.0, 9), Art.INK, 2.0)
			Art.blob(ci, foot + Vector2(0, -5), 7.0, 6.0, Color(0.4, 0.38, 0.45), 0.0, TAU, 1.5)
		Art.monster(ci, at + Vector2(0, -8), 1.0 - 0.35 * k, p["look"], {"ghost": true, "sleep": true, "halo": true, "squash": 0.8, "t": t})
	if drag_item != "":
		_draw_item(ci, drag_item, pointer)
	for f in floaters:
		var col: Color = f["color"]
		col.a = clampf(f["t"] / 0.5, 0.0, 1.0)
		var w := ThemeDB.fallback_font.get_string_size(f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var pos: Vector2 = f["pos"]
		pos.x = clampf(pos.x, w / 2.0 + 6.0, W - 6.0 - w / 2.0)
		Art.text(ci, pos, f["text"], 14, col, true, Color(0.1, 0.1, 0.12, col.a))
	if toast_t > 0.0 and modal == null:
		# On a short screen the size button shares this line.
		var wide := W - (150.0 if ScreenSize.short(H) else 20.0)
		var lines: int = ThemeDB.fallback_font.get_multiline_string_size(toast, HORIZONTAL_ALIGNMENT_CENTER, wide - 20.0, 15).y / 20.0
		var box := Rect2(10, 62, wide, 22.0 * maxi(1, lines) + 14.0)
		ci.draw_rect(box, Color(_ui("bar"), 0.9 * minf(1.0, toast_t * 2.0)))
		ci.draw_multiline_string(ThemeDB.fallback_font, Vector2(20, 84), toast, HORIZONTAL_ALIGNMENT_CENTER, wide - 20.0, 15, -1, Color(_ui(TEXT), minf(1.0, toast_t * 2.0)))
	if night > 0.0:
		var a := sin((2.0 - night) / 2.0 * PI)
		ci.draw_rect(Rect2(0, 0, W, H), Color(0.06, 0.06, 0.16, a * 0.95))
		ci.draw_circle(Vector2(W / 2.0, H * 0.375), 44.0, Color(1.0, 0.97, 0.8, a))
		ci.draw_circle(Vector2(W / 2.0 + 18.0, H * 0.375 - 12.0), 38.0, Color(0.06, 0.06, 0.16, a))
		Art.text(ci, Vector2(W / 2.0, H * 0.375 + 110.0), "Day %d" % Game.state["day"], 34, Color(1, 1, 1, a))


# --- panels ----------------------------------------------------------------

func _close_modal() -> void:
	if modal != null:
		modal.queue_free()
		modal = null
		fit_modal = Callable()


func _modal(title: String, kind = null) -> VBoxContainer:
	_close_modal()
	var dim := ColorRect.new()
	dim.color = _ui("shade")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	modal = dim
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(500, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	# A panel taller than the screen scrolls instead of running off it.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)
	scroll.add_child(margin)
	fit_modal = func(): scroll.custom_minimum_size.y = minf(margin.get_combined_minimum_size().y, H - 24.0)
	margin.minimum_size_changed.connect(fit_modal)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	_label(title, 23, kind, box)
	return box


func _label(text: String, font_size: int, kind, parent: Node) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 440
	l.add_theme_font_size_override("font_size", font_size)
	if kind != null:
		l.theme_type_variation = kind
	parent.add_child(l)
	return l


func _tight(l: Label) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size.x = 0


func _button(text: String, cb: Callable, parent: Node, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.custom_minimum_size.y = 50
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # so a drag on it can scroll
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## Two letters, small and large: the usual sign for size.
func _draw_size_btn() -> void:
	size_btn.draw_circle(Vector2(21, 21), 19.0, Color(0, 0, 0, 0.45))
	Art.text(size_btn, Vector2(13, 28), "A", 14, Color.WHITE)
	Art.text(size_btn, Vector2(26, 28), "A", 22, Color.WHITE)


func _display_panel() -> void:
	var box := _modal("Display")
	var modes := HBoxContainer.new()
	box.add_child(modes)
	var group := ButtonGroup.new()
	for id: String in ThemeSwitcher.MODES:
		if id == "device" and not DisplayServer.is_dark_mode_supported():
			continue
		var b := _button(ThemeSwitcher.MODES[id], ThemeSwitcher.set_mode.bind(id), modes)
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = ThemeSwitcher.mode == id
	var festive := _button("", func(): pass, box)
	festive.toggle_mode = true
	festive.button_pressed = ThemeSwitcher.holidays
	var say := func(on: bool): festive.text = "Holiday looks: %s" % ("on" if on else "off")
	say.call(festive.button_pressed)
	festive.toggled.connect(func(on: bool):
		say.call(on)
		ThemeSwitcher.set_holidays(on))
	var most := ScreenSize.limit()
	if most <= 1.0:
		_label("The game is already as big as this screen has room for.", 14, DIM, box)
		_button("Done", _close_modal, box)
		return
	var shown := _label("", 30, null, box)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var slider := HSlider.new()
	slider.min_value = 1.0
	slider.max_value = most
	slider.step = ScreenSize.STEP
	slider.value = ScreenSize.current()
	slider.custom_minimum_size.y = 56
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tell := func(v: float): shown.text = "%d%%" % roundi(v * 100.0)
	tell.call(slider.value)
	var held := [false]
	slider.value_changed.connect(func(v: float):
		tell.call(v)
		if not held[0]:
			ScreenSize.choose(v))
	# Resize on letting go, or the slider would move away under the finger.
	slider.drag_started.connect(func(): held[0] = true)
	slider.drag_ended.connect(func(_changed: bool):
		held[0] = false
		ScreenSize.choose(slider.value))
	_button("−", func(): slider.value -= ScreenSize.STEP, row).custom_minimum_size.x = 60
	row.add_child(slider)
	_button("+", func(): slider.value += ScreenSize.STEP, row).custom_minimum_size.x = 60
	_label("Makes everything bigger, on this device only.", 14, DIM, box)
	_button("Done", _close_modal, box)


func _portrait(look: Dictionary, side := 120.0, pose := {}) -> Painter:
	var p := Painter.new(func(ci: Painter):
		ci.draw_rect(Rect2(Vector2.ZERO, ci.size), Themes.color("overworld", "field"))
		var full := pose.duplicate()
		full["t"] = t
		Art.monster(ci, Vector2(ci.size.x / 2.0, ci.size.y * 0.9), side / 100.0, look, full)
	, false)
	p.custom_minimum_size = Vector2(side, side)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return p


func _detail_panel(mon: Dictionary) -> void:
	var box := _modal(Monsters.describe(mon))
	box.add_child(_portrait(Monsters.look(mon), 130.0))
	var edit := LineEdit.new()
	edit.text = mon["name"]
	edit.max_length = 14
	edit.placeholder_text = "Name"
	edit.text_changed.connect(func(text: String):
		if text.strip_edges() != "":
			mon["name"] = text.strip_edges())
	box.add_child(edit)
	var grades := []
	for stat in Data.STATS:
		grades.append("%s %s %d" % [Data.STAT_SHORT[stat], Data.GRADES[mon["grades"][stat]], int(mon["levels"][stat])])
	_label("   ".join(grades), 15, null, box)
	_label("Grades (E to S) set how fast a stat grows. %d wins, day %d of %d." % [mon["wins"], mon["age"], mon["prime"]], 13, DIM, box)
	for id in mon["traits"]:
		var tr = Data.TRAITS[id]
		_label("%s (%s): %s" % [tr["name"], Data.RARITIES[tr["rarity"]], tr["desc"]], 14, WARN if tr["kind"] in ["bad", "flawed"] else GOOD, box)
	if mon.has("pep"):
		_label("Pep: +%d%% %s for %d more days or its next cup." % [int(round((Data.PEP_BONUS - 1.0) * 100.0)), mon["pep"]["stat"].capitalize(), mon["pep"]["days"]], 14, GOOD, box)
	if mon.get("sparks", 0) > 0:
		_label("Fair Sparks: %d of %d." % [mon["sparks"], Data.SPARK_CAP], 13, DIM, box)
	var coach = Game.mon(mon["coach"])
	if coach != null:
		_label("Coached by %s (%s)." % [coach["name"], Monsters.best_stat(coach).capitalize()], 14, DIM, box)
	for line in mon["record"]:
		_label(line, 13, DIM, box)
	_button("Close", func():
		Game.save()
		_close_modal(), box)


func _retire_panel(mon: Dictionary) -> void:
	var box := _modal("Retire %s?" % mon["name"])
	box.add_child(_portrait(Monsters.look(mon)))
	_label("It will live in the Sanctuary, safe forever. It can coach and be fused, but it can never enter a cup again.", 15, null, box)
	_button("Retire %s" % mon["name"], func():
		_toast(Career.retire(Game.state, mon), 6.0)
		Game.save()
		_close_modal(), box)
	_button("Keep training", _close_modal, box)


func _cup_panel(mon: Dictionary) -> void:
	var tier = Data.TIERS[mon["tier"]]
	var box := _modal("%s Cup: %d heats" % [tier["name"], Data.HEATS])
	var safe := "Lethal. If %s loses any heat, it goes to the Heap for good." % mon["name"]
	var kind := WARN
	if not tier["lethal"]:
		safe = "Bronze is safe. A loss ends the cup and injures %s for %d days." % [mon["name"], Data.INJURY_DAYS]
		kind = GOOD
	elif Career.is_protected(Game.state, mon):
		safe = "Lethal, but the Heap won't take your first monster until you own %d monsters." % Data.PROTECT_UNTIL_OWNED
		kind = GOOD
	_label(safe, 15, kind, box)
	for event in Data.EVENTS:
		var est := Cups.estimate(mon, event)
		var opps := Cups.offer(mon, event)
		_label("%s: win chance %s" % [Data.EVENTS[event]["name"], _pct(est["cup"])], 19, null, box)
		_label("%s has %s" % [mon["name"], _key_stats(mon, event)], 13, DIM, box)
		for heat in Data.HEATS:
			var opp: Dictionary = opps[heat]
			_label("Heat %d: %s the %s %s, %s, %s" % [heat + 1, opp["name"], _temper(opp), _family(opp), _key_stats(opp, event), _pct(est["heats"][heat])], 13, DIM, box)
		var enter := _start_cup.bind(mon, event)
		if tier["lethal"]:
			enter = _risk_panel.bind(mon, event, est["cup"])
		_button("Enter the %s %s" % [tier["name"], Data.EVENTS[event]["name"]], enter, box)
	_button("Not today", _close_modal, box)


func _risk_panel(mon: Dictionary, event: String, est: float) -> void:
	var box := _modal("Risk %s?" % mon["name"], WARN)
	box.add_child(_portrait(Monsters.look(mon), 150.0))
	_label("%s %s. Estimated win chance: %s." % [Data.TIERS[mon["tier"]]["name"], Data.EVENTS[event]["name"], _pct(est)], 17, null, box)
	if Career.is_protected(Game.state, mon):
		_label("Your first monster is still protected. A loss will only injure it.", 15, GOOD, box)
	elif Monsters.has_trait(mon, "deathless_lineage"):
		_label("Deathless Lineage will save it from one lethal loss.", 15, GOOD, box)
	else:
		_label("If it loses a heat, %s goes to the Heap. There is no undo." % mon["name"], 15, WARN, box)
	_button("Enter the cup", _start_cup.bind(mon, event), box)
	_button("Not today", _close_modal, box)


func _start_cup(mon: Dictionary, event: String) -> void:
	Career.start_cup(Game.state, mon, event)
	stance_choice = Cups.default_stance(event)
	jelly_choice = false
	Game.save()
	_heat_panel("")


func _heat_panel(note: String) -> void:
	var s: Dictionary = Game.state
	var cup: Dictionary = s["cup"]
	var mon: Dictionary = Game.mon(cup["mon"])
	var event: String = cup["event"]
	var opp := Cups.opponent(cup["tier"], event, cup["heat"], cup["seed"])
	if not Cups.stances(event).has(stance_choice):
		stance_choice = Cups.default_stance(event)
	var box := _modal("%s: heat %d of %d" % [Career.cup_name(cup), cup["heat"] + 1, Data.HEATS])
	if note != "":
		_label(note, 15, GOOD, box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	row.add_child(_portrait(Monsters.look(mon), 130.0))
	_tight(_label("  vs  ", 20, null, row))
	row.add_child(_portrait(Monsters.look(opp), 130.0, {"facing": -1.0}))
	_label("%s: %s. %s." % [mon["name"], _key_stats(mon, event), _trait_names(mon)], 14, null, box)
	_label("%s the %s %s: %s. %s." % [opp["name"], _temper(opp), _family(opp), _key_stats(opp, event), _trait_names(opp)], 14, DIM, box)
	_label("Strategy", 14, DIM, box)
	var stances := HBoxContainer.new()
	box.add_child(stances)
	var options: Dictionary = Cups.stances(event)
	for id in options:
		var b := _button(options[id], func():
			stance_choice = id
			_heat_panel(note), stances)
		b.toggle_mode = true
		b.button_pressed = stance_choice == id
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if s["jelly"] > 0:
		var check := CheckBox.new()
		check.text = "Use an Energy Jelly: +10%% to all stats (%d left)" % s["jelly"]
		check.button_pressed = jelly_choice
		check.toggled.connect(func(on: bool): jelly_choice = on)
		box.add_child(check)
	else:
		jelly_choice = false
	_button("Start the heat", func():
		if jelly_choice:
			s["jelly"] -= 1
		var ctx := Cups.heat_ctx(cup["tier"], cup["heat"], jelly_choice)
		jelly_choice = false
		_close_modal()
		_match("%s: heat %d" % [Career.cup_name(cup), cup["heat"] + 1], event, mon, opp, ctx, stance_choice, _heat_done), box)


func _match(title: String, event: String, mon: Dictionary, opp: Dictionary, ctx: Dictionary, stance: String, done: Callable) -> Arena:
	var arena := Arena.new()
	add_child(arena)
	arena.start(title, event, mon, opp, ctx, stance, done)
	return arena


func _heat_done(won: bool) -> void:
	var s: Dictionary = Game.state
	var mon: Dictionary = Game.mon(s["cup"]["mon"])
	var cup_name := Career.cup_name(s["cup"])
	if won:
		var res := Career.heat_won(s, mon, Game.rng)
		Game.save()
		if res["cup_won"]:
			_cup_won_panel(mon, cup_name, res)
		else:
			_heat_panel("Heat won! " + res["whisper"])
	else:
		var look := Monsters.look(mon)
		var res := Career.heat_lost(s, mon, Game.rng)
		Game.save()
		_cup_lost_panel(mon, look, res)


func _cup_won_panel(mon: Dictionary, cup_name: String, res: Dictionary) -> void:
	var box := _modal("%s won the %s!" % [mon["name"], cup_name], GOOD)
	box.add_child(_portrait(Monsters.look(mon), 150.0, {"mouth": "open"}))
	_label("Rewards: %s." % res["rewards"], 16, null, box)
	if res["whisper"] != "":
		_label(res["whisper"], 15, GOOD, box)
	var retire := func():
		_toast(Career.retire(Game.state, mon), 6.0)
		Game.save()
		_close_modal()
	if res["champion"]:
		_label("That is the top of the ladder in this build. %s retires a champion." % mon["name"], 16, null, box)
		_button("To the Sanctuary", retire, box)
		return
	_label("Retire now and bank it, or advance to the %s?" % _tier_text(mon["tier"]), 16, null, box)
	_button("Advance to the %s" % _tier_text(mon["tier"]), func():
		_close_modal()
		if creatures.has(mon["id"]):
			creatures[mon["id"]].hop(260.0)
			creatures[mon["id"]].say("heart", 2.0), box)
	_button("Retire to the Sanctuary (safe forever)", retire, box)


func _cup_lost_panel(mon: Dictionary, look: Dictionary, res: Dictionary) -> void:
	var dead: bool = res["outcome"] == "dead"
	var box := _modal("Gone to the Heap" if dead else "A loss", WARN)
	box.add_child(_portrait(look, 150.0, {"ghost": dead, "sleep": true, "halo": dead}))
	_label(res["text"], 16, null, box)
	if dead:
		_label(res["epitaph"], 14, DIM, box)
	_button("Say goodbye" if dead else "Back to the garden", func():
		_close_modal()
		_sync()
		if dead:
			processions.append({"look": look, "p": 0.0, "name": mon["name"]})
			_toast("Kazoos drone as %s is carried to the Great Heap." % mon["name"], 7.0), box)


func _fusion_panel(a: Dictionary, b: Dictionary) -> void:
	var s: Dictionary = Game.state
	fuse_cat = clampi(fuse_cat, 0, mini(Fusion.MAX_CATALYSTS, s["embers"]))
	var p := Fusion.preview(a, b, fuse_cat)
	var box := _modal("Fuse %s and %s?" % [a["name"], b["name"]])
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	row.add_child(_portrait(Monsters.look(a), 110.0))
	_tight(_label("  +  ", 22, null, row))
	row.add_child(_portrait(Monsters.look(b), 110.0, {"facing": -1.0}))
	_label("Both are used up for good. One egg comes out, and it can be worse than its parents.", 14, WARN, box)
	_label("Stability: %d%%. If the roll fails, the egg gets one Flawed trait." % p["stability"], 16, null, box)
	if a["family"] == b["family"]:
		_label("Family: %s" % _family(a), 15, null, box)
	else:
		_label("Family: %s %d%% / %s %d%%" % [_family(a), int(round(p["family_a"] * 100.0)), _family(b), int(round((1.0 - p["family_a"]) * 100.0))], 15, null, box)
	var grades := []
	for stat in Data.STATS:
		var g: Array = p["grades"][stat]
		grades.append("%s %s" % [Data.STAT_SHORT[stat], Data.GRADES[g[0]] if g[0] == g[1] else "%s-%s" % [Data.GRADES[g[0]], Data.GRADES[g[1]]]])
	_label("Grades: " + "  ".join(grades), 14, null, box)
	_label("60%% the better grade, 40%% the worse, %d%% to land one above both." % int(round(p["up_chance"] * 100.0)), 13, DIM, box)
	var traits := []
	for pair in p["traits"]:
		traits.append("%s %d%%" % [Data.TRAITS[pair[0]]["name"], int(pair[1] * 100.0)])
	_label("Traits passed on: " + (", ".join(traits) if not traits.is_empty() else "none"), 14, null, box)
	_label("Lineage: %.1f wins carried over, generation %d." % [p["lineage"], p["generation"]], 13, DIM, box)
	var embers := HBoxContainer.new()
	box.add_child(embers)
	_button(" - ", func():
		fuse_cat -= 1
		_fusion_panel(a, b), embers, fuse_cat <= 0)
	_label("Soul Embers: %d of %d. Each adds +10%% stability." % [fuse_cat, s["embers"]], 13, null, embers).custom_minimum_size.x = 330
	_button(" + ", func():
		fuse_cat += 1
		_fusion_panel(a, b), embers, fuse_cat >= mini(Fusion.MAX_CATALYSTS, s["embers"]))
	if s["eggs"].size() >= Data.NURSERY_SLOTS:
		_label("The nest is full. Hatch an egg first.", 14, WARN, box)
	else:
		_button("Fuse them", func():
			var egg := Fusion.fuse(s, a, b, fuse_cat, Game.rng)
			pot_id = -1
			fuse_cat = 0
			wobble = 0.4
			Game.save()
			_close_modal()
			_sync()
			_toast("The bin rumbles. The fusion %s. A new egg waits in the nest: tap it to hatch." % ("held steady" if egg["stable"] else "wobbled, so the egg is Flawed"), 7.0), box)
	_button("Not yet", func():
		_close_modal()
		_pot_release(), box)


func _market_panel() -> void:
	var s: Dictionary = Game.state
	var box := _modal("Breeder's Market")
	_label("You have %d coins. Renown: %s. Winners make every new egg a little luckier." % [s["coins"], Renown.title(s["renown"])], 14, DIM, box)
	var items := {"food": "%d food" % Data.FOOD_PER_BUY, "egg": "A mystery egg", "jelly": "An Energy Jelly (+10% for one heat)"}
	for item in items:
		_button("%s: %d coins" % [items[item], Data.PRICES[item]], func():
			var result := Game.buy(item)
			_market_panel()
			if result != "Bought.":
				_toast(result), box, s["coins"] < Data.PRICES[item])
	_button("Start over (wipes the save)", func():
		var sure := _modal("Wipe the save and start over?", WARN)
		_button("Wipe it", func():
			Game.new_game()
			get_tree().reload_current_scene(), sure)
		_button("Keep playing", _close_modal, sure), box)
	_button("Close", _close_modal, box)


# --- Daily Fair ------------------------------------------------------------

func _fair_drop(c: Creature) -> void:
	if not Fair.can_play(Game.state):
		c.say("...")
		_toast("The fair is packed up for today. It opens again tomorrow.")
		return
	var id := Fair.today(Game.state)
	if id == "dig":
		dig_pop.clear()
		_dig_panel(c.mon, Fair.new_dig(c.mon, Game.rng), {})
	else:
		_fair_intro(c.mon, id)


## Intro for the fair's action games: the rules, then Play.
func _fair_intro(mon: Dictionary, id: String) -> void:
	var info: Dictionary = Data.FAIR_GAMES[id]
	var box := _modal("Daily Fair: %s" % info["name"])
	box.add_child(_portrait(Monsters.look(mon), 110.0))
	var stat: String = info["stat"]
	var level := int(mon["levels"][stat])
	match id:
		"catch":
			_label("Jellies rain down for %d seconds. Drag left and right to put %s under them." % [int(Data.CATCH_SECONDS), mon["name"]], 15, null, box)
			_label("Pink jelly +1, golden jelly +3. A rotten one costs 2 points and a moment of queasiness.", 14, null, box)
			_label("%d points wins Silver, %d wins Gold. Speed makes %s run faster (it has %d)." % [Data.CATCH_SILVER, Data.CATCH_GOLD, mon["name"], level], 14, DIM, box)
		"wobble":
			_label("%s balances an egg on its head. Hold and drag toward the side the egg is tipping to shuffle back under it." % mon["name"], 15, null, box)
			_label("Gusts knock it about, and each egg gets wobblier the longer it stays up. You get %d eggs." % Data.WOBBLE_EGGS, 14, null, box)
			_label("%d seconds balanced in total wins Silver, %d wins Gold. Agility calms the wobble (%s has %d)." % [Data.WOBBLE_SILVER, Data.WOBBLE_GOLD, mon["name"], level], 14, DIM, box)
		"shove":
			_label("%s shoves a boulder up a ramp for %d seconds. Tap anywhere just as the yellow ring lands on the boulder." % [mon["name"], int(Data.SHOVE_SECONDS)], 15, null, box)
			_label("The beat keeps speeding up. A tap off the beat slips and loses ground, and the boulder rolls back on its own the whole time.", 14, null, box)
			_label("Reaching %d metres wins Silver, %d wins Gold. Power makes every shove go further (%s has %d)." % [Data.SHOVE_SILVER, Data.SHOVE_GOLD, mon["name"], level], 14, DIM, box)
		"hum":
			_label("%s joins the kazoo choir. Hold anywhere to hum higher and let go to hum lower, keeping its note inside the choir's ribbon." % mon["name"], 15, null, box)
			_label("In tune, it scores and catches its breath. Off-key, it loses breath, and the song keeps getting faster. It ends when the breath runs out.", 14, null, box)
			_label("%d seconds in tune wins Silver, %d wins Gold. Stamina gives more breath (%s has %d)." % [Data.HUM_SILVER, Data.HUM_GOLD, mon["name"], level], 14, DIM, box)
	_button("Play", _start_fair_game.bind(mon, id), box)
	_button("Not now", _close_modal, box)


## Starts one of the action games; each reports (tier, summary) when done.
func _start_fair_game(mon: Dictionary, id: String) -> Control:
	_close_modal()
	# The day's play is spent when the game starts, so quitting can't reroll it.
	Game.state["fair_day"] = Game.state["day"]
	Game.save()
	var game: Control
	match id:
		"catch":
			game = CatchGame.new()
		"wobble":
			game = WobbleGame.new()
		"shove":
			game = ShoveGame.new()
		_:
			game = HumGame.new()
	add_child(game)
	ThemeSwitcher.enter_game(true)
	game.tree_exiting.connect(ThemeSwitcher.enter_game.bind(false))
	game.start(mon, func(tier: int, summary: String):
		var reward := Fair.finish(Game.state, mon, tier, Data.FAIR_GAMES[id]["stat"], Game.rng)
		Game.save()
		_fair_reward_panel(mon, "%s result: %s." % [Data.FAIR_RESULTS[tier], summary], reward))
	return game


func _fair_reward_panel(mon: Dictionary, summary: String, reward: Dictionary) -> void:
	var box := _modal("Daily Fair")
	box.add_child(_portrait(Monsters.look(mon), 130.0, {"mouth": "open"} if reward["tier"] > 0 else {}))
	_label(summary, 18, GOOD if reward["tier"] > 0 else null, box)
	_label("You win %s." % reward["text"], 16, null, box)
	_button("Back to the garden", _fair_done.bind(mon, reward), box)


func _fair_done(mon: Dictionary, reward: Dictionary) -> void:
	_close_modal()
	if reward["kind"].ends_with("egg"):
		wobble = 0.4
	if creatures.has(mon["id"]):
		creatures[mon["id"]].hop(220.0)
		creatures[mon["id"]].say("heart", 2.0)


## Heap Dig. `reward` is empty until the last dig is spent.
func _dig_panel(mon: Dictionary, game: Dictionary, reward: Dictionary) -> void:
	var done := not reward.is_empty()
	var box := _modal("Daily Fair: Heap Dig")
	var row := HBoxContainer.new()
	box.add_child(row)
	row.add_child(_portrait(Monsters.look(mon), 84.0, {"mouth": "open"} if done and reward["tier"] > 0 else {}))
	_label("Three digs. Find the Heap's lost trinkets: 2 wins Silver, 3 wins Gold. A dud shows how many trinkets touch it.", 14, null, row).custom_minimum_size.x = 370
	if game["peek"] >= 0:
		_label("%s sniffed out one mound for you." % mon["name"], 14, GOOD, box)
	else:
		_label("%s sniffs around and finds nothing. Higher Wits helps." % mon["name"], 14, DIM, box)
	var grid := Painter.new(_paint_dig.bind(game, done), false)
	grid.custom_minimum_size = Vector2(DIG_CELL.x * Fair.SIDE, DIG_CELL.y * Fair.SIDE)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.mouse_filter = Control.MOUSE_FILTER_STOP
	grid.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_dig(mon, game, int(ev.position.y / DIG_CELL.y) * Fair.SIDE + int(ev.position.x / DIG_CELL.x)))
	box.add_child(grid)
	if not done:
		_label("Digs left: %d   Trinkets found: %d" % [Fair.digs_left(game), game["found"]], 16, null, box)
		return
	_label("%s result: %d of %d trinkets." % [Data.FAIR_RESULTS[reward["tier"]], game["found"], Data.DIG_TRINKETS], 18, GOOD if reward["tier"] > 0 else null, box)
	_label("You win %s." % reward["text"], 16, null, box)
	_button("Back to the garden", _fair_done.bind(mon, reward), box)


func _dig(mon: Dictionary, game: Dictionary, cell: int) -> void:
	if not Fair.dig(game, cell):
		return
	dig_pop[cell] = t
	Sfx.play("dig")
	Sfx.play("trinket" if game["cells"][cell] else "dud")
	var s: Dictionary = Game.state
	# The day's play is spent on the first dig, so quitting can't reroll the board.
	s["fair_day"] = s["day"]
	var reward := {}
	if Fair.digs_left(game) == 0:
		reward = Fair.finish(s, mon, Fair.result(game), Data.FAIR_GAMES["dig"]["stat"], Game.rng)
		Sfx.result(reward["tier"])
	Game.save()
	_dig_panel(mon, game, reward)


func _paint_dig(ci: Painter, game: Dictionary, done: bool) -> void:
	Art.use_ink("events")
	var soil := Themes.color("events", "soil")
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size), Themes.color("events", "ground"))
	for i in game["cells"].size():
		var c := Vector2((i % Fair.SIDE + 0.5) * DIG_CELL.x, (i / Fair.SIDE + 0.62) * DIG_CELL.y)
		var dug: bool = game["dug"].has(i)
		var trinket: bool = game["cells"][i]
		if not dug:
			Art.blob(ci, c + Vector2(0, 16), 46.0, 34.0, soil.darkened(0.25) if done else soil, PI, TAU, 2.5)
			for k in 3:
				Art.blob(ci, c + Vector2(-20.0 + k * 20.0, 2.0 - (k % 2) * 10.0), 5.0, 3.0, [Color(0.9, 0.75, 0.3), Color(0.5, 0.7, 0.3), Color(0.85, 0.45, 0.3)][(i + k) % 3], 0.0, TAU, 1.5)
			if done or game["peek"] == i:
				_dig_icon(ci, c + Vector2(0, -24.0 + (0.0 if done else sin(t * 3.0) * 3.0)), trinket, 0.75, 0.6 if done else 1.0)
				if not done:
					Art.text(ci, c + Vector2(34, -30), "sniff", 11, Color.WHITE, true, Art.INK)
			continue
		var pop := clampf((t - float(dig_pop.get(i, -1.0))) / 0.25, 0.0, 1.0)
		Art.blob(ci, c + Vector2(0, 10), 44.0, 15.0, soil.darkened(0.45), 0.0, TAU, 2.5)
		_dig_icon(ci, c + Vector2(0, 4.0 - 26.0 * sin(pop * PI) * (1.0 - pop * 0.5) - 8.0 * pop), trinket, 0.6 + 0.4 * pop, 1.0)
		if not trinket:
			var n := Fair.near(game, i)
			Art.text(ci, c + Vector2(0, 38), "%d nearby" % n, 13, Color(1.0, 0.9, 0.4) if n > 0 else Color.WHITE, true, Art.INK)


## A gold trinket, or the old boot you get instead.
func _dig_icon(ci: CanvasItem, at: Vector2, trinket: bool, s: float, alpha: float) -> void:
	var ink := Color(Art.INK, alpha)
	if trinket:
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI / 2.0 + k * TAU / 10.0
			pts.append(at + Vector2(cos(a), sin(a)) * (18.0 if k % 2 == 0 else 8.0) * s)
		ci.draw_colored_polygon(pts, Color(1.0, 0.82, 0.25, alpha))
		pts.append(pts[0])
		ci.draw_polyline(pts, ink, 2.0, true)
		ci.draw_circle(at + Vector2(-4, -5) * s, 2.5 * s, Color(1, 1, 1, alpha))
	else:
		var boot := Color(0.5, 0.42, 0.36, alpha)
		ci.draw_rect(Rect2(at + Vector2(-9, -16) * s, Vector2(12, 20) * s), boot)
		ci.draw_rect(Rect2(at + Vector2(-9, 2) * s, Vector2(24, 9) * s), boot)
		ci.draw_polyline(PackedVector2Array([at + Vector2(-9, -16) * s, at + Vector2(3, -16) * s, at + Vector2(3, 2) * s, at + Vector2(15, 2) * s, at + Vector2(15, 11) * s, at + Vector2(-9, 11) * s, at + Vector2(-9, -16) * s]), ink, 2.0, true)


func _grove_panel() -> void:
	var box := _modal("Memorial Grove")
	var stones: Array = Game.state["grove"]
	if stones.is_empty():
		_label("No gravestones yet. The Heap is patient.", 15, DIM, box)
	for i in range(stones.size() - 1, maxi(-1, stones.size() - 6), -1):
		var row := HBoxContainer.new()
		box.add_child(row)
		row.add_child(_portrait(stones[i]["look"], 70.0, {"ghost": true, "halo": true}))
		_label("%s\n%s, day %d" % [stones[i]["epitaph"], stones[i]["about"], stones[i]["day"]], 13, null, row).custom_minimum_size.x = 380
	_button("Close", _close_modal, box)


func _sanctuary_panel() -> void:
	var box := _modal("Sanctuary")
	var retirees := Monsters.with_status(Game.state, "retired")
	if retirees.is_empty():
		_label("No retirees yet. Drag a monster here to retire it: safe forever, but it never competes again.", 15, DIM, box)
	else:
		_label("Retirees wander the garden wearing a medal. Drop one on a trainee to coach it, or into the fusion bin.", 14, DIM, box)
	for mon in retirees:
		var best := "never won a cup"
		if mon["highest_cup"] >= 0:
			best = "best cup: %s" % Data.TIERS[mon["highest_cup"]]["name"]
		_label("%s: %d wins, %s, coaches %s." % [Monsters.describe(mon), mon["wins"], best, Monsters.best_stat(mon).capitalize()], 14, null, box)
	_button("Close", _close_modal, box)


# --- smoke test ------------------------------------------------------------
# godot --path game -- --smoke --shots=/some/dir
# Drives the garden through its main interactions on a throwaway save.

var _shots := ""


func _shot(shot_name: String, wait := 0.4) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	if _shots != "":
		get_viewport().get_texture().get_image().save_png(_shots.path_join(shot_name + ".png"))
	print("smoke: ", shot_name)


func _drag(c: Creature, to: Vector2) -> void:
	_press(c.position + Vector2(0, -20))
	_move(to + Vector2(0, -40))
	_move(to)
	pointer = to


func _smoke() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.trim_prefix("--shots=")
	var s: Dictionary = Game.state
	await _shot("01_starter")
	_press(Vector2(STARTER_X[1], 600.0 * KY - 30.0))
	var first: Creature = creatures.values()[0]
	await _shot("02_hatched", 0.8)
	_drag(first, prop_pos["sprint_track"] + Vector2(0, -22))
	await _shot("03_dragging", 0.1)
	_release(pointer)
	await _shot("04_training", 0.7)
	await _shot("05_trained", 1.2)
	_press(FOOD_RECT.get_center())
	_release(first.position + Vector2(0, -20))
	await _shot("06_eating", 0.5)
	for i in 14:
		for k in 3:
			Garden.train(s, first.mon, "sprint_track" if k < 2 else "long_haul", Game.rng)
		Garden.end_day(s, Game.rng)
	s["eggs"].append(Monsters.new_egg("smoke", "mulchkin"))
	s["eggs"].append(Monsters.new_egg("smoke", "heapling"))
	for i in 3:
		_tap_nest()
	for i in 3:
		_tap_nest()
	s["jelly"] = 1
	s["coins"] = 400
	_select(first)
	await _shot("07_garden", 1.0)
	# Mute and unmute, leaving the setting as it was found.
	var was_muted: bool = Sfx.muted
	Sfx.mute_btn.pressed.emit()
	assert(Sfx.muted != was_muted and AudioServer.is_bus_mute(0) == Sfx.muted)
	await _shot("07_muted", 0.3)
	Sfx.mute_btn.pressed.emit()
	assert(Sfx.muted == was_muted and AudioServer.is_bus_mute(0) == was_muted)
	await _smoke_size()
	_end_day()
	await _shot("08_night", 1.0)
	await _shot("09_morning", 1.3)
	_detail_panel(first.mon)
	await _shot("10_detail")
	_cup_panel(first.mon)
	await _shot("11_cup")
	_start_cup(first.mon, "sprint")
	await _shot("12_heat")
	_close_modal()
	Engine.time_scale = 4.0
	var cup: Dictionary = s["cup"]
	var arena := _match("Bronze Sprint Race: heat 1", "sprint", first.mon, Cups.opponent(0, "sprint", 0, cup["seed"]), {}, "even", func(_won): pass)
	arena.sim.auto = true
	arena.cheer()
	await _shot("13_race", 6.0)
	while not arena.over:
		await get_tree().process_frame
	await _shot("14_race_end", 2.0)
	arena._continue()
	s["cup"] = {}
	var others: Array = creatures.values().filter(func(c): return c != first)
	arena = _match("Exhibition Brawl", "brawl", others[0].mon, Cups.opponent(0, "brawl", 0, 7), {}, "balanced", func(_won): pass)
	arena.sim.auto = true
	await _shot("15_brawl", 9.0)
	while not arena.over:
		await get_tree().process_frame
	await _shot("16_brawl_end", 2.0)
	arena._continue()
	Engine.time_scale = 1.0
	_market_panel()
	await _shot("17_market")
	_close_modal()
	Career.start_cup(s, others[1].mon, "brawl")
	s["cup"]["tier"] = 1
	var look := Monsters.look(others[1].mon)
	var dead_mon: Dictionary = others[1].mon
	_cup_lost_panel(dead_mon, look, Career.heat_lost(s, dead_mon, Game.rng))
	await _shot("18_lost")
	modal.find_children("", "Button", true, false)[0].pressed.emit()
	await _shot("19_procession", 3.0)
	_grove_panel()
	await _shot("20_grove")
	_close_modal()
	while Fair.today(s) != "dig":
		Garden.end_day(s, Game.rng)
	_drag(first, prop_pos["tent"] + Vector2(0, -22))
	_release(pointer)
	assert(modal != null and Fair.can_play(s))
	await _shot("21_fair")
	var grid: Control = modal.find_children("", "Painter", true, false)[1]
	for cell in [4, 0, 8]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = Vector2((cell % 3 + 0.5) * DIG_CELL.x, (cell / 3 + 0.5) * DIG_CELL.y)
		grid.gui_input.emit(click)
		grid = modal.find_children("", "Painter", true, false)[1]
		await _shot("22_fair_dig_%d" % cell, 0.3)
	assert(not Fair.can_play(s))
	modal.find_children("", "Button", true, false)[0].pressed.emit()
	_drag(first, prop_pos["tent"] + Vector2(0, -22))
	_release(pointer)
	assert(modal == null)
	Garden.end_day(s, Game.rng)
	var shot_no := 23
	for id in ["catch", "wobble", "shove", "hum"]:
		while Fair.today(s) != id or not Fair.can_play(s):
			Garden.end_day(s, Game.rng)
		_drag(first, prop_pos["tent"] + Vector2(0, -22))
		_release(pointer)
		await _shot("%d_%s_intro" % [shot_no, id])
		modal.find_children("", "Button", true, false)[0].pressed.emit()
		var fair_game = get_children().filter(func(n): return n is CatchGame or n is WobbleGame or n is ShoveGame or n is HumGame)[0]
		fair_game.auto = true
		assert(not Fair.can_play(s))
		Engine.time_scale = 4.0
		await _shot("%d_%s" % [shot_no + 1, id], 12.0)
		while not fair_game.over:
			await get_tree().process_frame
		await _shot("%d_%s_end" % [shot_no + 2, id], 1.0)
		Engine.time_scale = 1.0
		fair_game._continue()
		await _shot("%d_%s_reward" % [shot_no + 3, id])
		modal.find_children("", "Button", true, false)[0].pressed.emit()
		assert(modal == null)
		shot_no += 4
	_drag(first, prop_pos["pot"] + Vector2(0, -22))
	_release(pointer)
	_drag(others[0], prop_pos["pot"] + Vector2(0, -22))
	_release(pointer)
	await _shot("39_fusion")
	modal.find_children("", "Button", true, false)[2].pressed.emit()
	await _shot("40_fused", 0.6)
	await _smoke_themes()
	assert(Game.load_game())
	print("smoke: OK")
	get_tree().quit()


## The slider resizes the game when let go, and nothing leaves the screen.
func _smoke_size() -> void:
	size_btn.pressed.emit()
	await _shot("07_display")
	var sliders := modal.find_children("", "HSlider", true, false)
	assert(sliders.is_empty() == (ScreenSize.limit() <= 1.0))
	if not sliders.is_empty():
		var was := ScreenSize.current()
		var slider: HSlider = sliders[0]
		for v: float in [1.0, slider.max_value]:
			slider.drag_started.emit()
			slider.value = v
			slider.drag_ended.emit(true)
			await _shot("07_size_%d" % roundi(v * 100.0))
			assert(is_equal_approx(get_tree().root.content_scale_factor, v))
			var view := Rect2(Vector2.ZERO, get_viewport_rect().size)
			assert(size.is_equal_approx(view.size), "the garden is larger than the screen")
			for id in PROPS:
				assert(view.has_point(prop_pos[id] + Vector2(0, 17)) and prop_pos[id].y < CARD_Y)
				assert(_prop_at(prop_pos[id] + Vector2(0, -22)) == id)
		slider.value = was
		assert(is_equal_approx(ScreenSize.current(), was))
	_close_modal()


## Every theme is well formed, a scope changes alone, and A/B flips both ways.
func _smoke_themes() -> void:
	assert(Themes.problems().is_empty(), "\n".join(Themes.problems()))
	var bad := {"bad": {"overworld": {"skyy": Color.RED, "sun": 3, "heap": {"shape": "cube"}, "ambient": {"count": 5000}}, "events": {"crowd": []}, "monsters": {"palette": [Color.RED]}, "sounds": {}}}
	assert(Themes.check(bad).size() == 7)
	assert(Themes.check({"faint": {"menus": {"dim": Color(0.3, 0.3, 0.3)}}}).size() == 2)
	var was: Dictionary = ThemeSwitcher.sides.duplicate(true)
	ThemeSwitcher.sides = {"a": {"monsters": "classic", "overworld": "classic", "events": "classic", "menus": "classic"}, "b": {"monsters": "dusk", "overworld": "dusk", "events": "dusk", "menus": "classic"}}
	ThemeSwitcher.use("a")
	var sky := Themes.color("overworld", "sky")
	ThemeSwitcher.pick("monsters", "dusk")
	assert(Themes.color("overworld", "sky") == sky)
	assert(Themes.monster_color(Data.PALETTES[0]) != Data.PALETTES[0])
	await _shot("41_theme_monsters_only")
	ThemeSwitcher.flip_btn.pressed.emit()
	assert(Themes.color("overworld", "sky") != sky)
	ThemeSwitcher.picker.visible = true
	await _shot("42_theme_b")
	ThemeSwitcher.picker.visible = false
	ThemeSwitcher.flip()
	assert(Themes.color("overworld", "sky") == sky)
	# Dark stands in for Classic, and for nothing else.
	ThemeSwitcher.set_mode("dark")
	assert(Themes.picks["menus"] == "dark" and Themes.picks["overworld"] == "dark")
	assert(Themes.picks["monsters"] == "dusk")
	ThemeSwitcher.set_mode("device")
	assert(ThemeSwitcher.is_dark() == ThemeSwitcher.device_dark())
	ThemeSwitcher.set_mode("light")
	assert(Themes.color("overworld", "sky") == sky)
	# Every holiday starts and ends on the right day, over New Year too.
	for day in [["2026-12-11", ""], ["2026-12-12", "christmas"], ["2026-12-31", "christmas"], ["2027-01-01", "christmas"], ["2027-01-02", "christmas"], ["2027-01-03", ""],
			["2027-10-19", ""], ["2027-10-20", "halloween"], ["2027-10-31", "halloween"], ["2027-11-01", ""],
			["2027-03-20", ""], ["2027-03-21", "easter"], ["2027-03-29", "easter"], ["2027-03-30", ""],
			["2028-04-08", ""], ["2028-04-09", "easter"], ["2028-04-17", "easter"], ["2028-04-18", ""], ["2028-02-29", ""]]:
		assert(Holidays.on(Holidays.parse(day[0])) == day[1], day[0])
	assert(Holidays.parse("2027-02-29").is_empty() and Holidays.parse("soon").is_empty())
	for id in Holidays.DATES:
		assert(Themes.THEMES.has(id))
	# A holiday goes before Dark, and neither replaces a theme that was picked.
	ThemeSwitcher.fake_date = Holidays.parse("2026-12-25")
	ThemeSwitcher.set_mode("dark")
	ThemeSwitcher.set_holidays(true)
	assert(Themes.picks == {"monsters": "dusk", "overworld": "christmas", "events": "christmas", "menus": "dark"})
	ThemeSwitcher.set_holidays(false)
	assert(Themes.picks["overworld"] == "dark")
	ThemeSwitcher.set_mode("light")
	ThemeSwitcher.fake_date = {}
	# An open panel takes on a new theme at once.
	_grove_panel()
	var button: Button = modal.find_children("", "Button", true, false)[0]
	var before: Color = button.get_theme_stylebox("normal").bg_color
	ThemeSwitcher.pick("menus", "dark")
	assert(button.get_theme_stylebox("normal").bg_color != before and modal.color == _ui("shade"))
	await _shot("43_menus_dark_only")
	_close_modal()
	for scope in Themes.SCOPES:
		ThemeSwitcher.pick(scope, "dark")
	await _shot("44_theme_dark")
	ThemeSwitcher.sides = was
	ThemeSwitcher.use("a")
