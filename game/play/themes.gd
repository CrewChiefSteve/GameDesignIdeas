class_name Themes
extends RefCounted
## Appearance themes. Each scope (monsters, overworld, events) picks its theme
## on its own, so one change can be compared while the rest stays put.
##
## BASE holds every themeable value with its Classic look. A theme lists only
## what it changes; everything else falls back to BASE. Themes are paint only:
## they can't touch rules, tap areas, or the shapes, eyes and mouths that tell
## the player a monster's family, stats, temperament and mood.
##
## Values that are dictionaries (the heap and the flares) are merged key by key.
## Their options are deliberately few: see HEAP_SHAPES and Flare.

const SCOPES := ["monsters", "overworld", "events"]
const HEAP_SHAPES := ["mound", "cone"]

const BASE := {
	"monsters": {
		"ink": Color(0.13, 0.11, 0.14),
		# One colour per entry of Data.PALETTES, in the same order.
		"palette": Data.PALETTES,
		# Rare, Epic, Mythic. Keep the three easy to tell apart.
		"glow": [Color(0.4, 0.7, 1.0, 0.3), Color(0.75, 0.45, 1.0, 0.35), Color(1.0, 0.8, 0.2, 0.45)],
		# Flare circling monsters that have a glow.
		"aura": {"shape": "none", "colors": [Color.WHITE], "count": 0, "size": 3.0},
	},
	"overworld": {
		"ink": Color(0.13, 0.11, 0.14),
		"sky": Color(0.6, 0.83, 0.95),
		"sun": Color(1.0, 0.93, 0.6),
		"cloud": Color(1, 1, 1, 0.85),
		"hill": Color(0.42, 0.66, 0.4),
		"ground": Color(0.5, 0.76, 0.4),
		"field": Color(0.58, 0.82, 0.46),
		"grass": Color(0.36, 0.62, 0.3),
		"flowers": [Color(1, 0.9, 0.4), Color(1, 0.7, 0.8), Color.WHITE],
		"wood": Color(0.6, 0.44, 0.28),
		"grove": Color(0.38, 0.6, 0.36),
		"stone": Color(0.75, 0.75, 0.78),
		"boulder": Color(0.62, 0.62, 0.66),
		"hut_wall": Color(0.9, 0.82, 0.65),
		"hut_roof": Color(0.75, 0.38, 0.3),
		"awning": Color(0.9, 0.35, 0.3),
		"tent": Color(0.55, 0.4, 0.8),
		"canvas": Color(1.0, 0.95, 0.8),
		"track": Color(0.78, 0.62, 0.42),
		"bed": Color(0.4, 0.7, 0.35),
		"bush": Color(0.3, 0.58, 0.3),
		"berries": Color(0.9, 0.25, 0.35),
		"nest": Color(0.8, 0.68, 0.38),
		"bin": Color(0.35, 0.5, 0.38),
		"bunting": Data.PALETTES,
		"heap": {
			"shape": "mound",
			"fill": Color(0.45, 0.33, 0.24),
			"layers": Color(0.36, 0.26, 0.19),
			"scraps": [Color(0.9, 0.75, 0.3), Color(0.5, 0.7, 0.3), Color(0.85, 0.45, 0.3)],
			"eyes": Color.WHITE,
			"glow": Color(0, 0, 0, 0),  # a slow pulse behind the heap; alpha 0 is off
			"twinkle": false,  # scraps light up in turn
		},
		# Flare rising from the heap's peak.
		"heap_flare": {"shape": "puff", "colors": [Color(1, 1, 1, 0.4)], "count": 4, "size": 8.0},
		# Flare drifting over the whole garden. drift: px/s, down is positive.
		"ambient": {"shape": "none", "colors": [Color.WHITE], "count": 0, "size": 3.0, "drift": 0.0, "sway": 20.0},
	},
	"events": {
		"ink": Color(0.13, 0.11, 0.14),
		"sky": Color(0.6, 0.83, 0.95),
		"cloud": Color(1, 1, 1, 0.8),
		"ground": Color(0.5, 0.76, 0.4),
		"ground_edge": Color(0.36, 0.62, 0.3),
		"stands": Color(0.5, 0.42, 0.36),
		"crowd": Data.PALETTES,
		"lane": Color(0.78, 0.62, 0.42),
		"lane_edge": Color(0.55, 0.42, 0.28),
		"dust": Color(0.9, 0.82, 0.7, 0.8),
		"ring": Color(0.86, 0.76, 0.56),
		"boulder": Color(0.62, 0.62, 0.66),
		"boulder_spots": Color(0.5, 0.5, 0.54),
		"soil": Color(0.45, 0.33, 0.24),
		"stage_sky": Color(0.32, 0.3, 0.5),
		"stage_ground": Color(0.36, 0.56, 0.36),
		# Flares: a win, and a landed hit in the Brawl.
		"confetti": {"shape": "paper", "colors": Data.PALETTES, "count": 70, "size": 5.0},
		"impact": {"shape": "line", "colors": [Color(1, 1, 0.6)], "count": 6, "size": 4.0},
	},
}

