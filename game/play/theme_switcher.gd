extends Node
## Autoload "ThemeSwitcher": decides which themes are on screen.
##
## Players choose Light, Dark or Same as device in the garden's Display panel.
## On a holiday (see Holidays) its theme shows too, unless they turn that off.
## Both stand in for Classic only, and the holiday goes first: a scope the holiday
## leaves out, such as the menus, can still be Dark.
##
## Testers also get a way to compare two looks, A and B, on a live game.
## Each side holds a theme for every scope. The A/B chip on the right edge flips
## between them on any screen; the dots under it open the picker. Debug builds
## only: a release build shows Themes.picks as shipped.
##   godot --path game -- --theme=dusk
##   godot --path game -- --theme=monsters:dusk,events:dusk
##   godot --path game -- --date=2027-03-28

## The look on screen changed. Anything drawn every frame needs no telling.
signal changed

const SETTINGS := "user://themes.cfg"
const MODES := {"light": "Light", "dark": "Dark", "device": "Same as device"}

var sides := {
	"a": {"monsters": "classic", "overworld": "classic", "events": "classic", "menus": "classic"},
	"b": {"monsters": "dusk", "overworld": "dusk", "events": "dusk", "menus": "classic"},
}
var active := "a"
var mode := "device"
var holidays := true
var holiday := ""  # the holiday theme on screen, if any
var fake_date := {}
var shipped := {}
var device_was_dark := false
var flip_btn: Button
var picker: PanelContainer
var row: HBoxContainer
var chips: BoxContainer
var in_game := false
var side_btns := {}
var menus := {}
var remember := true


func _ready() -> void:
	shipped = Themes.picks.duplicate()
	var args := OS.get_cmdline_user_args()
	remember = not args.has("--smoke")
	if remember:
		_load()
	else:
		mode = "light"
		holidays = false
	if OS.is_debug_build():
		for line in Themes.problems():
			push_error("Theme " + line)
		for arg in args:
			if arg.begins_with("--theme="):
				# A look asked for by hand is for this run only, and shown as asked.
				remember = false
				mode = "light"
				holidays = false
				_from_arg(arg.trim_prefix("--theme="))
			elif arg.begins_with("--date="):
				fake_date = Holidays.parse(arg.trim_prefix("--date="))
				if fake_date.is_empty():
					push_error("%s: use a real date, such as --date=2027-03-28" % arg)
		_build()
	# The system may call back from another thread, so wait for the next frame.
	DisplayServer.set_system_theme_change_callback(_on_device_theme)
	refresh()


func _on_device_theme() -> void:
	refresh.call_deferred()


func _exit_tree() -> void:
	# Left in place, the callback outlives the scripts and crashes on quitting.
	DisplayServer.set_system_theme_change_callback(Callable())


func _notification(what: int) -> void:
	# Catches a change made, or a day passed, while the game was in the background.
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		if device_dark() != device_was_dark or current_holiday() != holiday:
			refresh()


func device_dark() -> bool:
	return DisplayServer.is_dark_mode_supported() and DisplayServer.is_dark_mode()


func is_dark() -> bool:
	return mode == "dark" or (mode == "device" and device_dark())


func set_mode(id: String) -> void:
	mode = id
	refresh()
	_save()


func set_holidays(on: bool) -> void:
	holidays = on
	refresh()
	_save()


## The holiday theme to show today, or "" for none.
func current_holiday() -> String:
	if not holidays:
		return ""
	return Holidays.on(Time.get_date_dict_from_system() if fake_date.is_empty() else fake_date)


## Puts the chosen look on screen.
func refresh() -> void:
	device_was_dark = device_dark()
	var picks: Dictionary = (sides[active] if OS.is_debug_build() else shipped).duplicate()
	holiday = current_holiday()
	for scope in picks:
		if picks[scope] != "classic":
			continue
		if holiday != "" and Themes.THEMES[holiday].has(scope):
			picks[scope] = holiday
		elif is_dark():
			picks[scope] = "dark"
	Themes.picks = picks
	changed.emit()


func use(side: String) -> void:
	_show(side)
	_save()


