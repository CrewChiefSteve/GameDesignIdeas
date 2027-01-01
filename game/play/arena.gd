class_name Arena
extends Control
## Full-screen match playback. Steps a RaceSim or BrawlSim and animates what it reports.

const PPU := 21.0  # race: pixels per track unit

var sim
var event := ""
var title := ""
var done := Callable()
var t := 0.0
var accum := 0.0
var over := false
var floaters: Array = []
var queue: Array = []
var lunge := [0.0, 0.0]
var flash := [0.0, 0.0]
var hop := [0.0, 0.0]
var shown_hp := [1.0, 1.0]
var shake := 0.0
var confetti: Array = []
var cheer_btn: Button
var cont_btn: Button
var stance_btns := {}
var pulse := 0.0
# Width follows the screen; everything horizontal is placed from W and CX.
var W := 540.0
var CX := 270.0
var H := 960.0
# The scene is authored 960 tall; OY centres it and DY moves the bottom panel.
var OY := 0.0
var DY := 0.0
var BRAWL_X := [170.0, 370.0]
# Heights that close up on a short screen (see _fit).
var LANE_Y := [520.0, 660.0]
var BRAWL_Y := 640.0
var STANDS_Y := 300.0
var PANEL_Y := 740.0
var ROUND_Y := 230.0
var TIP_Y := 200.0
var WIN_Y := 330.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _btn(text: String, rect: Rect2, cb: Callable, font_size := 20) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_size_override("font_size", font_size)
	b.pressed.connect(cb)
	add_child(b)
	return b


func _fit() -> void:
	W = maxf(540.0, size.x)
	CX = W / 2.0
	H = maxf(ScreenSize.LEAST.y, size.y)
	var tight := ScreenSize.short(H)
	var brawl := event == "brawl"
	DY = 0.0 if tight else H - 960.0
	OY = DY / 2.0
	PANEL_Y = 740.0 + DY
	LANE_Y = [520.0, 660.0]
	BRAWL_Y = 640.0
	STANDS_Y = 330.0 if brawl else 300.0
	ROUND_Y = 230.0
	TIP_Y = 262.0 if brawl else 200.0
	WIN_Y = 330.0 + OY
	if tight:
		# Stand everything on the button panel and drop the empty space.
		PANEL_Y = H - (156.0 if brawl else 96.0)
		var lanes := clampf((PANEL_Y - 230.0) / 2.0, 100.0, 140.0)
		LANE_Y = [PANEL_Y - 48.0 - lanes, PANEL_Y - 48.0]
		BRAWL_Y = PANEL_Y - 66.0
		STANDS_Y = BRAWL_Y - 230.0 if brawl else LANE_Y[0] - 195.0
		ROUND_Y = 176.0
		TIP_Y = 202.0 if brawl else 172.0
		# In a brawl the stance buttons are gone by then, which leaves a gap.
		WIN_Y = PANEL_Y + 50.0 if brawl else H * 0.45
	BRAWL_X = [CX - 100.0, CX + 100.0]
	if cheer_btn != null:
		for b: Button in [cheer_btn, cont_btn]:
			b.position = Vector2(40.0, H - 84.0 if tight else 820.0 + DY)
			b.size = Vector2(W - 80.0, 72.0 if tight else 110.0)
		var x := CX - 230.0
		for id in stance_btns:
			stance_btns[id].position = Vector2(x, H - 148.0 if tight else 750.0 + DY)
			x += 156.0


