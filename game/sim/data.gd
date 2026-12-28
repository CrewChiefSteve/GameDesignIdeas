class_name Data
extends RefCounted
## Tuning tables for the greybox. Starting values come from docs/GDD.md.
## Anything the GDD leaves open is marked TUNE.

const STATS := ["speed", "power", "agility", "stamina", "wits"]
const STAT_SHORT := {"speed": "SPD", "power": "POW", "agility": "AGI", "stamina": "STA", "wits": "WIT"}

const GRADES := ["E", "D", "C", "B", "A", "S"]
const GRADE_MULT := [0.6, 0.8, 1.0, 1.2, 1.4, 1.6]
const GRADE_WEIGHTS := [15, 30, 30, 17, 7, 1]  # TUNE: hatch odds per grade

# MVP families (Monster Bible, step 11). "cap" is the highest grade index.
const FAMILIES := {
	"skimmer": {"name": "Skimmer", "strong": "speed", "secondary": "agility", "weak": "power", "cap": 5},
	"mulchkin": {"name": "Mulchkin", "strong": "power", "secondary": "stamina", "weak": "wits", "cap": 5},
	"heapling": {"name": "Heapling", "strong": "", "secondary": "", "weak": "", "cap": 4},
}

const TEMPERAMENTS := {
	"bold": "Bold",
	"timid": "Timid",
	"diligent": "Diligent",
	"lazy": "Lazy",
	"hothead": "Hothead",
	"clever": "Clever",
}

const MOODS := ["Sad", "Glum", "Content", "Happy", "Joyful"]
const RARITIES := ["Common", "Uncommon", "Rare", "Epic", "Mythic"]

const PALETTES := [
	Color(0.36, 0.66, 0.86), Color(0.86, 0.47, 0.36), Color(0.52, 0.72, 0.34), Color(0.78, 0.62, 0.28),
	Color(0.62, 0.48, 0.8), Color(0.86, 0.52, 0.7), Color(0.4, 0.72, 0.68), Color(0.6, 0.6, 0.64),
]

# rarity: index into RARITIES. kind: good | bad | mixed | flawed.
# "mult" scales a stat everywhere; the other keys are read by the sims.
const TRAITS := {
	"quick_feet": {"name": "Quick Feet", "rarity": 0, "kind": "good", "mult": {"speed": 1.08}, "desc": "+8% Speed"},
	"heavy_hitter": {"name": "Heavy Hitter", "rarity": 0, "kind": "good", "mult": {"power": 1.08}, "desc": "+8% Power"},
	"nimble": {"name": "Nimble", "rarity": 0, "kind": "good", "mult": {"agility": 1.08}, "desc": "+8% Agility"},
	"sturdy": {"name": "Sturdy", "rarity": 0, "kind": "good", "mult": {"stamina": 1.08}, "desc": "+8% Stamina"},
	"sharp": {"name": "Sharp", "rarity": 0, "kind": "good", "mult": {"wits": 1.08}, "desc": "+8% Wits"},
	"crowd_favorite": {"name": "Crowd Favorite", "rarity": 0, "kind": "good", "desc": "+1 cheer charge per heat"},
	"cowardly": {"name": "Cowardly", "rarity": 0, "kind": "bad", "desc": "May refuse to engage below 50% Stamina"},
	"clumsy": {"name": "Clumsy", "rarity": 0, "kind": "bad", "mult": {"agility": 0.92}, "desc": "-8% Agility"},
	"sluggish": {"name": "Sluggish", "rarity": 0, "kind": "bad", "mult": {"speed": 0.92}, "desc": "-8% Speed"},
	"glass_cannon": {"name": "Glass Cannon", "rarity": 1, "kind": "mixed", "mult": {"power": 1.25, "stamina": 0.75}, "desc": "+25% Power, -25% Stamina"},
	"sprinter": {"name": "Sprinter", "rarity": 1, "kind": "mixed", "mult": {"speed": 1.15, "stamina": 0.9}, "desc": "+15% Speed, -10% Stamina"},
	"fast_learner": {"name": "Fast Learner", "rarity": 1, "kind": "good", "train": 1.15, "desc": "+15% training gains"},
	"thick_hide": {"name": "Thick Hide", "rarity": 1, "kind": "good", "desc": "Takes 12% less damage in a Brawl"},
	"iron_lungs": {"name": "Iron Lungs", "rarity": 1, "kind": "good", "desc": "+15% Stamina in the last stretch of a race"},
	"second_wind": {"name": "Second Wind", "rarity": 2, "kind": "good", "desc": "Once per match, recovers when nearly spent"},
	"clutch": {"name": "Clutch", "rarity": 2, "kind": "good", "desc": "+15% to all stats in the final heat"},
	"photo_finish": {"name": "Photo Finish", "rarity": 2, "kind": "good", "desc": "+10% pace in the last third of a race"},
	"champions_heart": {"name": "Champion's Heart", "rarity": 3, "kind": "good", "desc": "+10% to all stats in lethal cups"},
	"prodigy": {"name": "Prodigy", "rarity": 3, "kind": "good", "train": 1.3, "desc": "+30% training gains"},
	"deathless_lineage": {"name": "Deathless Lineage", "rarity": 4, "kind": "good", "desc": "Survives its first lethal loss, then the trait is spent"},
	"flawed_frail": {"name": "Flawed: Frail", "rarity": 0, "kind": "flawed", "mult": {"stamina": 0.88}, "desc": "-12% Stamina (unstable fusion)"},
	"flawed_dull": {"name": "Flawed: Dull", "rarity": 0, "kind": "flawed", "mult": {"wits": 0.88, "agility": 0.94}, "desc": "-12% Wits, -6% Agility (unstable fusion)"},
	"flawed_jittery": {"name": "Flawed: Jittery", "rarity": 0, "kind": "flawed", "mult": {"speed": 0.9}, "desc": "-10% Speed (unstable fusion)"},
}

