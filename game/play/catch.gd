class_name CatchGame
extends Control
## Jelly Catch playback (Daily Fair). Drag anywhere to steer the monster under
## the falling jellies; CatchSim holds the rules.

const TOP := 150.0
const GROUND_FROM_BOTTOM := 150.0
const MARGIN := 46.0

var sim := CatchSim.new()
var mon: Dictionary
var done := Callable()
var t := 0.0
var countdown := 2.0
var target := 0.5
var auto := false  # smoke test and demos: the sim's bot steers
var over := false
var floaters: Array = []
var splats: Array = []
var hop := 0.0
var facing := 1.0
var cont_btn: Button


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func start(monster: Dictionary, on_done: Callable) -> void:
	mon = monster
	done = on_done
	sim.setup(mon, Game.rng.randi())
	cont_btn = Button.new()
	cont_btn.text = "Continue"
	cont_btn.add_theme_font_size_override("font_size", 28)
	cont_btn.visible = false
	cont_btn.pressed.connect(_continue)
	add_child(cont_btn)


func _ground() -> float:
	return size.y - (90.0 if ScreenSize.short(size.y) else GROUND_FROM_BOTTOM)


func _px(x: float) -> float:
	return lerpf(MARGIN, size.x - MARGIN, x)


func _at(item: Dictionary) -> Vector2:
	return Vector2(_px(item["x"]), lerpf(TOP, _ground() - 30.0, item["y"]))


func _gui_input(ev: InputEvent) -> void:
	if (ev is InputEventMouseButton and ev.pressed) or ev is InputEventMouseMotion:
		target = clampf(inverse_lerp(MARGIN, size.x - MARGIN, ev.position.x), 0.0, 1.0)


func _say(pos: Vector2, text: String, color: Color, font_size := 20) -> void:
	floaters.append({"pos": pos, "text": text, "color": color, "size": font_size, "t": 1.0})


func _process(d: float) -> void:
	t += d
	hop = maxf(0.0, hop - d)
	for f in floaters:
		f["t"] -= d
		f["pos"] += Vector2(0, -40.0 * d)
	floaters = floaters.filter(func(f): return f["t"] > 0.0)
	for s in splats:
		s["t"] -= d
	splats = splats.filter(func(s): return s["t"] > 0.0)
	ScreenSize.place_continue(cont_btn, size)
	if countdown > 0.0:
		countdown -= d
		if countdown <= 0.0:
			Sfx.play("go")
	elif not over:
		if auto:
			target = sim.bot_target()
		var before := sim.x
		for ev in sim.step(d, target):
			var pos := Vector2(_px(ev["x"]), _ground() - 70.0)
			if ev["type"] == "splat":
				splats.append({"x": ev["x"], "kind": ev["kind"], "t": 0.6})
				if ev["kind"] != "rotten":
					Sfx.play("splat")
			elif ev["kind"] == "rotten":
				Sfx.play("yuck")
				_say(pos, "Yuck! %d" % ev["points"] if ev["points"] < 0 else "Yuck!", Color(0.75, 0.9, 0.4), 22)
			else:
				hop = 0.3
				Sfx.play("gold" if ev["kind"] == "gold" else "catch", randf_range(0.94, 1.08))
				_say(pos, "+%d" % ev["points"], Color(1.0, 0.9, 0.3) if ev["kind"] == "gold" else Color.WHITE, 26 if ev["kind"] == "gold" else 20)
		if absf(sim.x - before) > 0.0001:
			facing = signf(sim.x - before)
		if sim.finished:
			over = true
			Sfx.result(sim.result())
			cont_btn.visible = true
	queue_redraw()


func _continue() -> void:
	var cb := done
	var tier := sim.result()
	var summary := "%d points" % sim.score
	queue_free()
	cb.call(tier, summary)


func _jelly(at: Vector2, kind: String, squish := 1.0) -> void:
	var col := Color(0.95, 0.45, 0.6)
	if kind == "gold":
		col = Color(1.0, 0.82, 0.25)
	elif kind == "rotten":
		col = Color(0.5, 0.52, 0.3)
	Art.blob(self, at, 17.0 / squish, 15.0 * squish, col)
	Art.blob(self, at + Vector2(0, 5.0 * squish), 17.0 / squish, 9.0 * squish, col.darkened(0.15), 0.0, PI, 0.0)
	draw_circle(at + Vector2(-6, -6), 3.5, Color(1, 1, 1, 0.7))
	if kind == "rotten":
		for k in 3:
			var x := at.x - 10.0 + k * 10.0
			draw_polyline(PackedVector2Array([Vector2(x, at.y - 20.0), Vector2(x + 3.0 * sin(t * 6.0 + k), at.y - 27.0), Vector2(x, at.y - 34.0)]), Color(0.35, 0.45, 0.2), 2.0, true)
	elif kind == "gold":
		for k in 4:
			var a := t * 3.0 + k * TAU / 4.0
			draw_line(at + Vector2(cos(a), sin(a)) * 22.0, at + Vector2(cos(a), sin(a)) * 29.0, Color(1, 1, 0.7), 2.5)


