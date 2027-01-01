class_name ShoveGame
extends Control
## Boulder Shove playback (Daily Fair). Tap anywhere as the ring closes on the
## beat to shove the boulder up the ramp; ShoveSim holds the rules.

const PX_PER_M := 34.0
const SLOPE := Vector2(0.86, -0.5)  # one unit along the ramp, on screen

var sim := ShoveSim.new()
var mon: Dictionary
var done := Callable()
var t := 0.0
var auto := false  # smoke test and demos: taps land on the beat
var over := false
var floaters: Array = []
var lunge := 0.0
var slip := 0.0
var flash := 0.0
var flash_col := Color.WHITE
var ticked := 0  # beats that have already clicked
var shown := 0.0  # boulder height as drawn, eased toward the sim's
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


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and not over:
		_tap()


func _say(pos: Vector2, text: String, color: Color, font_size := 22) -> void:
	floaters.append({"pos": pos, "text": text, "color": color, "size": font_size, "t": 0.9})


func _tap() -> void:
	var ev := sim.tap()
	if ev.is_empty():
		return
	var at := _boulder() + Vector2(0, -80)
	match ev["type"]:
		"perfect":
			Sfx.play("perfect")
			lunge = 0.25
			flash = 0.3
			flash_col = Color(1.0, 0.9, 0.3)
			_say(at, "Perfect! +%.1f m" % ev["gain"], flash_col, 24)
		"good":
			Sfx.play("good")
			lunge = 0.25
			flash = 0.3
			flash_col = Color.WHITE
			_say(at, "Good +%.1f m" % ev["gain"], Color.WHITE)
		_:
			Sfx.play("slip")
			slip = 0.35
			flash = 0.3
			flash_col = Color(1.0, 0.5, 0.45)
			_say(at, "Slip!", flash_col)


func _process(d: float) -> void:
	t += d
	lunge = maxf(0.0, lunge - d)
	slip = maxf(0.0, slip - d)
	flash = maxf(0.0, flash - d)
	for f in floaters:
		f["t"] -= d
		f["pos"] += Vector2(0, -40.0 * d)
	floaters = floaters.filter(func(f): return f["t"] > 0.0)
	ScreenSize.place_continue(cont_btn, size)
	if not over:
		var i := sim.next_beat()
		if auto and i >= 0 and not sim.judged[i] and sim.time + d >= sim.beats[i]:
			sim.step(sim.beats[i] - sim.time)
			_tap()
		else:
			sim.step(d)
		# A click on every beat, so the rhythm can be heard as well as seen.
		while ticked < sim.beats.size() and sim.time >= sim.beats[ticked]:
			ticked += 1
			Sfx.play("tick")
		if sim.finished:
			over = true
			Sfx.result(sim.result())
			cont_btn.visible = true
	shown = lerpf(shown, sim.height, minf(1.0, d * 12.0))
	queue_redraw()


func _continue() -> void:
	var cb := done
	var tier := sim.result()
	var summary := "%d metres up the ramp" % sim.score()
	queue_free()
	cb.call(tier, summary)


## Where the boulder sits on screen. The ramp scrolls; the boulder stays put.
func _boulder() -> Vector2:
	return Vector2(size.x * 0.56, size.y * 0.56)


## Screen position of a point `metres` up the ramp.
func _on_ramp(metres: float) -> Vector2:
	return _boulder() + Vector2(0, 34) + SLOPE * (metres - shown) * PX_PER_M


