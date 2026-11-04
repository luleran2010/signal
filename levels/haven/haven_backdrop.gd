@tool
extends Node2D
## Haven's inner wall: a band of the terrain texture behind the buildings, darker so the
## buildings and characters stand out. Sky and skyline come from the ParallaxBackdrop.

@export var width: float = 640.0
@export var wall_height: float = 56.0
@export var wall_texture: Texture2D = preload("res://art/tiles/tile_level01_fill.png"):
	set(value):
		wall_texture = value
		queue_redraw()
@export var wall_tint: Color = Color(0.55, 0.53, 0.52):
	set(value):
		wall_tint = value
		queue_redraw()


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _draw() -> void:
	var r := Rect2(-64.0, -wall_height, width + 128.0, wall_height)
	draw_texture_rect(wall_texture, r, true, wall_tint)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2.0), Color("2c2a2f"))
	draw_rect(Rect2(r.position.x, r.position.y - 1.0, r.size.x, 1.0), Color("736c65"))
