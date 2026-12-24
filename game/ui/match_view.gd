class_name MatchView
extends Control
## Draws a RaceSim or BrawlSim as it is stepped. No game logic lives here.

const INK := Color(0.12, 0.12, 0.14)

var sim
var event := "sprint"
var flash := [0.0, 0.0]  # seconds of hit-flash left per side


func _init() -> void:
	custom_minimum_size = Vector2(0, 300)


func _process(delta: float) -> void:
	for i in 2:
		flash[i] = maxf(0.0, flash[i] - delta)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 0.9, 0.8))
	if sim == null:
		return
	if event == "sprint":
		_draw_race()
	else:
		_draw_brawl()


func _label(pos: Vector2, text: String, font_size := 16) -> void:
	draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, INK)


func _draw_race() -> void:
	var left := 40.0
	var right := size.x - 50.0
	draw_line(Vector2(right, 20), Vector2(right, size.y - 20), INK, 4.0)
	_label(Vector2(right - 28, 16), "FINISH", 12)
	for i in 2:
		var y := size.y * (0.45 + 0.42 * i)
		draw_line(Vector2(10, y), Vector2(size.x - 10, y), Color(0.55, 0.5, 0.4), 2.0)
		var x := lerpf(left, right, clampf(sim.pos[i] / RaceSim.LENGTH, 0.0, 1.0))
		var who: Dictionary = sim.c[i]
		if sim.boost[i] > 0.0:
			for k in 3:
				draw_line(Vector2(x - 30 - k * 10, y - 12 - k * 8), Vector2(x - 55 - k * 10, y - 12 - k * 8), INK, 2.0)
		MonsterView.draw_monster(self, Vector2(x, y), 0.9, who["look"])
		_label(Vector2(12, y - 78), who["name"])


func _draw_brawl() -> void:
	var ground := size.y * 0.82
	draw_line(Vector2(10, ground), Vector2(size.x - 10, ground), Color(0.55, 0.5, 0.4), 2.0)
	for i in 2:
		var who: Dictionary = sim.c[i]
		var x := size.x * (0.28 if i == 0 else 0.72)
		var shake := Vector2(randf_range(-4, 4), 0) if flash[i] > 0.0 else Vector2.ZERO
		MonsterView.draw_monster(self, Vector2(x, ground) + shake, 1.5, who["look"], 1.0 if i == 0 else -1.0)
		var bar := Rect2(x - 80, 34, 160, 16)
		draw_rect(bar, Color(0.3, 0.3, 0.3))
		var frac: float = clampf(sim.hp[i] / sim.max_hp[i], 0.0, 1.0)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), Color(0.85, 0.3, 0.25) if frac < 0.3 else Color(0.35, 0.7, 0.35))
		draw_rect(bar, INK, false, 2.0)
		_label(Vector2(x - 80, 26), "%s (%s)" % [who["name"], BrawlSim.STANCES[who["stance"]]], 14)
	_label(Vector2(size.x / 2.0 - 34, ground + 28), "Round %d" % sim.round_no, 14)