const THEMES := {
	"classic": {"name": "Classic"},
	# The first B side: exercises every scope, the heap and all the flares.
	"dusk": {
		"name": "Dusk",
		"monsters": {
			"ink": Color(0.1, 0.08, 0.2),
			"palette": [
				Color(0.38, 0.62, 0.95), Color(0.95, 0.48, 0.45), Color(0.45, 0.78, 0.55), Color(0.93, 0.7, 0.35),
				Color(0.68, 0.5, 0.95), Color(0.95, 0.55, 0.8), Color(0.35, 0.78, 0.82), Color(0.66, 0.67, 0.8),
			],
			"aura": {"shape": "spark", "colors": [Color(1.0, 0.95, 0.75, 0.9)], "count": 5, "size": 4.0},
		},
		"overworld": {
			"ink": Color(0.1, 0.08, 0.2),
			"sky": Color(0.36, 0.3, 0.56),
			"sun": Color(0.98, 0.93, 0.85),
			"cloud": Color(0.85, 0.62, 0.75, 0.55),
			"hill": Color(0.24, 0.32, 0.43),
			"ground": Color(0.26, 0.42, 0.42),
			"field": Color(0.32, 0.5, 0.47),
			"grass": Color(0.18, 0.32, 0.36),
			"flowers": [Color(1, 0.85, 0.5), Color(0.9, 0.6, 0.9), Color(0.75, 0.85, 1.0)],
			"wood": Color(0.5, 0.36, 0.34),
			"grove": Color(0.22, 0.38, 0.4),
			"hut_wall": Color(0.95, 0.8, 0.55),
			"hut_roof": Color(0.5, 0.27, 0.42),
			"bed": Color(0.3, 0.5, 0.48),
			"bush": Color(0.2, 0.4, 0.4),
			"heap": {
				"fill": Color(0.33, 0.24, 0.32),
				"layers": Color(0.24, 0.17, 0.26),
				"scraps": [Color(1.0, 0.75, 0.35), Color(0.55, 0.8, 0.65), Color(1.0, 0.5, 0.4)],
				"glow": Color(1.0, 0.55, 0.3, 0.3),
				"twinkle": true,
			},
			"heap_flare": {"shape": "spark", "colors": [Color(1.0, 0.7, 0.35, 0.95), Color(1.0, 0.5, 0.35, 0.95)], "count": 10, "size": 4.0},
			"ambient": {"shape": "puff", "colors": [Color(1.0, 0.95, 0.55, 0.8)], "count": 22, "size": 2.5, "drift": -5.0, "sway": 26.0},
		},
		"events": {
			"ink": Color(0.1, 0.08, 0.2),
			"sky": Color(0.36, 0.3, 0.56),
			"cloud": Color(0.85, 0.62, 0.75, 0.5),
			"ground": Color(0.26, 0.42, 0.42),
			"ground_edge": Color(0.18, 0.32, 0.36),
			"stands": Color(0.28, 0.22, 0.36),
			"lane": Color(0.6, 0.46, 0.45),
			"lane_edge": Color(0.38, 0.27, 0.34),
			"ring": Color(0.72, 0.58, 0.54),
			"soil": Color(0.33, 0.24, 0.32),
			"stage_sky": Color(0.2, 0.17, 0.38),
			"stage_ground": Color(0.22, 0.36, 0.38),
			"confetti": {"shape": "spark", "colors": [Color(1.0, 0.85, 0.4), Color(1.0, 0.55, 0.45), Color(0.8, 0.65, 1.0)], "size": 7.0},
			"impact": {"shape": "spark", "colors": [Color(1.0, 0.9, 0.5), Color(1.0, 0.6, 0.4)], "count": 8, "size": 9.0},
		},
	},
}

