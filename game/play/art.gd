class_name Art
extends RefCounted
## Placeholder art, drawn from primitives. A monster's shape carries the signals
## the Monster Bible asks for: family (body), dominant stat (proportions and a
## stat part), temperament (eyes), mood (mouth), rarest trait (glow).

const INK := Color(0.13, 0.11, 0.14)

## Outline colour for whatever is being drawn. Every _draw that uses this class
## sets it first, with use_ink(). Text, eyes and mouths always use INK.
static var pen := INK


static func use_ink(scope := "") -> void:
	pen = INK if scope == "" else Themes.color(scope, "ink")


static func text(ci: CanvasItem, pos: Vector2, s: String, size := 14, color := INK, center := true, outline := Color(0, 0, 0, 0)) -> void:
	var f := ThemeDB.fallback_font
	var p := pos
	if center:
		p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0
	if outline.a > 0.0:
		ci.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, outline)
	ci.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func _points(c: Vector2, rx: float, ry: float, from: float, to: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	# A full ellipse must not repeat its first point, or triangulation fails.
	var div := 28.0 if is_equal_approx(to - from, TAU) else 27.0
	for i in 28:
		var a := lerpf(from, to, i / div)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func blob(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, from := 0.0, to := TAU, line := 2.5) -> void:
	if rx < 0.5 or ry < 0.5:
		return
	var pts := _points(c, rx, ry, from, to)
	ci.draw_colored_polygon(pts, col)
	if line > 0.0:
		pts.append(pts[0])
		ci.draw_polyline(pts, pen, line, true)


static func arc(ci: CanvasItem, c: Vector2, rx: float, ry: float, from: float, to: float, col: Color, width := 2.0) -> void:
	ci.draw_polyline(_points(c, rx, ry, from, to), col, width, true)


static func heart(ci: CanvasItem, c: Vector2, r: float, col := Color(0.95, 0.35, 0.45)) -> void:
	ci.draw_circle(c + Vector2(-r * 0.5, 0), r * 0.6, col)
	ci.draw_circle(c + Vector2(r * 0.5, 0), r * 0.6, col)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.05, r * 0.25), c + Vector2(r * 1.05, r * 0.25), c + Vector2(0, r * 1.5)]), col)


static func egg(ci: CanvasItem, foot: Vector2, s: float, tilt := 0.0, cracks := 0) -> void:
	ci.draw_set_transform(foot, tilt)
	blob(ci, Vector2(0, 1), 15.0 * s, 4.0 * s, Color(0, 0, 0, 0.15), 0.0, TAU, 0.0)
	blob(ci, Vector2(0, -18.0 * s), 14.0 * s, 18.0 * s, Color(0.96, 0.93, 0.82))
	ci.draw_circle(Vector2(-5.0 * s, -26.0 * s), 3.0 * s, Color(1, 1, 1, 0.8))
	for spot: Vector2 in [Vector2(5, -12), Vector2(-6, -15), Vector2(2, -27)]:
		ci.draw_circle(spot * s, 2.2 * s, Color(0.8, 0.7, 0.5))
	for k in cracks:
		var x := (-8.0 + 8.0 * k) * s
		ci.draw_polyline(PackedVector2Array([Vector2(x, -30.0 * s), Vector2(x + 4.0 * s, -24.0 * s), Vector2(x - 1.0 * s, -19.0 * s), Vector2(x + 3.0 * s, -13.0 * s)]), pen, 2.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0)


