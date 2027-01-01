class_name HumGame
extends Control
## Kazoo Choir playback (Daily Fair). Hold anywhere to raise the monster's
## note and let go to lower it, following the choir's ribbon; HumSim holds
## the rules.

const TOP := 170.0
const GROUND_FROM_BOTTOM := 200.0
const AHEAD := 2.2  # seconds of the song shown to the right of "now"
const BEHIND := 0.9

var sim := HumSim.new()
var mon: Dictionary
var done := Callable()
var t := 0.0
var countdown := 2.0
var holding := false
var auto := false  # smoke test and demos: a steady bot hums
var over := false
var notes: Array = []  # little notes drifting off while in tune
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
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		holding = ev.pressed


func _ground() -> float:
	return size.y - (90.0 if ScreenSize.short(size.y) else GROUND_FROM_BOTTOM)


func _top() -> float:
	return 140.0 if ScreenSize.short(size.y) else TOP


func _now_x() -> float:
	return size.x * 0.34


## Screen height of a note, 0 low .. 1 high.
func _y(pitch: float) -> float:
	return lerpf(_ground() - 120.0, _top() + 40.0, pitch)


func _x(at: float) -> float:
	return _now_x() + (at - sim.time) / AHEAD * (size.x - _now_x())


func _process(d: float) -> void:
	t += d
	for n in notes:
		n["t"] -= d
		n["pos"] += Vector2(-50.0, -30.0) * d
	notes = notes.filter(func(n): return n["t"] > 0.0)
	ScreenSize.place_continue(cont_btn, size)
	if countdown > 0.0:
		countdown -= d
		if countdown <= 0.0:
			Sfx.play("go")
	elif not over:
		if auto:
			holding = sim.bot_hold(0.0)
		sim.step(d, holding)
		# The choir hums its note and the monster buzzes its own on top.
		Sfx.hum("choir", sim.target_at(sim.time), 0.8)
		Sfx.hum("kazoo", sim.pitch, 1.0 if sim.tuned else 0.6)
		if sim.tuned and fmod(t, 0.25) < d:
			notes.append({"pos": Vector2(_now_x(), _y(sim.pitch)), "t": 1.0, "color": Data.PALETTES[randi() % Data.PALETTES.size()]})
		if sim.finished:
			over = true
			Sfx.hush()
			Sfx.result(sim.result())
			holding = false
			cont_btn.visible = true
	queue_redraw()


func _exit_tree() -> void:
	Sfx.hush()


func _continue() -> void:
	var cb := done
	var tier := sim.result()
	var summary := "%d seconds in tune" % sim.score()
	queue_free()
	cb.call(tier, summary)


func _note(at: Vector2, col: Color, s := 1.0) -> void:
	Art.blob(self, at, 8.0 * s, 6.0 * s, col, 0.0, TAU, 1.5)
	draw_line(at + Vector2(7, -2) * s, at + Vector2(7, -22) * s, Color(Art.INK, col.a), 2.0)
	draw_line(at + Vector2(7, -22) * s, at + Vector2(15, -17) * s, Color(Art.INK, col.a), 2.0)