func start(title_text: String, event_id: String, mon: Dictionary, opp: Dictionary, ctx: Dictionary, stance: String, on_done: Callable) -> void:
	title = title_text
	event = event_id
	done = on_done
	sim = Cups.make_sim(event, mon, opp, ctx, stance, Game.rng.randi())
	cheer_btn = _btn("CHEER!", Rect2(40, 820, 460, 110), cheer, 34)
	cont_btn = _btn("Continue", Rect2(40, 820, 460, 110), _continue, 30)
	cont_btn.visible = false
	if event == "brawl":
		var x := 40.0
		for id in BrawlSim.STANCES:
			var b := _btn(BrawlSim.STANCES[id], Rect2(x, 750, 147, 56), _set_stance.bind(id), 17)
			b.toggle_mode = true
			b.button_pressed = id == stance
			stance_btns[id] = b
			x += 156.0
	_fit()
	_say(Vector2(CX, minf(300.0, H * 0.45)), "%s vs %s" % [mon["name"], opp["name"]], Color.WHITE, 26, 2.0)


func _set_stance(id: String) -> void:
	sim.set_stance(0, id)
	for k in stance_btns:
		stance_btns[k].button_pressed = k == id


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.position.y < PANEL_Y:
		cheer()


func cheer() -> void:
	if over:
		return
	var ev: Dictionary = sim.cheer(0)
	if not ev.is_empty():
		pulse = 0.4
		_apply(ev)


func _say(pos: Vector2, text: String, color := Color.WHITE, size := 18, life := 1.3) -> void:
	floaters.append({"pos": pos, "text": text, "color": color, "size": size, "t": life, "life": life})


func _where(i: int) -> Vector2:
	if event == "sprint":
		return Vector2(_race_x(i), LANE_Y[i] - 95.0)
	return Vector2(BRAWL_X[i], BRAWL_Y - 150.0)


## Shows one sim event.
func _apply(ev: Dictionary) -> void:
	var who: int = ev["who"]
	match ev["type"]:
		"cheer":
			if ev["ok"]:
				_say(_where(who), "Heard you!", Color(1.0, 0.9, 0.3), 20)
				hop[who] = 0.35
			else:
				_say(_where(who), "...ignores you", Color(0.85, 0.85, 0.9))
		"lead":
			_say(_where(who), "takes the lead!", Color.WHITE)
		"wind":
			_say(_where(who), "Second Wind!", Color(0.5, 0.9, 1.0), 22)
			shown_hp[who] = minf(1.0, shown_hp[who] + 0.3)
		"hesitate":
			_say(_where(who), "loses its nerve", Color(0.85, 0.85, 0.9))
		"miss":
			lunge[who] = 0.3
			hop[1 - who] = 0.3
			_say(_where(1 - who), "dodge!", Color.WHITE)
		"hit":
			lunge[who] = 0.3
			flash[1 - who] = 0.3
			shown_hp[1 - who] = maxf(0.0, shown_hp[1 - who] - float(ev["dmg"]) / float(sim.max_hp[1 - who]))
			var big: bool = ev["crit"] or ev["read"]
			var label := "-%d" % int(round(ev["dmg"]))
			if ev["crit"]:
				label += " CRIT!"
			elif ev["read"]:
				label += " read it!"
			_say(_where(1 - who), label, Color(1.0, 0.45, 0.35) if big else Color(1.0, 0.85, 0.8), 26 if big else 20)
			if big:
				shake = 0.25
		"ko":
			shown_hp[1 - who] = 0.0
		"timeout":
			_say(Vector2(CX, 250), "Time!", Color.WHITE, 26)


