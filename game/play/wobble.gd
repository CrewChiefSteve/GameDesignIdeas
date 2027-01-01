class_name WobbleGame
extends Control
## Egg Wobble playback (Daily Fair). Drag left or right of the monster to
## shuffle it under the tipping egg; WobbleSim holds the rules.

const GROUND_FROM_BOTTOM := 190.0

var sim := WobbleSim.new()
var mon: Dictionary
var done := Callable()
var t := 0.0
var countdown := 2.0
var lean := 0.0
var auto := false  # smoke test and demos: a steady bot leans
var over := false
var floaters: Array = []
var gust := 0.0
var gust_dir := 1.0
var fallen: Array = []  # {pos, vel, spin, rot}: eggs on their way down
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
	return size.y - (100.0 if ScreenSize.short(size.y) else GROUND_FROM_BOTTOM)


## Where the monster stands: it shuffles toward the side it leans.
func _foot() -> Vector2:
	return Vector2(size.x / 2.0 + lean * 70.0, _ground() + 6.0)


func _head() -> Vector2:
	return _foot() + Vector2(0, -84.0)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and not ev.pressed:
		lean = 0.0
	elif (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventMouseMotion and ev.button_mask != 0):
		lean = clampf((ev.position.x - size.x / 2.0) / (size.x * 0.3), -1.0, 1.0)


func _say(pos: Vector2, text: String, color: Color, font_size := 20) -> void:
	floaters.append({"pos": pos, "text": text, "color": color, "size": font_size, "t": 1.2})


func _process(d: float) -> void:
	t += d
	gust = maxf(0.0, gust - d)
	for f in floaters:
		f["t"] -= d
		f["pos"] += Vector2(0, -36.0 * d)
	floaters = floaters.filter(func(f): return f["t"] > 0.0)
	for e in fallen:
		e["vel"] += Vector2(0, 900.0 * d)
		e["pos"] += e["vel"] * d
		e["rot"] += e["spin"] * d
	fallen = fallen.filter(func(e): return e["pos"].y < size.y + 60.0)
	ScreenSize.place_continue(cont_btn, size)
	if countdown > 0.0:
		countdown -= d
		if countdown <= 0.0:
			Sfx.play("go")
	elif not over:
		if auto:
			lean = clampf(2.0 * sim.tilt + 0.5 * sim.spin, -1.0, 1.0)
		var egg_at := _egg_at()
		for ev in sim.step(d, lean):
			if ev["type"] == "gust":
				gust = 0.5
				Sfx.play("gust", randf_range(0.9, 1.1))
				gust_dir = ev["dir"]
			else:
				Sfx.play("drop")
				fallen.append({"pos": egg_at, "vel": Vector2(ev["dir"] * 170.0, -120.0), "spin": ev["dir"] * 7.0, "rot": ev["dir"] * 0.9})
				_say(_head() + Vector2(0, -90), "Splat!" if sim.eggs_left > 0 else "That's the last egg!", Color(1.0, 0.6, 0.5), 22)
		if sim.finished:
			over = true
			Sfx.result(sim.result())
			lean = 0.0
			cont_btn.visible = true
	queue_redraw()


func _continue() -> void:
	var cb := done
	var tier := sim.result()
	var summary := "%d seconds balanced" % sim.score()
	queue_free()
	cb.call(tier, summary)


## The egg's foot: it slides across the head as it tips.
func _egg_at() -> Vector2:
	return _head() + Vector2(sim.tilt * 34.0, absf(sim.tilt) * 10.0)