## scope -> theme id. What a release build shows until something changes it.
static var picks := {"monsters": "classic", "overworld": "classic", "events": "classic"}


## A themed value, in the scope's current theme.
static func of(scope: String, key: String) -> Variant:
	var base: Variant = BASE[scope][key]
	var changes: Dictionary = THEMES[picks[scope]].get(scope, {})
	if not changes.has(key):
		return base
	if base is Dictionary:
		return (base as Dictionary).merged(changes[key], true)
	return changes[key]


static func color(scope: String, key: String) -> Color:
	return of(scope, key)


## Looks carry the Classic colour (gravestones save it), so map it across here.
static func monster_color(classic: Color) -> Color:
	for i in Data.PALETTES.size():
		if classic.is_equal_approx(Data.PALETTES[i]):
			return of("monsters", "palette")[i]
	return classic


## True for a complete scope -> theme map that this build can show.
static func valid_picks(p: Variant) -> bool:
	return p is Dictionary and SCOPES.all(func(scope): return p.has(scope) and THEMES.has(p[scope]))


## Everything wrong with the themes above, as readable lines. The smoke test
## fails on any, so a typo can't silently fall back to Classic.
static func problems() -> PackedStringArray:
	return check(THEMES)


static func check(themes: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for id in themes:
		for scope in themes[id]:
			if scope == "name":
				continue
			if not BASE.has(scope):
				out.append("%s: unknown scope '%s'" % [id, scope])
				continue
			_check_values(out, "%s.%s" % [id, scope], BASE[scope], themes[id][scope])
	return out


static func _check_values(out: PackedStringArray, where: String, base: Dictionary, changes: Dictionary) -> void:
	for key in changes:
		var at := "%s.%s" % [where, key]
		var value: Variant = changes[key]
		if not base.has(key):
			out.append("%s: no such setting" % at)
		elif typeof(value) != typeof(base[key]):
			out.append("%s: should be %s" % [at, type_string(typeof(base[key]))])
		elif value is Dictionary:
			_check_values(out, at, base[key], value)
		elif value is Array and (value.is_empty() or not value.all(func(c): return c is Color)):
			out.append("%s: should be a list of colours" % at)
		elif value is Array and key in ["palette", "glow"] and value.size() != base[key].size():
			out.append("%s: needs %d colours" % [at, base[key].size()])
		elif key == "shape":
			var allowed: Array = HEAP_SHAPES if base.has("fill") else Flare.SHAPES
			if not allowed.has(value):
				out.append("%s: '%s' is not one of %s" % [at, value, ", ".join(allowed)])
		elif key == "count" and (value < 0 or value > Flare.MAX_COUNT):
			out.append("%s: must be 0 to %d" % [at, Flare.MAX_COUNT])
		elif key == "size" and (value <= 0.0 or value > Flare.MAX_SIZE):
			out.append("%s: must be above 0, up to %d" % [at, int(Flare.MAX_SIZE)])
