class_name Themes
extends RefCounted
## Appearance themes. Each scope (monsters, overworld, events, menus) picks its
## theme on its own, so one change can be compared while the rest stays put.
##
## BASE holds every themeable value with its Classic look. A theme lists only
## what it changes; everything else falls back to BASE. Themes are paint only:
## they can't touch rules, tap areas, or the shapes, eyes and mouths that tell
## the player a monster's family, stats, temperament and mood.
##
## Values that are dictionaries (the heap and the flares) are merged key by key.
## Their options are deliberately few: see HEAP_SHAPES and Flare.

const SCOPES := ["monsters", "overworld", "events", "menus"]
const HEAP_SHAPES := ["mound", "cone"]

## Text on its background in menus: [text, backgrounds]. check() holds each pair
## to READABLE, the usual contrast minimum for small text (WCAG AA).
const READABLE := 4.5
const TEXT_PAIRS := [
	["text", ["panel", "bar", "button_pressed"]], ["dim", ["panel", "bar"]],
	["good", ["panel", "bar"]], ["warn", ["panel", "bar"]], ["button_text", ["button", "button_hover"]],
	["silver", ["bar"]], ["gold", ["bar"]],
]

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
	# Panels, buttons, the top bar, the monster card, and match and fair headers.
	# Text drawn over a scene keeps its own white with a dark outline.
	"menus": {
		"text": Color.WHITE,
		"dim": Color(0.8, 0.8, 0.83),
		"good": Color(0.65, 0.9, 0.65),
		"warn": Color(1.0, 0.6, 0.5),
		"bar": Color(0.13, 0.12, 0.16),  # top bar, card, headers and messages
		"panel": Color(0.14, 0.13, 0.18),
		"panel_edge": Color(1, 1, 1, 0.25),
		"shade": Color(0, 0, 0, 0.6),  # over the garden, behind a panel
		"button": Color(0.27, 0.3, 0.42),
		"button_hover": Color(0.33, 0.37, 0.52),
		"button_pressed": Color(0.2, 0.5, 0.45),
		"button_disabled": Color(0.2, 0.2, 0.25),
		"button_text": Color(0.875, 0.875, 0.875),
		"slot": Color(1, 1, 1, 0.1),  # the food and ball tray
		"slot_edge": Color(1, 1, 1, 0.4),
		"meter": Color(0, 0, 0, 0.35),  # the empty part of a bar on the card
		"score": Color(0.25, 0.25, 0.28),  # the same, in a header
		"stat": Color(0.55, 0.8, 1.0),
		"fatigue": Color(0.9, 0.8, 0.4),
		"prime": Color(0.75, 0.6, 0.9),
		"action": Color(1.0, 0.85, 0.25),
		"action_used": Color(1, 1, 1, 0.15),
		"silver": Color(0.85, 0.87, 0.92),
		"gold": Color(1.0, 0.82, 0.25),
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
	# Near-black menus over a quiet night garden. Plain on purpose: no flares, so
	# nothing bright moves. Bodies and signals stay light enough to tell apart.
	"dark": {
		"name": "Dark",
		"monsters": {
			# Lighter than the night behind it, or a Skimmer's thin legs disappear.
			"ink": Color(0.42, 0.43, 0.5),
			"palette": [
				Color(0.32, 0.58, 0.76), Color(0.76, 0.42, 0.33), Color(0.46, 0.64, 0.31), Color(0.7, 0.56, 0.26),
				Color(0.56, 0.44, 0.73), Color(0.77, 0.47, 0.63), Color(0.35, 0.64, 0.6), Color(0.55, 0.55, 0.6),
			],
		},
		"overworld": {
			"ink": Color(0.05, 0.05, 0.07),
			"sky": Color(0.07, 0.08, 0.14),
			"sun": Color(0.82, 0.83, 0.78),
			"cloud": Color(0.3, 0.33, 0.42, 0.5),
			"hill": Color(0.1, 0.16, 0.16),
			"ground": Color(0.13, 0.2, 0.17),
			"field": Color(0.17, 0.26, 0.21),
			"grass": Color(0.22, 0.34, 0.26),
			"flowers": [Color(0.62, 0.56, 0.32), Color(0.6, 0.42, 0.5), Color(0.6, 0.62, 0.68)],
			"wood": Color(0.42, 0.32, 0.23),
			"grove": Color(0.15, 0.25, 0.2),
			"stone": Color(0.5, 0.5, 0.54),
			"boulder": Color(0.42, 0.42, 0.47),
			"hut_wall": Color(0.55, 0.49, 0.38),
			"hut_roof": Color(0.47, 0.26, 0.22),
			"awning": Color(0.62, 0.27, 0.25),
			"tent": Color(0.4, 0.31, 0.58),
			"canvas": Color(0.66, 0.62, 0.52),
			"track": Color(0.48, 0.38, 0.27),
			"bed": Color(0.25, 0.42, 0.27),
			"bush": Color(0.19, 0.36, 0.22),
			"berries": Color(0.72, 0.26, 0.33),
			"nest": Color(0.53, 0.45, 0.26),
			"bin": Color(0.25, 0.35, 0.29),
			"heap": {
				"fill": Color(0.25, 0.19, 0.16),
				"layers": Color(0.34, 0.26, 0.21),
				"scraps": [Color(0.62, 0.52, 0.25), Color(0.36, 0.5, 0.26), Color(0.58, 0.33, 0.25)],
				"eyes": Color(0.85, 0.85, 0.82),
			},
			"heap_flare": {"colors": [Color(0.7, 0.75, 0.85, 0.18)]},
		},
		"events": {
			"ink": Color(0.05, 0.05, 0.07),
			"sky": Color(0.07, 0.08, 0.14),
			"cloud": Color(0.3, 0.33, 0.42, 0.45),
			"ground": Color(0.13, 0.2, 0.17),
			"ground_edge": Color(0.25, 0.38, 0.29),
			"stands": Color(0.17, 0.15, 0.17),
			"crowd": [
				Color(0.24, 0.38, 0.48), Color(0.48, 0.29, 0.25), Color(0.31, 0.42, 0.24), Color(0.45, 0.37, 0.21),
				Color(0.37, 0.3, 0.47), Color(0.49, 0.32, 0.41), Color(0.25, 0.42, 0.4), Color(0.37, 0.37, 0.41),
			],
			"lane": Color(0.35, 0.28, 0.21),
			"lane_edge": Color(0.48, 0.38, 0.28),
			"dust": Color(0.5, 0.46, 0.4, 0.7),
			"ring": Color(0.38, 0.33, 0.25),
			"boulder": Color(0.46, 0.46, 0.51),
			"boulder_spots": Color(0.35, 0.35, 0.39),
			"soil": Color(0.36, 0.27, 0.21),
			"stage_sky": Color(0.1, 0.09, 0.17),
			"stage_ground": Color(0.13, 0.2, 0.17),
			"impact": {"colors": [Color(0.95, 0.9, 0.55)]},
		},
		"menus": {
			"text": Color(0.88, 0.88, 0.9),
			"dim": Color(0.66, 0.66, 0.7),
			"good": Color(0.55, 0.82, 0.57),
			"warn": Color(1.0, 0.56, 0.47),
			"bar": Color(0.045, 0.045, 0.06),
			"panel": Color(0.075, 0.075, 0.095),
			"panel_edge": Color(1, 1, 1, 0.16),
			"shade": Color(0, 0, 0, 0.7),
			"button": Color(0.16, 0.17, 0.22),
			"button_hover": Color(0.21, 0.23, 0.3),
			"button_pressed": Color(0.12, 0.36, 0.32),
			"button_disabled": Color(0.1, 0.1, 0.125),
			"button_text": Color(0.82, 0.82, 0.85),
			"slot": Color(1, 1, 1, 0.06),
			"slot_edge": Color(1, 1, 1, 0.25),
			"meter": Color(1, 1, 1, 0.1),
			"score": Color(0.19, 0.19, 0.22),
			"stat": Color(0.42, 0.65, 0.85),
			"fatigue": Color(0.76, 0.67, 0.34),
			"prime": Color(0.62, 0.5, 0.76),
			"action": Color(0.92, 0.76, 0.25),
			"silver": Color(0.72, 0.74, 0.8),
			"gold": Color(0.92, 0.74, 0.25),
		},
	},
	# Holidays. Each leaves the menus out, so those stay Light or Dark as chosen.
	# Dates are in Holidays. Body and rarity colours stay Classic.
	"christmas": {
		"name": "Christmas",
		"monsters": {
			# Stronger than Classic, whose blue fades into snow.
			"glow": [Color(0.15, 0.5, 1.0, 0.42), Color(0.62, 0.25, 1.0, 0.42), Color(1.0, 0.7, 0.0, 0.55)],
			"aura": {"shape": "flake", "colors": [Color.WHITE], "count": 6, "size": 5.0},
		},
		"overworld": {
			"sky": Color(0.4, 0.52, 0.72),
			"sun": Color(1.0, 0.98, 0.9),
			"cloud": Color(0.93, 0.95, 1.0, 0.75),
			"hill": Color(0.62, 0.72, 0.84),
			"ground": Color(0.6, 0.71, 0.83),
			"field": Color(0.7, 0.8, 0.9),
			"grass": Color(0.43, 0.55, 0.69),
			"flowers": [Color(0.85, 0.2, 0.22), Color(0.2, 0.5, 0.3), Color.WHITE],
			"wood": Color(0.5, 0.35, 0.25),
			"grove": Color(0.5, 0.63, 0.75),
			"hut_wall": Color(0.72, 0.47, 0.3),
			"hut_roof": Color(0.95, 0.97, 1.0),
			"awning": Color(0.82, 0.18, 0.2),
			"tent": Color(0.15, 0.45, 0.28),
			"bed": Color(0.75, 0.25, 0.25),
			"bush": Color(0.16, 0.42, 0.26),
			"berries": Color(0.88, 0.15, 0.2),
			"bin": Color(0.2, 0.42, 0.3),
			"bunting": [Color(0.85, 0.18, 0.2), Color.WHITE, Color(0.15, 0.5, 0.3)],
			"heap": {
				"shape": "cone",
				"fill": Color(0.13, 0.4, 0.25),
				"layers": Color(0.93, 0.96, 1.0),
				"scraps": [Color(0.9, 0.2, 0.2), Color(1.0, 0.78, 0.2), Color(0.3, 0.6, 1.0), Color(0.95, 0.45, 0.75)],
				"glow": Color(1.0, 0.9, 0.55, 0.35),
				"twinkle": true,
			},
			"heap_flare": {"shape": "spark", "colors": [Color(1.0, 0.88, 0.35)], "count": 5, "size": 6.0},
			"ambient": {"shape": "flake", "colors": [Color.WHITE, Color(0.9, 0.95, 1.0)], "count": 45, "size": 4.5, "drift": 26.0},
		},
		"events": {
			"sky": Color(0.4, 0.52, 0.72),
			"cloud": Color(0.93, 0.95, 1.0, 0.7),
			"ground": Color(0.6, 0.71, 0.83),
			"ground_edge": Color(0.43, 0.55, 0.69),
			"stands": Color(0.42, 0.3, 0.28),
			"lane": Color(0.74, 0.83, 0.92),
			"lane_edge": Color(0.45, 0.57, 0.72),
			"dust": Color(1, 1, 1, 0.85),
			"ring": Color(0.74, 0.83, 0.92),
			"stage_sky": Color(0.2, 0.27, 0.45),
			"stage_ground": Color(0.56, 0.67, 0.8),
			"confetti": {"shape": "flake", "colors": [Color.WHITE, Color(1.0, 0.82, 0.3), Color(0.95, 0.3, 0.3)], "size": 8.0},
			"impact": {"shape": "flake", "colors": [Color.WHITE, Color(1.0, 0.85, 0.35)], "size": 9.0},
		},
	},
	"halloween": {
		"name": "Halloween",
		"monsters": {
			"aura": {"shape": "spark", "colors": [Color(1.0, 0.6, 0.15, 0.95)], "count": 5, "size": 4.5},
		},
		"overworld": {
			"sky": Color(0.44, 0.31, 0.5),
			"sun": Color(1.0, 0.86, 0.55),
			"cloud": Color(0.28, 0.2, 0.36, 0.65),
			"hill": Color(0.36, 0.29, 0.38),
			"ground": Color(0.47, 0.42, 0.36),
			"field": Color(0.57, 0.5, 0.4),
			"grass": Color(0.34, 0.32, 0.25),
			"flowers": [Color(1.0, 0.55, 0.1), Color(0.95, 0.75, 0.3), Color(0.6, 0.4, 0.75)],
			"wood": Color(0.42, 0.32, 0.29),
			"grove": Color(0.36, 0.37, 0.36),
			"hut_wall": Color(0.95, 0.72, 0.35),
			"hut_roof": Color(0.3, 0.22, 0.38),
			"awning": Color(0.95, 0.5, 0.1),
			"tent": Color(0.38, 0.22, 0.52),
			"canvas": Color(0.98, 0.62, 0.2),
			"bed": Color(0.45, 0.4, 0.5),
			"bush": Color(0.36, 0.37, 0.24),
			"berries": Color(1.0, 0.5, 0.1),
			"bin": Color(0.33, 0.3, 0.38),
			"bunting": [Color(1.0, 0.52, 0.1), Color(0.25, 0.18, 0.3), Color(0.6, 0.38, 0.8)],
			"heap": {  # the Heap as a pumpkin, lit from inside
				"fill": Color(0.88, 0.45, 0.12),
				"layers": Color(0.68, 0.31, 0.08),
				"scraps": [Color(0.45, 0.55, 0.22), Color(1.0, 0.72, 0.25), Color(0.5, 0.25, 0.1)],
				"eyes": Color(1.0, 0.93, 0.5),
				"glow": Color(1.0, 0.55, 0.1, 0.4),
			},
			"heap_flare": {"colors": [Color(0.6, 0.95, 0.45, 0.45)], "count": 5},
			"ambient": {"shape": "leaf", "colors": [Color(0.95, 0.5, 0.15), Color(0.8, 0.3, 0.12), Color(0.95, 0.72, 0.25)], "count": 18, "size": 6.0, "drift": 20.0, "sway": 34.0},
		},
		"events": {
			"sky": Color(0.44, 0.31, 0.5),
			"cloud": Color(0.28, 0.2, 0.36, 0.6),
			"ground": Color(0.47, 0.42, 0.36),
			"ground_edge": Color(0.34, 0.32, 0.25),
			"stands": Color(0.28, 0.22, 0.31),
			"lane": Color(0.66, 0.5, 0.36),
			"lane_edge": Color(0.42, 0.3, 0.24),
			"ring": Color(0.7, 0.55, 0.4),
			"stage_sky": Color(0.27, 0.18, 0.36),
			"stage_ground": Color(0.42, 0.38, 0.33),
			"confetti": {"shape": "leaf", "colors": [Color(1.0, 0.55, 0.1), Color(0.95, 0.75, 0.3), Color(0.65, 0.42, 0.85)], "size": 9.0},
			"impact": {"shape": "spark", "colors": [Color(1.0, 0.65, 0.15), Color(0.65, 1.0, 0.5)], "count": 7, "size": 9.0},
		},
	},
	"easter": {
		"name": "Easter",
		"monsters": {
			"aura": {"shape": "heart", "colors": [Color(1.0, 0.55, 0.72, 0.95)], "count": 5, "size": 5.0},
		},
		"overworld": {
			"sky": Color(0.7, 0.86, 0.97),
			"sun": Color(1.0, 0.94, 0.62),
			"hill": Color(0.58, 0.79, 0.52),
			"ground": Color(0.52, 0.77, 0.43),
			"field": Color(0.65, 0.87, 0.53),
			"grass": Color(0.42, 0.68, 0.36),
			"flowers": [Color(1.0, 0.85, 0.25), Color(1.0, 0.55, 0.72), Color(0.72, 0.55, 0.95), Color.WHITE],
			"wood": Color(0.72, 0.55, 0.4),
			"grove": Color(0.5, 0.74, 0.48),
			"hut_wall": Color(1.0, 0.95, 0.78),
			"hut_roof": Color(0.95, 0.6, 0.7),
			"awning": Color(0.98, 0.65, 0.75),
			"tent": Color(0.68, 0.58, 0.92),
			"canvas": Color(1.0, 0.95, 0.72),
			"bed": Color(0.6, 0.78, 0.92),
			"bush": Color(0.42, 0.7, 0.4),
			"berries": Color(1.0, 0.5, 0.68),
			"nest": Color(0.9, 0.78, 0.45),
			"bin": Color(0.5, 0.72, 0.66),
			"bunting": [Color(1.0, 0.65, 0.78), Color(1.0, 0.9, 0.5), Color(0.62, 0.85, 0.72), Color(0.72, 0.65, 0.95)],
			"heap": {  # the Heap as a painted egg
				"fill": Color(0.78, 0.68, 0.94),
				"layers": Color(1.0, 0.95, 0.65),
				"scraps": [Color(1.0, 0.6, 0.75), Color(0.55, 0.85, 0.75), Color(1.0, 0.85, 0.35)],
			},
			"heap_flare": {"shape": "heart", "colors": [Color(1.0, 0.55, 0.72, 0.9), Color(1.0, 0.8, 0.4, 0.9)], "count": 5, "size": 6.0},
			"ambient": {"shape": "leaf", "colors": [Color(1.0, 0.72, 0.82), Color(1.0, 0.95, 0.97)], "count": 20, "size": 4.0, "drift": 14.0, "sway": 30.0},
		},
		"events": {
			"sky": Color(0.7, 0.86, 0.97),
			"ground": Color(0.52, 0.77, 0.43),
			"ground_edge": Color(0.42, 0.68, 0.36),
			"stands": Color(0.72, 0.6, 0.72),
			"lane": Color(0.9, 0.76, 0.58),
			"lane_edge": Color(0.7, 0.55, 0.42),
			"ring": Color(0.96, 0.87, 0.68),
			"stage_sky": Color(0.45, 0.4, 0.65),
			"stage_ground": Color(0.5, 0.72, 0.46),
			"confetti": {"colors": [Color(1.0, 0.6, 0.75), Color(1.0, 0.88, 0.45), Color(0.6, 0.87, 0.75), Color(0.72, 0.62, 0.97)]},
			"impact": {"shape": "heart", "colors": [Color(1.0, 0.5, 0.68), Color(1.0, 0.85, 0.4)], "size": 9.0},
		},
	},
}

## scope -> theme id. What a release build shows until something changes it.
static var picks := {"monsters": "classic", "overworld": "classic", "events": "classic", "menus": "classic"}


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
		_check_text(out, id, themes[id].get("menus", {}))
	return out


static func _check_text(out: PackedStringArray, id: String, changes: Dictionary) -> void:
	var menus: Dictionary = (BASE["menus"] as Dictionary).merged(changes, true)
	for pair in TEXT_PAIRS:
		for back: String in pair[1]:
			if menus[pair[0]] is Color and menus[back] is Color:
				var ratio := contrast(menus[pair[0]], menus[back])
				if ratio < READABLE:
					out.append("%s.menus: '%s' is hard to read on '%s' (contrast %.1f, needs %.1f)" % [id, pair[0], back, ratio, READABLE])


## WCAG contrast between two solid colours: 1 is none, 21 is black on white.
static func contrast(a: Color, b: Color) -> float:
	var la := a.srgb_to_linear().get_luminance()
	var lb := b.srgb_to_linear().get_luminance()
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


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
