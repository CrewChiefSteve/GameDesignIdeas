class_name Painter
extends Control
## A Control that redraws every frame through a callable.

var paint := Callable()


func _init(p := Callable(), full := true) -> void:
	paint = p
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if full:
		set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if paint.is_valid():
		Art.use_ink()
		paint.call(self)
