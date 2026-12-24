class_name MonsterView
extends Control
## Placeholder monster art drawn from primitives. The shape carries the same
## signals the Monster Bible asks for: family (body), dominant stat (proportions),
## temperament (eyes), mood (mouth), rarest trait (glow).

const OUTLINE := Color(0.12, 0.12, 0.14)
const GLOW := [Color(0.4, 0.7, 1.0, 0.35), Color(0.75, 0.45, 1.0, 0.4), Color(1.0, 0.8, 0.2, 0.5)]

var look: Dictionary = {}


func _init(look_value := {}, side := 96.0) -> void:
	look = look_value
	custom_minimum_size = Vector2(side, side)


func _draw() -> void:
	# A light backdrop, so the dark outlines read on the dark UI.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 0.9, 0.8))
	if not look.is_empty():
		draw_monster(self, Vector2(size.x / 2.0, size.y * 0.9), minf(size.x, size.y) / 96.0, look)


static func _ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, color: Color, from := 0.0, to := TAU) -> void:
	var pts := PackedVector2Array()
	# A full ellipse must not repeat its first point, or triangulation fails.
	var steps := 24.0 if is_equal_approx(to - from, TAU) else 23.0
	for i in 24:
		var a := lerpf(from, to, i / steps)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, color)
	pts.append(pts[0])
	ci.draw_polyline(pts, OUTLINE, 2.5, true)


## Draws a monster standing on `foot`. `s` is 1.0 for a 96 px box.
static func draw_monster(ci: CanvasItem, foot: Vector2, s: float, look_value: Dictionary, facing := 1.0) -> void:
	var col: Color = look_value.get("color", Color.GRAY)
	var hatchling: bool = look_value.get("stage", "adult") == "hatchling"
	s *= float(look_value.get("size", 1.0)) * (0.62 if hatchling else 1.0)
	var sx := 1.0
	var sy := 1.0
	var eye := 1.0
	if not hatchling:
		match look_value.get("dominant", ""):
			"speed":
				sx = 1.25
				sy = 0.82
			"power":
				sx = 1.22
				sy = 1.08
			"agility":
				sx = 0.84
				sy = 1.12
			"stamina":
				sx = 1.1
				sy = 1.2
			"wits":
				eye = 1.35
	var w := 30.0 * s * sx
	var h := 26.0 * s * sy
	var marking: int = look_value.get("marking", -1)
	if marking >= 2:
		ci.draw_circle(foot + Vector2(0, -h), maxf(w, h) * 1.55, GLOW[marking - 2])

	var face := foot + Vector2(0, -h)
	match look_value.get("family", "heapling"):
		"skimmer":
			# A round little body on four needle-thin legs, very wide stance.
			var body := foot + Vector2(0, -h * 1.5)
			for dx in [-1.5, -0.8, 0.8, 1.5]:
				ci.draw_line(body + Vector2(dx * w * 0.3, 0), foot + Vector2(dx * w * 0.85, 0), OUTLINE, 2.5, true)
			_ellipse(ci, body, w * 0.7, h * 0.7, col)
			face = body
		"mulchkin":
			# An armoured dome with stubby legs and a mushroom cap.
			for dx in [-0.55, 0.55]:
				ci.draw_rect(Rect2(foot + Vector2(dx * w - 5 * s, -8 * s), Vector2(10 * s, 8 * s)), OUTLINE)
			_ellipse(ci, foot + Vector2(0, -6 * s), w, h * 1.5, col, PI, TAU)
			_ellipse(ci, foot + Vector2(0, -h * 1.5 - 4 * s), w * 0.55, h * 0.4, col.lightened(0.45), PI, TAU)
			face = foot + Vector2(0, -h * 0.75)
		_:
			# A stacked, layered body like a little cairn, with a sprout.
			_ellipse(ci, foot + Vector2(0, -h * 0.4), w, h * 0.45, col.darkened(0.15))
			_ellipse(ci, foot + Vector2(0, -h * 1.0), w * 0.8, h * 0.45, col)
			_ellipse(ci, foot + Vector2(0, -h * 1.6), w * 0.58, h * 0.42, col.lightened(0.15))
			ci.draw_line(foot + Vector2(0, -h * 2.0), foot + Vector2(4 * s, -h * 2.45), Color(0.25, 0.55, 0.2), 3.0, true)
			face = foot + Vector2(0, -h * 1.55)

	# Eyes show temperament.
	var temper: String = look_value.get("temperament", "")
	var r := 5.0 * s * eye
	for side in [-1.0, 1.0]:
		var p := face + Vector2(side * 8.0 * s + facing * 3.0 * s, -2.0 * s)
		ci.draw_circle(p, r, Color.WHITE)
		ci.draw_arc(p, r, 0.0, TAU, 16, OUTLINE, 1.5, true)
		ci.draw_circle(p + Vector2(facing * 1.5 * s, 0), r * (0.3 if temper == "timid" else 0.5), OUTLINE)
		match temper:
			"bold", "hothead":
				var tilt := 4.0 if temper == "hothead" else 2.0
				ci.draw_line(p + Vector2(-side * r, -r - tilt * s), p + Vector2(side * r, -r + 1.0), OUTLINE, 2.5, true)
			"lazy":
				ci.draw_rect(Rect2(p + Vector2(-r, -r), Vector2(2.0 * r, r)), col.darkened(0.25))
			"clever":
				ci.draw_arc(p, r + 2.5 * s, 0.0, TAU, 16, OUTLINE, 1.5, true)
	# Mouth shows mood: frown below Content, smile above.
	var mood: int = look_value.get("mood", 2)
	var m := face + Vector2(facing * 3.0 * s, 7.0 * s)
	if mood > 2:
		ci.draw_arc(m + Vector2(0, -3.0 * s), 5.0 * s, 0.2, PI - 0.2, 10, OUTLINE, 2.0, true)
	elif mood < 2:
		ci.draw_arc(m + Vector2(0, 4.0 * s), 5.0 * s, PI + 0.2, TAU - 0.2, 10, OUTLINE, 2.0, true)
	else:
		ci.draw_line(m + Vector2(-4.0 * s, 0), m + Vector2(4.0 * s, 0), OUTLINE, 2.0, true)
