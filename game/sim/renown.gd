class_name Renown
extends RefCounted
## The hidden win counter (GDD: Renown and lineage).

## 0..1 position along the flattening curve: 1 - e^(-(R + 2L) / tau).
static func luck(renown: float, lineage: float) -> float:
	return 1.0 - exp(-(renown + 2.0 * lineage) / Data.RENOWN_TAU)


static func odds(key: String, renown: float, lineage: float) -> float:
	var pair = Data.RARE_ODDS[key]
	return lerpf(pair[0], pair[1], luck(renown, lineage))


static func title_index(renown: float) -> int:
	var idx := 0
	for i in Data.RENOWN_TITLES.size():
		if renown >= Data.RENOWN_TITLES[i][0]:
			idx = i
	return idx


static func title(renown: float) -> String:
	return Data.RENOWN_TITLES[title_index(renown)][1]


## Renown for one heat win.
static func heat_value(tier: int) -> float:
	var t = Data.TIERS[tier]
	return float(t["renown"]) * (2.0 if t["lethal"] else 1.0)
