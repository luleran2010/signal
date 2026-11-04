@tool
extends Area2D
## Base for rectangular trigger areas sized in pixels (radiation zones, kill zones).
## The collision shape is built from `size`; subclasses react to bodies.

@export var size: Vector2 = Vector2(64, 32):
	set(value):
		size = value
		_rebuild()
@export var fill: Color = Color(0, 0, 0, 0):
	set(value):
		fill = value
		queue_redraw()

var _shape: CollisionShape2D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = size * 0.5
	queue_redraw()


func _draw() -> void:
	if fill.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), fill)