## Draws a monster standing on `foot`. `s` is 1.0 for a body about 60 px wide.
## pose keys: t, walk (0-1), squash, facing, lift, blink, sleep, mouth, halo, ghost.
static func monster(ci: CanvasItem, foot: Vector2, s: float, look: Dictionary, pose := {}) -> void:
	var outer_pen := pen
	use_ink("monsters")
	var t: float = pose.get("t", 0.0)
	var walk: float = pose.get("walk", 0.0)
	var squash: float = pose.get("squash", 1.0)
	var facing: float = pose.get("facing", 1.0)
	var lift: float = pose.get("lift", 0.0)
	var col: Color = Themes.monster_color(look.get("color", Color.GRAY))
	if pose.get("ghost", false):
		col = Color(0.72, 0.72, 0.76)
	var hatchling: bool = look.get("stage", "adult") == "hatchling"
	s *= float(look.get("size", 1.0)) * (0.62 if hatchling else 1.0)
	var dom: String = "" if hatchling else str(look.get("dominant", ""))
	var sx := 1.0
	var sy := 1.0
	match dom:
		"speed":
			sx = 1.22
			sy = 0.84
		"power":
			sx = 1.2
			sy = 1.08
		"agility":
			sx = 0.85
			sy = 1.12
		"stamina":
			sx = 1.1
			sy = 1.2
	var w := 30.0 * s * sx * (1.0 + (1.0 - squash) * 0.6)
	var h := 26.0 * s * sy * squash
	blob(ci, foot + Vector2(0, 2.0 * s), w * maxf(0.4, 0.95 - lift / 150.0), 5.0 * s, Color(0, 0, 0, 0.16), 0.0, TAU, 0.0)
	var base := foot - Vector2(0, lift)
	var marking: int = look.get("marking", -1)
	if marking >= 2:
		var reach := maxf(w, h) * (1.5 + 0.08 * sin(t * 3.0))
		ci.draw_circle(base + Vector2(0, -h), reach, Themes.of("monsters", "glow")[marking - 2])
		Flare.orbit(ci, base + Vector2(0, -h), reach, Themes.of("monsters", "aura"), t, s)
	var step := sin(t * 12.0) * walk
	var dark := col.darkened(0.22)
	var light := col.lightened(0.35)
	var face := base

	match str(look.get("family", "heapling")):
		"skimmer":
			# A round little body on four needle-thin legs, very wide stance.
			var body := base + Vector2(0, -h * 1.45 - absf(step) * 2.0 * s)
			var i := 0
			for dx: float in [-1.5, -0.8, 0.8, 1.5]:
				var swing := step * 5.0 * s * (1.0 if i % 2 == 0 else -1.0)
				var tip := base + Vector2(dx * w * 0.8 + swing, 0)
				var knee := body + Vector2(dx * w * 0.55, -h * 0.15)
				ci.draw_polyline(PackedVector2Array([body + Vector2(dx * w * 0.25, 0), knee, tip]), pen, 2.5, true)
				blob(ci, tip, 4.0 * s, 1.8 * s, light, 0.0, TAU, 1.5)
				i += 1
			for side: float in [-1.0, 1.0]:
				var root := body + Vector2(side * w * 0.25, -h * 0.6)
				var top := root + Vector2(side * 5.0 * s + sin(t * 2.0 + side) * 2.0 * s, -11.0 * s)
				ci.draw_line(root, top, pen, 2.0, true)
				ci.draw_circle(top, 2.6 * s, light)
			blob(ci, body, w * 0.72, h * 0.7, col)
			blob(ci, body + Vector2(0, h * 0.25), w * 0.42, h * 0.28, light, 0.0, TAU, 0.0)
			face = body + Vector2(0, -h * 0.1)
		"mulchkin":
			# An armoured dome with stubby legs and a mushroom cap.
			for dx: float in [-0.55, 0.55]:
				var up := maxf(0.0, step * dx * 2.0) * 3.0 * s
				ci.draw_rect(Rect2(base + Vector2(dx * w - 5.0 * s, -8.0 * s - up), Vector2(10.0 * s, 8.0 * s)), pen)
			var c := base + Vector2(0, -6.0 * s)
			blob(ci, c, w, h * 1.5, col, PI, TAU)
			for k: float in [0.62, 0.28]:
				arc(ci, c, w * k, h * 1.48, PI, TAU, dark, 2.0)
			var cap := base + Vector2(0, -h * 1.5 - 3.0 * s)
			blob(ci, cap, w * 0.6, h * 0.5, light, PI, TAU)
			ci.draw_circle(cap + Vector2(-w * 0.25, -h * 0.2), 2.5 * s, Color.WHITE)
			ci.draw_circle(cap + Vector2(w * 0.2, -h * 0.28), 2.0 * s, Color.WHITE)
			face = base + Vector2(0, -h * 0.7)
		_:
			# A stacked, layered body like a little cairn, steaming, with a sprout.
			var sway := sin(t * 2.5) * 1.5 * s
			blob(ci, base + Vector2(0, -h * 0.4), w, h * 0.45, dark)
			blob(ci, base + Vector2(sway * 0.5, -h * 1.0), w * 0.8, h * 0.45, col)
			blob(ci, base + Vector2(sway, -h * 1.6), w * 0.58, h * 0.42, col.lightened(0.15))
			var top := base + Vector2(sway, -h * 2.0)
			for k in 2:
				var ph := fmod(t * 0.45 + k * 0.5, 1.0)
				ci.draw_circle(top + Vector2(sin(ph * 6.0 + k) * 5.0 * s - 9.0 * s, -ph * 20.0 * s), (2.0 + 3.0 * ph) * s, Color(1, 1, 1, 0.5 * (1.0 - ph)))
			if not pose.get("no_sprout", false):
				ci.draw_line(top, top + Vector2(4.0 * s, -10.0 * s), Color(0.25, 0.55, 0.2), 3.0, true)
				blob(ci, top + Vector2(8.0 * s, -11.0 * s), 5.0 * s, 2.5 * s, Color(0.4, 0.75, 0.3), 0.0, TAU, 1.5)
			face = base + Vector2(sway, -h * 1.55)

	# Stat part: one shared part per dominant stat.
	var back := face + Vector2(-facing * w * 0.55, 0)
	match dom:
		"speed":
			for k in 2:
				var o := Vector2(-facing * k * 5.0 * s, (k * 9.0 - 6.0) * s)
				ci.draw_colored_polygon(PackedVector2Array([back + o, back + o + Vector2(-facing * 13.0 * s, -3.0 * s), back + o + Vector2(0, 6.0 * s)]), light)
		"power":
			for side: float in [-1.0, 1.0]:
				var hb := face + Vector2(side * 9.0 * s, -9.0 * s)
				ci.draw_colored_polygon(PackedVector2Array([hb + Vector2(-3.0 * s, 0), hb + Vector2(3.0 * s, 0), hb + Vector2(side * 4.0 * s, -10.0 * s)]), Color(0.95, 0.92, 0.85))
		"agility":
			var pts := PackedVector2Array()
			for k in 6:
				pts.append(back + Vector2(-facing * k * 3.5 * s, (4.0 if k % 2 == 0 else -4.0) * s + sin(t * 5.0) * k * 0.6))
			ci.draw_polyline(pts, pen, 2.5, true)
		"stamina":
			for side: float in [-1.0, 1.0]:
				ci.draw_circle(face + Vector2(side * 13.0 * s, 4.0 * s), 3.5 * s, Color(1.0, 0.55, 0.55, 0.7))
		"wits":
			ci.draw_line(face + Vector2(0, -9.0 * s), face + Vector2(0, -18.0 * s), pen, 2.0, true)
			ci.draw_circle(face + Vector2(0, -20.0 * s), (3.5 + sin(t * 4.0) * 0.8) * s, Color(1.0, 0.95, 0.5))

	# Eyes show temperament.
	var temper := str(look.get("temperament", ""))
	var closed: bool = pose.get("blink", false) or pose.get("sleep", false)
	var r := 5.0 * s * (1.3 if dom == "wits" else 1.0)
	for side: float in [-1.0, 1.0]:
		var p := face + Vector2(side * 8.0 * s + facing * 3.0 * s, -2.0 * s)
		if closed:
			ci.draw_line(p + Vector2(-r, 0), p + Vector2(r, 0), INK, 2.0, true)
			continue
		ci.draw_circle(p, r, Color.WHITE)
		ci.draw_arc(p, r, 0.0, TAU, 16, INK, 1.5, true)
		ci.draw_circle(p + Vector2(facing * 1.5 * s, 0), r * (0.3 if temper == "timid" else 0.5), INK)
		match temper:
			"bold", "hothead":
				var tilt := 4.0 if temper == "hothead" else 2.0
				ci.draw_line(p + Vector2(-side * r, -r - tilt * s), p + Vector2(side * r, -r + 1.0), INK, 2.5, true)
			"lazy":
				ci.draw_rect(Rect2(p + Vector2(-r, -r), Vector2(2.0 * r, r)), dark)
			"clever":
				ci.draw_arc(p, r + 2.5 * s, 0.0, TAU, 16, INK, 1.5, true)
	# Mouth shows mood, unless the pose overrides it.
	var m := face + Vector2(facing * 3.0 * s, 7.0 * s)
	var mood: int = look.get("mood", 2)
	if str(pose.get("mouth", "")) == "open":
		ci.draw_circle(m, 3.5 * s, INK)
	elif mood > 2:
		ci.draw_arc(m + Vector2(0, -3.0 * s), 5.0 * s, 0.2, PI - 0.2, 10, INK, 2.0, true)
	elif mood < 2:
		ci.draw_arc(m + Vector2(0, 4.0 * s), 5.0 * s, PI + 0.2, TAU - 0.2, 10, INK, 2.0, true)
	else:
		ci.draw_line(m + Vector2(-4.0 * s, 0), m + Vector2(4.0 * s, 0), INK, 2.0, true)
	if pose.get("halo", false):
		arc(ci, face + Vector2(0, -h * 0.9 - 10.0 * s), 10.0 * s, 3.5 * s, 0.0, TAU, Color(1.0, 0.85, 0.2), 3.0)
	pen = outer_pen
