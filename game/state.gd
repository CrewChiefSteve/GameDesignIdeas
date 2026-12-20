extends Node
## Autoload "Game": owns the save state and the gameplay RNG.
## The greybox is client-only. The GDD's server-owned roster comes with the vertical slice.

var save_path := "user://save.dat"
var state: Dictionary = {}
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	if OS.get_cmdline_user_args().has("--smoke"):
		save_path = "user://smoke.dat"
		new_game()
	elif not load_game():
		new_game()


func new_game() -> void:
	state = Monsters.new_state()
	save()


func save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f != null:
		f.store_var(state)


func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var data = f.get_var()
	if typeof(data) != TYPE_DICTIONARY or data.get("version", 0) != 1:
		return false
	state = data
	return true


func mon(id: int):
	return Monsters.by_id(state, id)


func active() -> Array:
	return Monsters.with_status(state, "active")


func has_free_slot() -> bool:
	return active().size() < Data.ACTIVE_SLOTS


## The starter is a pick of 3 identical eggs that secretly hold one of each family.
func pick_starter(family: String) -> Dictionary:
	var m := hatch(Monsters.new_egg("starter", family))
	state["first_id"] = m["id"]
	state["starter_done"] = true
	save()
	return m


func hatch(egg: Dictionary) -> Dictionary:
	var m := Monsters.hatch(state, egg, rng)
	state["monsters"].append(m)
	state["eggs"].erase(egg)
	save()
	return m


func buy(item: String) -> String:
	var price: int = Data.PRICES[item]
	if state["coins"] < price:
		return "Not enough coins."
	if item == "egg" and state["eggs"].size() >= Data.NURSERY_SLOTS:
		return "The nursery is full."
	state["coins"] -= price
	match item:
		"food":
			state["food"] += Data.FOOD_PER_BUY
		"jelly":
			state["jelly"] += 1
		"egg":
			state["eggs"].append(Monsters.new_egg("market"))
	save()
	return "Bought."


## Stops a dead end: with no monsters and no eggs, the Heap leaves one at the gate.
func ensure_playable() -> String:
	if not state["starter_done"] or not active().is_empty() or not state["eggs"].is_empty():
		return ""
	state["eggs"].append(Monsters.new_egg("heap"))
	save()
	return "Your garden is empty, so the Heap has left an egg at the gate."