# Fusion inheritance chance per trait, by rarity (GDD: Fusion).
const TRAIT_INHERIT := [0.5, 0.4, 0.3, 0.2, 0.1]

# Rare-outcome odds: [base, max] (GDD: Renown and lineage).
const RARE_ODDS := {"rare": [0.08, 0.20], "epic": [0.02, 0.07], "mythic": [0.002, 0.015]}
const UNCOMMON_CHANCE := 0.25  # TUNE: not in the GDD
const RENOWN_TAU := 150.0  # TUNE: the GDD gives the curve but no constant
const PITY_EGGS := 10

const RENOWN_TITLES := [
	[0, "Unknown"], [10, "Local Favorite"], [30, "Regional Star"],
	[75, "Circuit Darling"], [150, "National Hero"], [300, "Living Legend"],
]

# Garden Day actions (GDD: Garden and care).
const AP_PER_DAY := 3
const DRILLS := {
	"sprint_track": {"name": "Sprint track", "main": "speed", "side": "stamina"},
	"heavy_bag": {"name": "Heavy bag", "main": "power", "side": "stamina"},
	"hop_course": {"name": "Hop course", "main": "agility", "side": "speed"},
	"long_haul": {"name": "Long haul", "main": "stamina", "side": "power"},
	"puzzle_box": {"name": "Puzzle box", "main": "wits", "side": "agility"},
}
const TRAIN_MAIN := 1.3  # TUNE: levels per drill at grade C, Content mood, no fatigue
const TRAIN_SIDE := 0.65
const TRAIN_FATIGUE := 18
const REST_FATIGUE := 50
const INJURY_FATIGUE := 80
const INJURY_CHANCE := 0.2
const INJURY_DAYS := 3
const ADULT_AGE := 10  # TUNE: length of the juvenile period
const PRIME_MIN := 40
const PRIME_MAX := 60
const ACTIVE_SLOTS := 6
const NURSERY_SLOTS := 4
const COACH_BONUS := 1.15

# Cup ladder. The MVP stops at Gold. "base" is the opponents' key-stat level.
const TIERS := [
	{"name": "Bronze", "base": 12.0, "lethal": false, "coins": 40, "renown": 1},
	{"name": "Silver", "base": 28.0, "lethal": true, "coins": 120, "renown": 2},
	{"name": "Gold", "base": 46.0, "lethal": true, "coins": 300, "renown": 4},
]
const HEAT_SCALE := [0.9, 1.0, 1.1]
const HEATS := 3
const EVENTS := {
	"sprint": {"name": "Sprint Race", "keys": ["speed", "stamina"]},
	"brawl": {"name": "Brawl", "keys": ["power", "agility", "stamina"]},
}
const PROTECT_UNTIL_OWNED := 3  # onboarding: first monster can't die until you own this many

# Match noise. Tuned with tools/balance.gd so a 20% stat edge wins about 75%.
const RACE_FORM_SD := 0.095
const BRAWL_FORM_SD := 0.3
const CHEERS := 3

const PRICES := {"food": 20, "egg": 150, "jelly": 60}
const FOOD_PER_BUY := 3
const JELLY_BONUS := 1.1