func _show(side: String) -> void:
	active = side
	flip_btn.text = side.to_upper()
	for id in side_btns:
		side_btns[id].set_pressed_no_signal(id == side)
	for scope in menus:
		menus[scope].select(Themes.THEMES.keys().find(sides[side][scope]))
	refresh()


func flip() -> void:
	use("b" if active == "a" else "a")


## Changes one scope on the side being shown.
func pick(scope: String, theme: String) -> void:
	sides[active][scope] = theme
	use(active)


func _from_arg(text: String) -> void:
	var picks := {}
	for scope in Themes.SCOPES:
		picks[scope] = "classic" if ":" in text else text
	for part in text.split(","):
		if ":" in part:
			picks[part.get_slice(":", 0)] = part.get_slice(":", 1)
	if picks.size() == Themes.SCOPES.size() and Themes.valid_picks(picks):
		active = "a"
		sides["a"] = picks
	else:
		push_error("--theme=%s: use a theme (%s), or scope:theme pairs (%s)" % [text, ", ".join(Themes.THEMES.keys()), ", ".join(Themes.SCOPES)])


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) != OK:
		return
	if MODES.has(cfg.get_value("player", "mode", "")):
		mode = cfg.get_value("player", "mode")
	holidays = cfg.get_value("player", "holidays", true) != false
	for side in sides:
		var saved: Variant = cfg.get_value("ab", side, {})
		if saved is Dictionary:
			# Settings saved before a scope existed are Classic there.
			saved = {"menus": "classic"}.merged(saved, true)
		if Themes.valid_picks(saved):
			sides[side] = saved
	if sides.has(cfg.get_value("ab", "active", "")):
		active = cfg.get_value("ab", "active")


func _save() -> void:
	if not remember:
		return
	var cfg := ConfigFile.new()
	for side in sides:
		cfg.set_value("ab", side, sides[side])
	cfg.set_value("ab", "active", active)
	cfg.set_value("player", "mode", mode)
	cfg.set_value("player", "holidays", holidays)
	cfg.save(SETTINGS)


# --- the chip and picker ---------------------------------------------------

func _chip(parent: Node, text: String, tip: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(40, 40)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## Down the right edge, or in a line beside the size button on a short screen.
func _place() -> void:
	var tight := ScreenSize.short(get_viewport().get_visible_rect().size.y)
	chips.vertical = not tight
	row.offset_top = 164.0 if not tight else (122.0 if in_game else 58.0)
	row.offset_right = -50.0 if tight and not in_game else -4.0


## A fair game has a taller header than the garden, so the chips move below it.
func enter_game(on: bool) -> void:
	in_game = on
	if row != null:
		_place()


func _build() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 11
	add_child(layer)
	row = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(row)
	picker = PanelContainer.new()
	picker.visible = false
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.14, 0.13, 0.18)
	back.set_corner_radius_all(10)
	back.set_content_margin_all(10)
	picker.add_theme_stylebox_override("panel", back)
	row.add_child(picker)
	chips = BoxContainer.new()
	chips.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(chips)
	get_viewport().size_changed.connect(_place)
	_place()
	flip_btn = _chip(chips, "A", "Flip between looks A and B", flip)
	_chip(chips, "...", "Choose the themes", func(): picker.visible = not picker.visible)
	var box := VBoxContainer.new()
	picker.add_child(box)
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	for side in sides:
		var b := _chip(tabs, "Look " + side.to_upper(), "", use.bind(side))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side_btns[side] = b
	for scope in Themes.SCOPES:
		var line := HBoxContainer.new()
		box.add_child(line)
		var label := Label.new()
		label.text = scope.capitalize()
		label.custom_minimum_size.x = 100
		line.add_child(label)
		var menu := OptionButton.new()
		menu.custom_minimum_size = Vector2(140, 40)
		menu.focus_mode = Control.FOCUS_NONE
		for id in Themes.THEMES:
			menu.add_item(Themes.THEMES[id]["name"])
		menu.item_selected.connect(func(i: int): pick(scope, Themes.THEMES.keys()[i]))
		line.add_child(menu)
		menus[scope] = menu
	# Start from the same look on both sides, then change the one thing to test.
	_chip(box, "Copy the other look here", "", func():
		sides[active] = sides["b" if active == "a" else "a"].duplicate()
		use(active))
	_show(active)