func _process(d: float) -> void:
	t += d
	if not is_equal_approx(maxf(540.0, size.x), W) or not is_equal_approx(maxf(ScreenSize.LEAST.y, size.y), H):
		_fit()
	pulse = maxf(0.0, pulse - d)
	shake = maxf(0.0, shake - d)
	for i in 2:
		lunge[i] = maxf(0.0, lunge[i] - d)
		flash[i] = maxf(0.0, flash[i] - d)
		hop[i] = maxf(0.0, hop[i] - d)
	for f in floaters:
		f["t"] -= d
		f["pos"] += Vector2(0, -28.0 * d)
	floaters = floaters.filter(func(f): return f["t"] > 0.0)
	for c in confetti:
		c["pos"] += c["vel"] * d
		c["vel"] += Vector2(0, 260.0 * d)
	if not over:
		accum += d
		var interval: float = sim.dt if event == "sprint" else 0.95
		while accum >= interval and not sim.finished:
			accum -= interval
			var events: Array = sim.step()
			if event == "sprint":
				for ev in events:
					if ev["type"] != "finish":
						_apply(ev)
			else:
				# Stagger the two strikes of a round so each one reads.
				var strike := -1
				for ev in events:
					if ev["type"] in ["hit", "miss", "hesitate"]:
						strike += 1
					queue.append({"at": t + maxi(strike, 0) * 0.42 + (0.12 if ev["type"] in ["ko", "wind"] else 0.0), "ev": ev})
		while not queue.is_empty() and queue[0]["at"] <= t:
			_apply(queue.pop_front()["ev"])
		if sim.finished and queue.is_empty():
			_finish()
	cheer_btn.text = "CHEER!  (%d left)" % sim.cheers[0]
	cheer_btn.disabled = sim.cheers[0] <= 0
	queue_redraw()


func _finish() -> void:
	over = true
	cheer_btn.visible = false
	for k in stance_btns:
		stance_btns[k].visible = false
	cont_btn.visible = true
	if sim.winner == 0:
		for i in Flare.count(Themes.of("events", "confetti")):
			confetti.append({"pos": Vector2(randf() * W, randf_range(-200.0, 0.0)), "vel": Vector2(randf_range(-40, 40), randf_range(60, 220)), "i": i})


func _continue() -> void:
	var cb := done
	var won: bool = sim.winner == 0
	queue_free()
	cb.call(won)


# --- drawing ---------------------------------------------------------------

func _focus() -> float:
	return clampf((sim.pos[0] + sim.pos[1]) / 2.0, 8.0, RaceSim.LENGTH - 6.0)


func _race_x(i: int) -> float:
	return clampf(CX + (minf(sim.pos[i], RaceSim.LENGTH + 3.0) - _focus()) * PPU, 40.0, W - 40.0)


func _crowd(y: float, scroll: float, excited: float) -> void:
	var crowd: Array = Themes.of("events", "crowd")
	for i in int((W + 80.0) / 18.2):
		var x := fposmod(i * 37.0 - scroll, W + 80.0) - 40.0
		var bob := absf(sin(t * (5.0 + excited * 6.0) + i * 1.7)) * (3.0 + excited * 8.0)
		draw_circle(Vector2(x, y + (i % 3) * 14.0 - bob), 9.0, crowd[i % crowd.size()].darkened(0.15))
		draw_circle(Vector2(x - 3.0, y + (i % 3) * 14.0 - bob - 2.0), 1.6, Art.INK)
		draw_circle(Vector2(x + 3.0, y + (i % 3) * 14.0 - bob - 2.0), 1.6, Art.INK)


func _draw() -> void:
	Art.use_ink("events")
	var off := Vector2(randf_range(-6, 6), randf_range(-4, 4)) if shake > 0.0 else Vector2.ZERO
	draw_set_transform(off + Vector2(0, OY))
	draw_rect(Rect2(-10, -10.0 - OY, W + 20.0, H + 20.0), Themes.color("events", "sky"))
	if event == "sprint":
		_draw_race()
	else:
		_draw_brawl()
	var paper: Dictionary = Themes.of("events", "confetti")
	for c in confetti:
		Flare.bit(self, paper["shape"], c["pos"], minf(paper["size"], Flare.MAX_SIZE), Flare.tint(paper, c["i"]), t * 2.0 + c["i"])
	for f in floaters:
		var col: Color = f["color"]
		col.a = clampf(f["t"] / 0.4, 0.0, 1.0)
		Art.text(self, f["pos"], f["text"], f["size"], col, true, Color(0.1, 0.1, 0.12, col.a))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0, 0, W, 64), Themes.color("menus", "bar"))
	Art.text(self, Vector2(CX, 40), title, 20, Themes.color("menus", "text"))
	draw_rect(Rect2(0, PANEL_Y, W, 220), Themes.color("menus", "bar"))
	if over:
		var won: bool = sim.winner == 0
		Art.text(self, Vector2(CX, WIN_Y), "%s WINS!" % sim.c[sim.winner]["name"].to_upper(), 40, Color(1.0, 0.9, 0.3) if won else Color(1.0, 0.55, 0.5), true, Art.INK)