func _draw() -> void:
	Art.use_ink("events")
	var ground := _ground()
	draw_rect(Rect2(0, 0, size.x, ground), Themes.color("events", "sky"))
	for i in 3:
		var cx := fposmod(t * (8.0 + i * 4.0) + i * 230.0, size.x + 160.0) - 80.0
		for k in 3:
			Art.blob(self, Vector2(cx + k * 22.0, 200.0 + i * 70.0 - (6.0 if k == 1 else 0.0)), 24.0, 13.0, Themes.color("events", "cloud"), 0.0, TAU, 0.0)
	draw_rect(Rect2(0, ground, size.x, size.y - ground), Themes.color("events", "ground"))
	draw_line(Vector2(0, ground), Vector2(size.x, ground), Themes.color("events", "ground_edge"), 3.0)
	if gust > 0.0:
		for k in 5:
			var y := ground - 60.0 - k * 44.0
			var x := size.x / 2.0 - gust_dir * 150.0 + gust_dir * (1.0 - gust / 0.5) * 240.0 + sin(k * 2.3) * 40.0
			draw_line(Vector2(x, y), Vector2(x + gust_dir * 70.0, y), Color(1, 1, 1, gust * 1.6), 3.0)
	var foot := _foot()
	var playing := countdown <= 0.0 and not over
	var holding := playing and sim.pause <= 0.0
	var pose := {"t": t, "facing": signf(lean) if absf(lean) > 0.05 else 1.0, "walk": 1.0 if absf(lean) > 0.05 and playing else 0.0, "lift": absf(sin(t * 12.0)) * 4.0 * absf(lean), "mouth": "open" if holding and absf(sim.tilt) > 0.6 else "", "squash": 0.92 if holding else 1.0}
	Art.monster(self, foot, 1.4, Monsters.look(mon), pose)
	if holding or countdown > 0.0:
		Art.egg(self, _egg_at(), 1.15, sim.tilt * 0.9)
	for e in fallen:
		Art.egg(self, e["pos"], 1.15, e["rot"], 2)
	for f in floaters:
		var col: Color = f["color"]
		col.a = clampf(f["t"] / 0.4, 0.0, 1.0)
		Art.text(self, f["pos"], f["text"], f["size"], col, true, Color(0.1, 0.1, 0.12, col.a))
	# Tilt gauge under the monster: the needle must stay off the red ends.
	var gauge := Rect2(size.x / 2.0 - 150.0, ground + 44.0, 300, 16)
	draw_rect(gauge, Color(0.4, 0.8, 0.4))
	draw_rect(Rect2(gauge.position, Vector2(45, 16)), Color(0.9, 0.35, 0.3))
	draw_rect(Rect2(gauge.end - Vector2(45, 16), Vector2(45, 16)), Color(0.9, 0.35, 0.3))
	draw_rect(gauge, Art.INK, false, 2.0)
	var nx := gauge.get_center().x + clampf(sim.tilt, -1.0, 1.0) * 150.0
	draw_colored_polygon(PackedVector2Array([Vector2(nx - 9.0, gauge.position.y - 12.0), Vector2(nx + 9.0, gauge.position.y - 12.0), Vector2(nx, gauge.position.y + 6.0)]), Color.WHITE)
	Art.text(self, Vector2(gauge.get_center().x, gauge.end.y + 22.0), "Drag toward the side the egg is tipping", 13, Color.WHITE, true, Art.INK)
	# Header: seconds balanced against the two targets, and eggs left.
	draw_rect(Rect2(0, 0, size.x, 118), Themes.color("menus", "bar"))
	Art.text(self, Vector2(size.x / 2.0, 34), "Daily Fair: Egg Wobble", 20, Themes.color("menus", "text"))
	var bar := Rect2(40, 54, size.x - 80.0, 18)
	var top := float(Data.WOBBLE_GOLD) * 1.25
	draw_rect(bar, Themes.color("menus", "score"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(sim.balanced / top, 0.0, 1.0), bar.size.y)), Color(0.96, 0.93, 0.82))
	for mark in [[Data.WOBBLE_SILVER, "Silver", Themes.color("menus", "silver")], [Data.WOBBLE_GOLD, "Gold", Themes.color("menus", "gold")]]:
		var mx: float = bar.position.x + bar.size.x * float(mark[0]) / top
		draw_line(Vector2(mx, bar.position.y - 4.0), Vector2(mx, bar.end.y + 4.0), mark[2], 3.0)
		Art.text(self, Vector2(mx, bar.end.y + 22.0), "%s %d s" % [mark[1], mark[0]], 13, mark[2])
	draw_rect(bar, Art.INK, false, 2.0)
	Art.text(self, Vector2(40, 100), "Balanced: %d s" % sim.score(), 17, Themes.color("menus", "text"), false)
	for i in sim.eggs_left - int(holding or countdown > 0.0):
		Art.egg(self, Vector2(size.x - 52.0 - i * 26.0, 110), 0.55)
	if countdown > 0.0:
		Art.text(self, Vector2(size.x / 2.0, size.y * 0.3), "Ready..." if countdown > 0.7 else "Go!", 40, Color.WHITE, true, Art.INK)
		Art.text(self, Vector2(size.x / 2.0, size.y * 0.3 + 44.0), "Keep the egg on its head. It gets wobblier the longer it stays up.", 14, Color.WHITE, true, Art.INK)
	elif over:
		var tier := sim.result()
		Art.text(self, Vector2(size.x / 2.0, size.y * 0.3), "%s RESULT!" % Data.FAIR_RESULTS[tier].to_upper(), 38, Color(1.0, 0.9, 0.3) if tier > 0 else Color.WHITE, true, Art.INK)
		Art.text(self, Vector2(size.x / 2.0, size.y * 0.3 + 40.0), "%d seconds balanced across %d eggs" % [sim.score(), Data.WOBBLE_EGGS], 17, Color.WHITE, true, Art.INK)