func _draw() -> void:
	Art.use_ink("events")
	var ground := _ground()
	draw_rect(Rect2(0, 0, size.x, ground), Themes.color("events", "stage_sky"))
	for k in 24:
		var star := Vector2(fposmod(k * 137.0, size.x), _top() + fposmod(k * 71.0, maxf(1.0, ground - _top() - 140.0)))
		draw_circle(star, 1.5 + (k % 3) * 0.6, Color(1, 1, 1, 0.35 + 0.3 * sin(t * 2.0 + k)))
	draw_rect(Rect2(0, ground, size.x, size.y - ground), Themes.color("events", "stage_ground"))
	# The choir: a row of little critters swaying behind the soloist.
	var choir: Array = Themes.of("events", "crowd")
	for i in int(size.x / 58.0) + 1:
		var c := Vector2(30.0 + i * 58.0, ground - 6.0 - absf(sin(t * 3.0 + i)) * 5.0)
		draw_circle(c, 15.0, choir[i % choir.size()].darkened(0.25))
		draw_circle(c + Vector2(-5, -3), 2.0, Art.INK)
		draw_circle(c + Vector2(5, -3), 2.0, Art.INK)
		draw_line(c + Vector2(-2, 5), c + Vector2(12, 3), Color(1.0, 0.8, 0.25), 4.0)
	# The choir's note: a ribbon scrolling toward the "now" line.
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	var steps := 40
	for k in steps + 1:
		var at := sim.time - BEHIND + (AHEAD + BEHIND) * k / steps
		var note := sim.target_at(maxf(0.0, at))
		upper.append(Vector2(_x(at), _y(note + HumSim.BAND)))
		lower.append(Vector2(_x(at), _y(note - HumSim.BAND)))
	var ribbon := Color(1.0, 0.9, 0.4, 0.5) if sim.tuned else Color(1, 1, 1, 0.28)
	for k in steps:
		draw_colored_polygon(PackedVector2Array([upper[k], upper[k + 1], lower[k + 1], lower[k]]), ribbon)
	draw_polyline(upper, Color(1, 1, 1, 0.8), 2.0, true)
	draw_polyline(lower, Color(1, 1, 1, 0.8), 2.0, true)
	draw_line(Vector2(_now_x(), _top()), Vector2(_now_x(), ground - 96.0), Color(1, 1, 1, 0.25), 2.0)
	# The soloist, its note, and the notes it has sung.
	var foot := Vector2(_now_x(), ground + 10.0)
	var humming := countdown <= 0.0 and not over
	Art.monster(self, foot, 1.4, Monsters.look(mon), {"t": t, "facing": 1.0, "mouth": "open" if humming and holding else "", "squash": 1.0 + (0.06 * sin(t * 30.0) if humming and holding else 0.0), "sleep": over})
	draw_line(foot + Vector2(18, -52), foot + Vector2(48, -58), Color(1.0, 0.8, 0.25), 7.0)
	draw_line(foot + Vector2(18, -52), foot + Vector2(48, -58), Art.INK, 1.5)
	for n in notes:
		var col: Color = n["color"]
		col.a = clampf(n["t"], 0.0, 1.0)
		_note(n["pos"], col, 0.8)
	var mine := Vector2(_now_x(), _y(sim.pitch))
	draw_circle(mine, 17.0, Color(1.0, 0.9, 0.4, 0.9) if sim.tuned else Color(1.0, 0.55, 0.5, 0.9))
	draw_arc(mine, 17.0, 0.0, TAU, 28, Art.INK, 2.5, true)
	_note(mine + Vector2(-3, 5), Color(Art.INK, 1.0), 0.8)
	if humming and not sim.tuned:
		Art.text(self, mine + Vector2(0, -28), "higher: hold" if sim.target_at(sim.time) > sim.pitch else "lower: let go", 13, Color.WHITE, true, Art.INK)
	# Breath meter beside the soloist.
	var meter := Rect2(18, _top() + 30.0, 20, ground - _top() - 150.0)
	var frac := clampf(sim.breath / sim.breath_max, 0.0, 1.0)
	draw_rect(meter, Color(0.2, 0.2, 0.25))
	draw_rect(Rect2(meter.position.x, meter.end.y - meter.size.y * frac, meter.size.x, meter.size.y * frac), Color(0.5, 0.85, 1.0) if frac > 0.3 else Color(0.95, 0.4, 0.35))
	draw_rect(meter, Art.INK, false, 2.0)
	Art.text(self, Vector2(meter.get_center().x + 12.0, meter.position.y - 10.0), "Breath", 12, Color.WHITE, true, Art.INK)
	# Header: seconds in tune against the two targets.
	draw_rect(Rect2(0, 0, size.x, 118), Themes.color("menus", "bar"))
	Art.text(self, Vector2(size.x / 2.0, 34), "Daily Fair: Kazoo Choir", 20, Themes.color("menus", "text"))
	var bar := Rect2(40, 54, size.x - 80.0, 18)
	var top := float(Data.HUM_GOLD) * 1.25
	draw_rect(bar, Themes.color("menus", "score"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(sim.in_tune / top, 0.0, 1.0), bar.size.y)), Color(1.0, 0.8, 0.25))
	for mark in [[Data.HUM_SILVER, "Silver", Themes.color("menus", "silver")], [Data.HUM_GOLD, "Gold", Themes.color("menus", "gold")]]:
		var mx: float = bar.position.x + bar.size.x * float(mark[0]) / top
		draw_line(Vector2(mx, bar.position.y - 4.0), Vector2(mx, bar.end.y + 4.0), mark[2], 3.0)
		Art.text(self, Vector2(mx, bar.end.y + 22.0), "%s %d s" % [mark[1], mark[0]], 13, mark[2])
	draw_rect(bar, Art.INK, false, 2.0)
	Art.text(self, Vector2(40, 100), "In tune: %d s" % sim.score(), 17, Themes.color("menus", "text"), false)
	if countdown > 0.0:
		Art.text(self, Vector2(size.x / 2.0, _top() + 10.0), "Ready..." if countdown > 0.7 else "Go!", 40, Color.WHITE, true, Art.INK)
	elif over:
		var tier := sim.result()
		Art.text(self, Vector2(size.x / 2.0, _top() + 10.0), "%s RESULT!" % Data.FAIR_RESULTS[tier].to_upper(), 38, Color(1.0, 0.9, 0.3) if tier > 0 else Color.WHITE, true, Art.INK)
		Art.text(self, Vector2(size.x / 2.0, _top() + 48.0), "Out of breath after %d seconds in tune" % sim.score(), 16, Color.WHITE, true, Art.INK)
	if not over:
		Art.text(self, Vector2(size.x / 2.0, size.y - (24.0 if ScreenSize.short(size.y) else 60.0)), "Hold to hum higher, let go to hum lower", 15, Color.WHITE, true, Art.INK)
