class_name Prop
extends Node2D
## A y-sorted garden object, drawn by the world through a callable.

var id := ""
var paint := Callable()


func _init(prop_id: String, at: Vector2, p: Callable) -> void:
	id = prop_id
	position = at
	paint = p


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	Art.use_ink("overworld")
	paint.call(self, id)
