class_name Flare
extends RefCounted
## Themed particles. A theme picks a shape, colours, count and size; where the
## particles go is fixed here. Positions come from time alone, so there is
## nothing to spawn or clean up. The caps keep a theme from hiding the game or
## slowing a phone.

const SHAPES := ["none", "puff", "spark", "flake", "leaf", "heart", "paper", "line"]
const MAX_COUNT := 80
const MAX_SIZE := 14.0


## One particle.
static func bit(ci: CanvasItem, shape: String, at: Vector2, r: float, col: Color, spin := 0.0) -> void:
	match shape:
		"puff":
			ci.draw_circle(at, r, col)
		"spark":
			var pts := PackedVector2Array()
			for k in 8:
				pts.append(at + Vector2.from_angle(spin + k * TAU / 8.0) * (r if k % 2 == 0 else r * 0.35))
			ci.draw_colored_polygon(pts, col)
		"flake":
			for k in 3:
				var arm := Vector2.from_angle(spin + k * PI / 3.0) * r
				ci.draw_line(at - arm, at + arm, col, maxf(1.0, r * 0.3), true)
		"leaf":
			var along := Vector2.from_angle(spin) * r
			var across := along.orthogonal() * 0.45
			ci.draw_colored_polygon(PackedVector2Array([at - along, at + across, at + along, at - across]), col)
		"heart":
			Art.heart(ci, at, r * 0.7, col)
		"paper":
			ci.draw_rect(Rect2(at, Vector2(1.4, 2.0) * r), col)
		"line":
			ci.draw_line(at, at + Vector2.from_angle(spin) * r * 5.5, col, r)


static func count(spec: Dictionary) -> int:
	return 0 if spec["shape"] == "none" else clampi(spec["count"], 0, MAX_COUNT)


static func tint(spec: Dictionary, k: int, alpha := 1.0) -> Color:
	var col: Color = spec["colors"][k % spec["colors"].size()]
	col.a *= alpha
	return col


## Rises from a point, swelling and fading: the heap's steam.
static func rise(ci: CanvasItem, from: Vector2, spec: Dictionary, t: float) -> void:
	var n := count(spec)
	for k in n:
		var ph := fmod(t * 0.18 + float(k) / n, 1.0)
		var at := from + Vector2(sin(ph * 5.0 + k * 2.0) * 22.0 + (k - (n - 1) / 2.0) * 104.0 / n, -ph * 80.0)
		var r := minf(spec["size"], MAX_SIZE)
		# Steam spreads as it rises; solid shapes keep their size.
		bit(ci, spec["shape"], at, r * (1.0 + 1.75 * ph) if spec["shape"] == "puff" else r, tint(spec, k, 1.0 - ph), t + k)


## Drifts over an area: snow, leaves, fireflies.
static func drift(ci: CanvasItem, area: Rect2, spec: Dictionary, t: float) -> void:
	for k in count(spec):
		var x := fposmod(k * 97.3 + sin(t * 0.7 + k) * float(spec["sway"]), area.size.x)
		var y := fposmod(k * 161.7 + t * float(spec["drift"]) * (0.7 + 0.3 * (k % 3)), area.size.y)
		bit(ci, spec["shape"], area.position + Vector2(x, y), minf(spec["size"], MAX_SIZE), tint(spec, k, 0.65 + 0.35 * sin(t * 1.5 + k * 1.9)), t * 0.6 + k)


## Circles a point: a rare monster's aura.
static func orbit(ci: CanvasItem, c: Vector2, radius: float, spec: Dictionary, t: float, s := 1.0) -> void:
	var n := count(spec)
	for k in n:
		var a := t * 0.8 + k * TAU / n
		bit(ci, spec["shape"], c + Vector2.from_angle(a) * radius, minf(spec["size"], MAX_SIZE) * s, tint(spec, k), a)


## Rings a point: a landed hit.
static func burst(ci: CanvasItem, c: Vector2, spec: Dictionary, t: float) -> void:
	var n := count(spec)
	for k in n:
		var a := k * TAU / n + t * 3.0
		bit(ci, spec["shape"], c + Vector2.from_angle(a) * (30.0 if spec["shape"] == "line" else 41.0), minf(spec["size"], MAX_SIZE), tint(spec, k), a)