# Daily Fair (one minigame play per Garden Day). All TUNE: not in the GDD.
# The fair runs one game a day, in this order. "stat" is the one that helps
# in the game and the one a Spark raises.
const FAIR_GAMES := {
	"dig": {"name": "Heap Dig", "stat": "wits"},
	"catch": {"name": "Jelly Catch", "stat": "speed"},
	"wobble": {"name": "Egg Wobble", "stat": "agility"},
	"shove": {"name": "Boulder Shove", "stat": "power"},
	"hum": {"name": "Kazoo Choir", "stat": "stamina"},
}
const FAIR_RESULTS := ["Bronze", "Silver", "Gold"]
# Reward odds per result: [Bronze, Silver, Gold], each column sums to 100.
const FAIR_ODDS := {
	"coins": [45, 30, 20],
	"food": [35, 25, 15],
	"pep": [12, 20, 20],
	"jelly": [5, 8, 10],
	"runt_egg": [3, 8, 10],
	"mystery_egg": [0, 5, 10],
	"spark": [0, 3, 10],
	"prize_egg": [0, 1, 5],
}
const FAIR_COINS := [10, 25, 50]
const FAIR_FOOD := [2, 3, 5]
const FAIR_PITY := 10  # plays without an egg before a mystery egg is guaranteed
const PEP_BONUS := 1.1
const PEP_DAYS := 3
const SPARK_CAP := 5  # permanent +1s per monster, for life
const RUNT_GRADE_CAP := 2  # C
const PRIZE_GRADE_MIN := 3  # B
const PRIZE_RARE_MULT := 2.0
# Heap Dig: 9 mounds. Trinkets found map to 0-1 Bronze, 2 Silver, 3 Gold.
const DIG_TRINKETS := 4
const DIG_DIGS := 3
const DIG_PEEK_BASE := 0.2  # chance to sniff out one mound at 0 Wits; 100% at 99

# Jelly Catch: points needed for Silver and Gold; run speed in field widths
# per second, and how much 99 Speed adds to it.
const CATCH_SECONDS := 25.0
const CATCH_SILVER := 15
const CATCH_GOLD := 24
const CATCH_RUN_BASE := 0.42
const CATCH_RUN_BONUS := 0.7

# Egg Wobble: total seconds balanced across WOBBLE_EGGS eggs for Silver and
# Gold. The ramps are how fast an egg gets harder per second it stays up;
# WOBBLE_CALM is how much 99 Agility calms the wobble.
const WOBBLE_EGGS := 3
const WOBBLE_SILVER := 15
const WOBBLE_GOLD := 32
const WOBBLE_TIP_RAMP := 0.9
const WOBBLE_GUST_RAMP := 0.3
const WOBBLE_CALM := 0.25

# Boulder Shove: metres up the ramp needed for Silver and Gold. SHOVE_BASE is
# a perfect shove at 0 Power and SHOVE_BONUS what 99 Power adds. The boulder
# rolls back SHOVE_ROLL m/s plus SHOVE_STEEP per metre of height, and a
# mistimed tap loses SHOVE_SLIP metres.
const SHOVE_SECONDS := 25.0
const SHOVE_SILVER := 10
const SHOVE_GOLD := 17
const SHOVE_BASE := 1.0
const SHOVE_BONUS := 0.4
const SHOVE_ROLL := 0.3
const SHOVE_STEEP := 0.05
const SHOVE_SLIP := 0.8

# Kazoo Choir: seconds in tune needed for Silver and Gold. HUM_BREATH is the
# seconds of off-key breath at 0 Stamina and HUM_BONUS what 99 Stamina adds;
# breath refills at HUM_REFILL per second in tune. HUM_RAMP is how fast the
# song speeds up.
const HUM_SILVER := 10
const HUM_GOLD := 20
const HUM_BREATH := 4.0
const HUM_BONUS := 1.0
const HUM_REFILL := 0.5
const HUM_RAMP := 0.045
const HUM_MAX_SECONDS := 60.0

const NAMES := [
	"Pip", "Mossy", "Bean", "Clod", "Wobble", "Nib", "Tuft", "Gloop", "Sprig", "Dab", "Pebble", "Scoot",
	"Mulch", "Fizz", "Burble", "Nubbin", "Plop", "Twig", "Smudge", "Crumb", "Dollop", "Skitter", "Bog",
	"Peel", "Sprout", "Lump", "Zest", "Midge", "Drizzle", "Thimble", "Soggy", "Rind", "Puddle", "Knot",
]
