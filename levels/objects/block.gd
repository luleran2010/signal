@tool
extends StaticBody2D
## Terrain block sized in 16 px tiles, drawn with a TerrainStyle (textures) or a flat colour.
## One-way blocks can be jumped through from below.

const TILE: int = 16
const DEFAULT_STYLE: Resource = preload("res://data/terrain/level01.tres")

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
## Textures to draw with; empty uses the default style. Turn off use_style for grey-box drawing.
@export var style: Resource:
	set(value):
		style = value
		queue_redraw()
@export var use_style: bool = true:
	set(value):
		use_style = value
		queue_redraw()
## Draw the top crust (turn off for blocks whose top is hidden, e.g. under another block).
@export var draw_top: bool = true:
	set(value):
		draw_top = value
		queue_redraw()

var _shape: CollisionShape2D


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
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
	var st: Resource = (style if style else DEFAULT_STYLE) if use_style else null
	if st:
		_draw_styled(st)
	else:
		_draw_flat()


func _draw_styled(st: Resource) -> void:
	var px := Vector2(size_tiles * TILE)
	if one_way:
		draw_texture_rect(st.platform, Rect2(0.0, 0.0, px.x, st.platform_height), true)
		return
	draw_texture_rect(st.fill, Rect2(Vector2.ZERO, px), true)
	if draw_top:
		draw_texture_rect(st.top, Rect2(0.0, 0.0, px.x, float(st.top.get_height())), true)
	draw_rect(Rect2(0.0, 0.0, 1.0, px.y), st.edge_color)
	draw_rect(Rect2(px.x - 1.0, 0.0, 1.0, px.y), st.edge_color)


func _draw_flat() -> void:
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