func _draw_race() -> void:
	var focus := _focus()
	var excited := 1.0 if over or absf(sim.pos[0] - sim.pos[1]) < 3.0 else 0.3
	draw_rect(Rect2(-10, STANDS_Y, W + 20.0, 90), Themes.color("events", "stands"))
	_crowd(STANDS_Y + 25.0, focus * PPU * 0.6, excited)
	draw_rect(Rect2(-10, STANDS_Y + 85.0, W + 20.0, PANEL_Y - OY - STANDS_Y - 70.0), Themes.color("events", "ground"))
	for i in 2:
		draw_rect(Rect2(-10, LANE_Y[i] - 62.0, W + 20.0, 78), Themes.color("events", "lane"))
		draw_rect(Rect2(-10, LANE_Y[i] - 62.0, W + 20.0, 78), Themes.color("events", "lane_edge"), false, 3.0)
	for u in range(int(focus - CX / PPU) - 1, int(focus + CX / PPU) + 2):
		var x := CX + (u - focus) * PPU
		if u % 5 == 0 and u >= 0 and u <= 100:
			for i in 2:
				draw_line(Vector2(x, LANE_Y[i] - 60.0), Vector2(x, LANE_Y[i] + 14.0), Color(1, 1, 1, 0.45), 2.0)
		if u % 25 == 0 and u > 0 and u < 100:
			Art.text(self, Vector2(x, LANE_Y[0] - 100.0), "%d" % u, 16, Color.WHITE, true, Art.INK)
	var fx := CX + (RaceSim.LENGTH - focus) * PPU
	if fx < W + 20.0:
		for row in int((LANE_Y[1] - LANE_Y[0] + 100.0) / 8.0):
			for k in 2:
				draw_rect(Rect2(fx + k * 8.0, LANE_Y[0] - 80.0 + row * 8.0, 8, 8), Color.WHITE if (row + k) % 2 == 0 else Art.INK)
		Art.text(self, Vector2(fx + 8.0, LANE_Y[0] - 90.0), "FINISH", 16, Color.WHITE, true, Art.INK)
	for i in 2:
		var who: Dictionary = sim.c[i]
		var x := _race_x(i)
		var running := 0.0 if over and sim.winner != i else 1.0
		if sim.boost[i] > 0.0:
			for k in 4:
				draw_line(Vector2(x - 50.0 - k * 9.0, LANE_Y[i] - 20.0 - k * 14.0), Vector2(x - 95.0 - k * 9.0, LANE_Y[i] - 20.0 - k * 14.0), Color.WHITE, 3.0)
		if fmod(t * 9.0 + i, 1.0) < 0.5 and running > 0.0:
			draw_circle(Vector2(x - 34.0, LANE_Y[i] - 4.0), 5.0, Themes.color("events", "dust"))
		var pose := {"t": t + i * 0.3, "walk": running, "lift": absf(sin(t * 12.0 + i)) * 9.0 * running + sin(hop[i] / 0.35 * PI) * 26.0, "mouth": "open" if sim.boost[i] > 0.0 else ""}
		Art.monster(self, Vector2(x, LANE_Y[i]), 1.5, who["look"], pose)
		Art.text(self, Vector2(x, LANE_Y[i] + 34.0), who["name"], 16, Color.WHITE, true, Art.INK)
	# Progress strip.
	draw_line(Vector2(40, 110), Vector2(W - 40.0, 110), Color.WHITE, 6.0)
	draw_line(Vector2(W - 40.0, 96), Vector2(W - 40.0, 124), Art.INK, 4.0)
	for i in 2:
		var px := lerpf(40.0, W - 40.0, clampf(sim.pos[i] / RaceSim.LENGTH, 0.0, 1.0))
		draw_circle(Vector2(px, 110), 11.0, Themes.monster_color(sim.c[i]["look"]["color"]))
		draw_arc(Vector2(px, 110), 11.0, 0.0, TAU, 20, Art.INK, 2.5, true)
		Art.text(self, Vector2(px, 92.0 if i == 0 else 145.0), sim.c[i]["name"], 13, Color.WHITE, true, Art.INK)
	if not over:
		Art.text(self, Vector2(CX, TIP_Y), "Tap the track or the button to cheer", 15, Color(1, 1, 1, 0.8), true, Art.INK)
	if pulse > 0.0:
		draw_arc(Vector2(_race_x(0), LANE_Y[0] - 40.0), 90.0 * (1.0 - pulse / 0.4) + 20.0, 0.0, TAU, 32, Color(1, 0.9, 0.3, pulse * 2.0), 4.0)


