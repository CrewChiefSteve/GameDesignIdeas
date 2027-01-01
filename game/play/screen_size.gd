extends Node
## Autoload "ScreenSize": how big the whole game is drawn on this device.
## 1.0 fits the full 540 x 960 layout. Larger values zoom everything and leave
## a shorter screen, which the garden and the matches lay out more tightly.
## A screen only goes as large as its spare room allows, so a narrow phone
## stays at 100% while a square handheld reaches about 175%.
##   godot --path game --resolution 720x720 -- --size=1.5

const SETTINGS := "user://display.cfg"
const BASE := Vector2(540, 960)
## The least room, in layout units, that every screen still fits in.
const LEAST := Vector2(540, 540)
const LARGEST := 1.8
const STEP := 0.05

var wanted := 1.0  # the player's choice; limit() may hold it back
var remember := true


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	remember = not args.has("--smoke")
	var cfg := ConfigFile.new()
	if remember and cfg.load(SETTINGS) == OK:
		var saved: Variant = cfg.get_value("display", "size", 1.0)
		if saved is float:
			wanted = clampf(saved, 1.0, LARGEST)
	for arg in args:
		if arg.begins_with("--size="):
			# A size asked for by hand is for this run only.
			remember = false
			wanted = clampf(arg.trim_prefix("--size=").to_float(), 1.0, LARGEST)
	get_tree().root.size_changed.connect(_apply)
	_apply()


## The largest size this screen has room for.
func limit() -> float:
	var win := Vector2(get_tree().root.size)
	var room := win / minf(win.x / BASE.x, win.y / BASE.y)
	return clampf(snappedf(minf(room.x / LEAST.x, room.y / LEAST.y) - STEP / 2.0, STEP), 1.0, LARGEST)


func current() -> float:
	return minf(wanted, limit())


func choose(value: float) -> void:
	wanted = clampf(snappedf(value, STEP), 1.0, limit())
	_apply()
	if remember:
		var cfg := ConfigFile.new()
		cfg.set_value("display", "size", wanted)
		cfg.save(SETTINGS)


func _apply() -> void:
	var root := get_tree().root
	if not is_equal_approx(root.content_scale_factor, current()):
		root.content_scale_factor = current()


## True when a screen this tall is too short for the full-height layout.
static func short(height: float) -> bool:
	return height < BASE.y - 1.0


## Puts a fair game's Continue button along the bottom of the screen.
static func place_continue(b: Button, screen: Vector2) -> void:
	var tight := short(screen.y)
	b.position = Vector2(40, screen.y - (76.0 if tight else 120.0))
	b.size = Vector2(screen.x - 80.0, 64.0 if tight else 90.0)
