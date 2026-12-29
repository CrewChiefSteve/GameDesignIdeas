class_name Creature
extends Node2D
## A monster living in the garden: wanders, blinks, hops, reacts and can be carried.

var mon: Dictionary
var bounds := Rect2()
var state := "idle"  # idle, walk, held, busy
var t := 0.0
var timer := 1.0
var target := Vector2.ZERO
var facing := 1.0
var lift := 0.0
var vy := 0.0
var squash := 1.0
var blink := 0.0
var next_blink := 2.0
var emote := ""
var emote_t := 0.0
var busy_kind := ""
var busy_t := 0.0
var anchor := Vector2.ZERO
var on_done := Callable()
var selected := false
var gag := 0.0


func _init(m: Dictionary, at: Vector2, area: Rect2) -> void:
	mon = m
	position = at
	bounds = area
	t = randf() * 10.0
	timer = randf_range(0.5, 2.5)


func is_retired() -> bool:
	return mon["status"] == "retired"


func hit(p: Vector2) -> bool:
	return visible and Rect2(position + Vector2(-34, -66), Vector2(68, 76)).has_point(p)


func hop(power := 160.0) -> void:
	if lift <= 0.01:
		vy = power


func say(what: String, secs := 1.4) -> void:
	emote = what
	emote_t = secs


func busy(kind: String, at: Vector2, secs: float, done := Callable()) -> void:
	state = "busy"
	busy_kind = kind
	busy_t = secs
	anchor = at
	position = at
	on_done = done


func _process(d: float) -> void:
	t += d
	if lift > 0.0 or vy > 0.0:
		lift += vy * d
		vy -= 700.0 * d
		if lift <= 0.0:
			lift = 0.0
			vy = 0.0
			squash = 0.72
	squash = lerpf(squash, 1.0, minf(1.0, d * 10.0))
	next_blink -= d
	if next_blink <= 0.0:
		blink = 0.12
		next_blink = randf_range(1.5, 4.5)
	blink = maxf(0.0, blink - d)
	emote_t = maxf(0.0, emote_t - d)
	gag = maxf(0.0, gag - d)
	match state:
		"idle":
			timer -= d
			if timer <= 0.0:
				if mon["injured_days"] > 0 or mon["fatigue"] >= 80:
					timer = 2.5
					say("zz" if mon["injured_days"] > 0 else "sweat", 2.0)
				elif randf() < 0.2:
					gag = 2.0
					timer = 2.4
				else:
					target = bounds.position + Vector2(randf() * bounds.size.x, randf() * bounds.size.y)
					state = "walk"
		"walk":
			var to := target - position
			if to.length() < 4.0:
				state = "idle"
				timer = randf_range(1.0, 3.5)
			else:
				var pace := 20.0 if is_retired() else 30.0 + 0.4 * float(mon["levels"]["speed"])
				position += to.normalized() * pace * d
				if absf(to.x) > 1.0:
					facing = signf(to.x)
		"busy":
			busy_t -= d
			match busy_kind:
				"train":
					position = anchor + Vector2(sin(t * 16.0) * 7.0, 0)
					hop(120.0)
				"play":
					hop(230.0)
				"forage":
					position = anchor + Vector2(sin(t * 22.0) * 3.0, 0)
			if busy_t <= 0.0:
				state = "idle"
				timer = 0.8
				position = anchor
				var cb := on_done
				on_done = Callable()
				if cb.is_valid():
					cb.call()
	queue_redraw()


func _draw() -> void:
	Art.use_ink()
	var look := Monsters.look(mon)
	var hatchling: bool = mon["stage"] == "hatchling"
	var head := -66.0 * (0.66 if hatchling else 1.0) * float(mon["size"])
	var resting := state == "busy" and busy_kind == "rest"
	var pose := {
		"t": t, "facing": facing, "lift": lift, "squash": squash, "blink": blink > 0.0,
		"walk": 1.0 if state == "walk" or state == "held" or (state == "busy" and busy_kind == "train") else 0.0,
		"sleep": resting or mon["injured_days"] > 0,
		"mouth": "open" if state == "busy" and busy_kind == "eat" and fmod(t, 0.3) < 0.15 else "",
	}
	if state == "held":
		pose["lift"] = 16.0
		pose["mouth"] = "open"
	if selected:
		Art.blob(self, Vector2(0, 2), 38.0, 10.0, Color(1, 1, 1, 0.4), 0.0, TAU, 0.0)
		Art.arc(self, Vector2(0, 2), 38.0, 10.0, 0.0, TAU, Color(1, 1, 1, 0.9), 2.0)
	# Signature gags (Monster Bible: one short, slightly absurd idle beat per family).
	var p := 1.0 - gag / 2.0
	if gag > 0.0 and state == "idle":
		match mon["family"]:
			"skimmer":
				pose["squash"] = squash * (1.0 - 0.45 * sin(p * PI))
				pose["mouth"] = "open" if p > 0.5 else ""
			"mulchkin":
				var c := Vector2(sin(p * PI) * 46.0 * facing, -18.0)
				draw_set_transform_matrix(Transform2D(p * TAU * 2.0 * facing, c) * Transform2D(0.0, -Vector2(0, -18.0)))
			_:
				pose["no_sprout"] = p > 0.6
				pose["mouth"] = "open" if p > 0.45 and p < 0.7 else ""
	Art.monster(self, Vector2.ZERO, 0.9, look, pose)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if is_retired():
		draw_circle(Vector2(0, head * 0.3 - lift), 5.0, Color(1.0, 0.8, 0.2))
		draw_arc(Vector2(0, head * 0.3 - lift), 5.0, 0.0, TAU, 12, Art.INK, 1.5, true)
	elif mon["injured_days"] > 0:
		draw_rect(Rect2(-9, head * 0.75, 18, 6), Color.WHITE)
		draw_rect(Rect2(-9, head * 0.75, 18, 6), Art.INK, false, 1.5)
	else:
		for i in Data.AP_PER_DAY:
			var dot := Vector2((i - 1) * 9.0, 13.0)
			draw_circle(dot, 3.2, Color(1.0, 0.85, 0.25) if i < mon["ap"] else Color(0, 0, 0, 0.25))
	if selected or state == "held":
		Art.text(self, Vector2(0, head - 8.0 - float(pose["lift"])), mon["name"], 14, Color.WHITE, true, Art.INK)
	if emote_t > 0.0:
		var at := Vector2(20.0, head - 4.0 - lift - (1.4 - minf(1.4, emote_t)) * 10.0)
		match emote:
			"heart":
				Art.heart(self, at, 7.0)
			"sweat":
				Art.blob(self, at, 4.0, 6.0, Color(0.5, 0.75, 1.0), 0.0, TAU, 1.5)
			"zz":
				Art.text(self, at, "z Z z", 13, Color.WHITE, true, Art.INK)
			_:
				Art.text(self, at, emote, 15, Color.WHITE, true, Art.INK)