func _draw() -> void:
	Art.use_ink("events")
	draw_rect(Rect2(Vector2.ZERO, size), Themes.color("events", "sky"))
	for i in 3:
		var cx := fposmod(t * (8.0 + i * 4.0) + i * 230.0 - shown * 6.0, size.x + 160.0) - 80.0
		for k in 3:
			Art.blob(self, Vector2(cx + k * 22.0, 180.0 + i * 64.0 - (6.0 if k == 1 else 0.0)), 24.0, 13.0, Themes.color("events", "cloud"), 0.0, TAU, 0.0)
	# The ramp: a hillside filled below the slope line, with a post every metre.
	var a := _on_ramp(shown - 30.0)
	var b := _on_ramp(shown + 30.0)
	draw_colored_polygon(PackedVector2Array([a, b, Vector2(b.x, a.y)]), Themes.color("events", "ground"))
	draw_line(a, b, Themes.color("events", "ground_edge"), 4.0)
	for m in range(maxi(0, int(shown) - 12), int(shown) + 14):
		var p := _on_ramp(m)
		draw_line(p, p + Vector2(0, 10), Themes.color("events", "ground_edge"), 2.0)
		if m > 0 and m % 5 == 0:
			Art.text(self, p + Vector2(0, 30), "%d m" % m, 13, Color.WHITE, true, Art.INK)
	for mark in [[Data.SHOVE_SILVER, "Silver", Color(0.85, 0.87, 0.92)], [Data.SHOVE_GOLD, "Gold", Color(1.0, 0.82, 0.25)]]:
		var p := _on_ramp(mark[0])
		draw_line(p, p + Vector2(0, -70), Art.INK, 3.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -70), p + Vector2(0, -46), p + Vector2(34.0 + sin(t * 4.0) * 3.0, -58)]), mark[2])
		Art.text(self, p + Vector2(0, -78), mark[1], 14, mark[2], true, Art.INK)
	var peak := _on_ramp(sim.peak)
	draw_line(peak + Vector2(0, -6), peak + Vector2(0, -26), Color(1, 1, 1, 0.8), 2.0)
	Art.text(self, peak + Vector2(0, -32), "best", 11, Color(1, 1, 1, 0.9), true, Art.INK)
	# Boulder and monster. A slip shakes the boulder back onto the monster.
	var back := sin(slip / 0.35 * PI) * 14.0
	var push := sin(lunge / 0.25 * PI) * 14.0
	var rock := _boulder() - SLOPE * back + Vector2(randf_range(-2, 2), randf_range(-2, 2)) * (1.0 if slip > 0.0 else 0.0)
	var foot := _boulder() + Vector2(0, 34) - SLOPE * (58.0 + back - push)
	Art.monster(self, foot, 1.3, Monsters.look(mon), {"t": t, "facing": 1.0, "walk": 1.0 if lunge > 0.0 else 0.0, "squash": 0.85 if slip > 0.0 else 1.0, "mouth": "open" if lunge > 0.0 or slip > 0.0 else ""})
	Art.blob(self, rock, 36.0, 34.0, Themes.color("events", "boulder"))
	var roll := shown * 1.1
	for k in 3:
		var spot := Vector2(cos(roll + k * 2.1), sin(roll + k * 2.1)) * 17.0
		Art.blob(self, rock + spot, 6.0, 5.0, Themes.color("events", "boulder_spots"), 0.0, TAU, 1.5)
	# The beat: a ring closes on the boulder and should be tapped as it lands.
	if not over:
		var ring := Color(1, 1, 1, 0.9) if flash <= 0.0 else flash_col
		draw_arc(rock, 46.0, 0.0, TAU, 40, ring, 4.0 + flash * 14.0, true)
		if sim.next_beat() >= 0:
			draw_arc(rock, 46.0 + sim.beat_gap() * 110.0, 0.0, TAU, 48, Color(1.0, 0.9, 0.3, 1.0 - sim.beat_gap() * 0.7), 5.0, true)
	for f in floaters:
		var col: Color = f["color"]
		col.a = clampf(f["t"] / 0.4, 0.0, 1.0)
		Art.text(self, f["pos"], f["text"], f["size"], col, true, Color(0.1, 0.1, 0.12, col.a))
	# Header: best height against the two targets, and the clock.
	draw_rect(Rect2(0, 0, size.x, 118), Themes.color("menus", "bar"))
	Art.text(self, Vector2(size.x / 2.0, 34), "Daily Fair: Boulder Shove", 20, Themes.color("menus", "text"))
	var bar := Rect2(40, 54, size.x - 80.0, 18)
	var top := float(Data.SHOVE_GOLD) * 1.25
	draw_rect(bar, Themes.color("menus", "score"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(sim.peak / top, 0.0, 1.0), bar.size.y)), Color(0.45, 0.45, 0.5))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(sim.height / top, 0.0, 1.0), bar.size.y)), Color(0.75, 0.75, 0.8))
	for mark in [[Data.SHOVE_SILVER, "Silver", Themes.color("menus", "silver")], [Data.SHOVE_GOLD, "Gold", Themes.color("menus", "gold")]]:
		var mx: float = bar.position.x + bar.size.x * float(mark[0]) / top
		draw_line(Vector2(mx, bar.position.y - 4.0), Vector2(mx, bar.end.y + 4.0), mark[2], 3.0)
		Art.text(self, Vector2(mx, bar.end.y + 22.0), "%s %d m" % [mark[1], mark[0]], 13, mark[2])
	draw_rect(bar, Art.INK, false, 2.0)
	Art.text(self, Vector2(40, 100), "Best: %d m" % sim.score(), 17, Themes.color("menus", "text"), false)
	var clock := "%d s" % int(ceil(sim.time_left()))
	Art.text(self, Vector2(size.x - 40.0 - ThemeDB.fallback_font.get_string_size(clock, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, 100), clock, 17, Themes.color("menus", "text"), false)
	if over:
		var tier := sim.result()
		Art.text(self, Vector2(size.x / 2.0, 160.0 if ScreenSize.short(size.y) else 200.0), "%s RESULT!" % Data.FAIR_RESULTS[tier].to_upper(), 38, Color(1.0, 0.9, 0.3) if tier > 0 else Color.WHITE, true, Art.INK)
		Art.text(self, Vector2(size.x / 2.0, 190.0 if ScreenSize.short(size.y) else 240.0), "%d metres up the ramp" % sim.score(), 17, Color.WHITE, true, Art.INK)
	else:
		Art.text(self, Vector2(size.x / 2.0, size.y - 60.0), "Tap as the yellow ring lands on the boulder", 15, Color.WHITE, true, Art.INK)
		if sim.streak >= 3:
			Art.text(self, Vector2(size.x / 2.0, size.y - 92.0), "%d in a row" % sim.streak, 17, Color(1.0, 0.9, 0.3), true, Art.INK)
