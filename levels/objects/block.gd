@tool
extends StaticBody2D
## Grey-box terrain block sized in 16 px tiles. One-way blocks can be jumped through from below.

const TILE: int = 16

@export var size_tiles: Vector2i = Vector2i(4, 1):
	set(value):
		size_tiles = value
		_rebuild()
@export var one_way: bool = false:
	set(value):
		one_way = value
		_rebuild()
@export var color: Color = Color("57524f"):
	set(value):
		color = value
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
	var px := Vector2(size_tiles * TILE)
	var rect := RectangleShape2D.new()
	if one_way:
		rect.size = Vector2(px.x, 4.0)
		_shape.position = Vector2(px.x * 0.5, 2.0)
	else:
		rect.size = px
		_shape.position = px * 0.5
	_shape.shape = rect
	_shape.one_way_collision = one_way
	collision_layer = 128 if one_way else 1
	collision_mask = 0
	queue_redraw()


func _draw() -> void:
	var px := Vector2(size_tiles * TILE)
	if one_way:
		draw_rect(Rect2(0.0, 0.0, px.x, 4.0), color.lightened(0.2))
		return
	draw_rect(Rect2(Vector2.ZERO, px), color)
	var line: Color = color.darkened(0.25)
	for x in range(1, size_tiles.x):
		draw_line(Vector2(x * TILE, 0.0), Vector2(x * TILE, px.y), line)
	for y in range(1, size_tiles.y):
		draw_line(Vector2(0.0, y * TILE), Vector2(px.x, y * TILE), line)
	draw_rect(Rect2(0.0, 0.0, px.x, 2.0), color.lightened(0.3))
