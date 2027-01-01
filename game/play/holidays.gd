class_name Holidays
extends RefCounted
## Which holiday theme a date falls in. Dates are the device's own, and both
## ends of a range are included.

## Theme id -> its days. Fixed dates are [month, day], and a range may run past
## New Year. "easter" counts days from Easter Sunday instead.
const DATES := {
	"christmas": {"from": [12, 12], "to": [1, 2]},
	"halloween": {"from": [10, 20], "to": [10, 31]},
	"easter": {"easter": [-7, 1]},  # Palm Sunday to Easter Monday
}


## The holiday theme for a date with "year", "month" and "day", or "" for none.
static func on(date: Dictionary) -> String:
	for id in DATES:
		if _within(DATES[id], date):
			return id
	return ""


static func _within(days: Dictionary, date: Dictionary) -> bool:
	if days.has("easter"):
		var off := roundi((_unix(date) - _unix(easter(date["year"]))) / 86400.0)
		return off >= days["easter"][0] and off <= days["easter"][1]
	var day: int = date["month"] * 100 + date["day"]
	var from: int = days["from"][0] * 100 + days["from"][1]
	var to: int = days["to"][0] * 100 + days["to"][1]
	return day >= from and day <= to if from <= to else day >= from or day <= to


static func _unix(date: Dictionary) -> int:
	return Time.get_unix_time_from_datetime_dict({"year": date["year"], "month": date["month"], "day": date["day"]})


## Easter Sunday in the Western (Gregorian) calendar, by the anonymous algorithm.
@warning_ignore("integer_division")
static func easter(year: int) -> Dictionary:
	var a := year % 19
	var b := year / 100
	var c := year % 100
	var h := (19 * a + b - b / 4 - (b - (b + 8) / 25 + 1) / 3 + 15) % 30
	var l := (32 + 2 * (b % 4) + 2 * (c / 4) - h - c % 4) % 7
	var n := h + l - 7 * ((a + 11 * h + 22 * l) / 451) + 114
	return {"year": year, "month": n / 31, "day": n % 31 + 1}


## "2027-03-28" as a date, or {} if there is no such day.
static func parse(text: String) -> Dictionary:
	var p := text.split("-")
	if p.size() != 3 or not (p[0].is_valid_int() and p[1].is_valid_int() and p[2].is_valid_int()):
		return {}
	var date := {"year": int(p[0]), "month": int(p[1]), "day": int(p[2])}
	# Checked by hand: the engine logs an error for a day that doesn't exist.
	var leap: bool = date["year"] % 4 == 0 and (date["year"] % 100 != 0 or date["year"] % 400 == 0)
	var most: int = {2: 29 if leap else 28, 4: 30, 6: 30, 9: 30, 11: 30}.get(date["month"], 31)
	if date["month"] < 1 or date["month"] > 12 or date["day"] < 1 or date["day"] > most:
		return {}
	return date