func _draw_brawl() -> void:
	draw_rect(Rect2(-10, STANDS_Y, W + 20.0, 120), Themes.color("events", "stands"))
	_crowd(STANDS_Y + 30.0, 0.0, 1.0 if shake > 0.0 or over else 0.4)
	draw_rect(Rect2(-10, STANDS_Y + 115.0, W + 20.0, PANEL_Y - OY - STANDS_Y - 100.0), Themes.color("events", "ground"))
	Art.blob(self, Vector2(CX, BRAWL_Y), 240.0, 70.0, Themes.color("events", "ring"), 0.0, TAU, 3.0)
	Art.arc(self, Vector2(CX, BRAWL_Y), 150.0, 42.0, 0.0, TAU, Color(1, 1, 1, 0.5), 3.0)
	for i in 2:
		var who: Dictionary = sim.c[i]
		var dir := 1.0 if i == 0 else -1.0
		var x: float = BRAWL_X[i] + dir * sin(lunge[i] / 0.3 * PI) * 110.0
		x -= dir * sin(flash[i] / 0.3 * PI) * 22.0
		var lost: bool = over and sim.winner != i
		var pose := {"t": t + i, "facing": dir, "lift": sin(hop[i] / 0.3 * PI) * 44.0 + absf(sin(t * 5.0 + i)) * 4.0, "squash": 0.6 if lost else 1.0, "sleep": lost, "mouth": "open" if lunge[i] > 0.0 else ""}
		Art.monster(self, Vector2(x, BRAWL_Y + 10.0), 2.1, who["look"], pose)
		if flash[i] > 0.0:
			Flare.burst(self, Vector2(x, BRAWL_Y - 55.0), Themes.of("events", "impact"), t)
		# HP bar and name.
		var bar := Rect2(BRAWL_X[i] - 90.0, 130, 180, 22)
		draw_rect(bar, Color(0.25, 0.25, 0.28))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * shown_hp[i], bar.size.y)), Color(0.9, 0.3, 0.25) if shown_hp[i] < 0.3 else Color(0.4, 0.8, 0.4))
		draw_rect(bar, Art.INK, false, 3.0)
		Art.text(self, Vector2(BRAWL_X[i], 120), who["name"], 18, Color.WHITE, true, Art.INK)
		Art.text(self, Vector2(BRAWL_X[i], 176), BrawlSim.STANCES[who["stance"]], 14, Color.WHITE, true, Art.INK)
	Art.text(self, Vector2(CX, ROUND_Y), "Round %d" % sim.round_no, 18, Color.WHITE, true, Art.INK)
	if not over:
		Art.text(self, Vector2(CX, TIP_Y), "A cheer that lands makes the next hit certain", 14, Color(1, 1, 1, 0.8), true, Art.INK)