func _draw() -> void:
	Art.use_ink("events")
	var ground := _ground()
	draw_rect(Rect2(0, 0, size.x, ground), Themes.color("events", "sky"))
	for i in 3:
		var cx := fposmod(t * (8.0 + i * 4.0) + i * 230.0, size.x + 160.0) - 80.0
		for k in 3:
			Art.blob(self, Vector2(cx + k * 22.0, 190.0 + i * 70.0 - (6.0 if k == 1 else 0.0)), 24.0, 13.0, Themes.color("events", "cloud"), 0.0, TAU, 0.0)
	draw_rect(Rect2(0, ground, size.x, size.y - ground), Themes.color("events", "ground"))
	draw_line(Vector2(0, ground), Vector2(size.x, ground), Themes.color("events", "ground_edge"), 3.0)
	for s in splats:
		var col := Color(0.5, 0.52, 0.3) if s["kind"] == "rotten" else (Color(1.0, 0.82, 0.25) if s["kind"] == "gold" else Color(0.95, 0.45, 0.6))
		col.a = s["t"] / 0.6
		Art.blob(self, Vector2(_px(s["x"]), ground + 4.0), 24.0, 6.0, col, 0.0, TAU, 0.0)
	var foot := Vector2(_px(sim.x), ground + 6.0)
	var moving := 1.0 if absf(target - sim.x) > 0.01 and sim.stun <= 0.0 and countdown <= 0.0 and not over else 0.0
	var pose := {"t": t, "facing": facing, "walk": moving, "lift": sin(hop / 0.3 * PI) * 22.0 + absf(sin(t * 12.0)) * 6.0 * moving, "mouth": "open" if hop > 0.0 else "", "sleep": sim.stun > 0.0, "squash": 0.8 if sim.stun > 0.0 else 1.0}
	Art.monster(self, foot, 1.3, Monsters.look(mon), pose)
	if sim.stun > 0.0:
		Art.text(self, foot + Vector2(0, -92), "bleh...", 15, Color(0.75, 0.9, 0.4), true, Art.INK)
	for item in sim.items:
		_jelly(_at(item), item["kind"], 1.0 + 0.08 * sin(t * 9.0 + item["x"] * 20.0))
	for f in floaters:
		var col: Color = f["color"]
		col.a = clampf(f["t"] / 0.4, 0.0, 1.0)
		Art.text(self, f["pos"], f["text"], f["size"], col, true, Color(0.1, 0.1, 0.12, col.a))
	# Header: score against the two targets, and the clock.
	draw_rect(Rect2(0, 0, size.x, 118), Themes.color("menus", "bar"))
	Art.text(self, Vector2(size.x / 2.0, 34), "Daily Fair: Jelly Catch", 20, Themes.color("menus", "text"))
	var bar := Rect2(40, 54, size.x - 80.0, 18)
	var top := float(Data.CATCH_GOLD) * 1.25
	draw_rect(bar, Themes.color("menus", "score"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(sim.score / top, 0.0, 1.0), bar.size.y)), Color(0.95, 0.45, 0.6))
	for mark in [[Data.CATCH_SILVER, "Silver", Themes.color("menus", "silver")], [Data.CATCH_GOLD, "Gold", Themes.color("menus", "gold")]]:
		var mx: float = bar.position.x + bar.size.x * float(mark[0]) / top
		draw_line(Vector2(mx, bar.position.y - 4.0), Vector2(mx, bar.end.y + 4.0), mark[2], 3.0)
		Art.text(self, Vector2(mx, bar.end.y + 22.0), "%s %d" % [mark[1], mark[0]], 13, mark[2])
	draw_rect(bar, Art.INK, false, 2.0)
	Art.text(self, Vector2(40, 100), "Points: %d" % sim.score, 17, Themes.color("menus", "text"), false)
	var clock := "%d s" % int(ceil(sim.time_left()))
	Art.text(self, Vector2(size.x - 40.0 - ThemeDB.fallback_font.get_string_size(clock, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, 100), clock, 17, Themes.color("menus", "text"), false)
	if countdown > 0.0:
		Art.text(self, Vector2(size.x / 2.0, size.y * 0.4), "Ready..." if countdown > 0.7 else "Go!", 40, Color.WHITE, true, Art.INK)
		Art.text(self, Vector2(size.x / 2.0, size.y * 0.4 + 44.0), "Drag to run. Catch jellies, dodge the rotten ones.", 15, Color.WHITE, true, Art.INK)
	elif over:
		var tier := sim.result()
		Art.text(self, Vector2(size.x / 2.0, size.y * 0.4), "%s RESULT!" % Data.FAIR_RESULTS[tier].to_upper(), 38, Color(1.0, 0.9, 0.3) if tier > 0 else Color.WHITE, true, Art.INK)
		Art.text(self, Vector2(size.x / 2.0, size.y * 0.4 + 40.0), "%d points from %d jellies" % [sim.score, sim.caught], 17, Color.WHITE, true, Art.INK)
