@tool
extends "res://levels/objects/sized_area.gd"
## Hazard: adds radiation every second the player stands inside.
## Enemies that can't survive it (they have a `fall_into_radiation()` method, e.g. the crawler)
## die when they land in it; other enemies ignore it.
## Drawn as glowing sludge with a rippling surface (falls back to `fill` without a texture).

const SURFACE := Color("c8f05a")
const SURFACE_DIM := Color("7fb52a")

@export var radiation_per_second: float = 30.0
@export var texture: Texture2D = preload("res://art/tiles/tile_sludge.png"):
	set(value):
		texture = value
		queue_redraw()
@export var ripple_speed: float = 2.5

var _time: float = 0.0


func _ready() -> void:
	super()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	collision_layer = 64
	collision_mask = 2 | 4  # player and enemies


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	queue_redraw()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	for body in get_overlapping_bodies():
		if body.has_method("add_radiation"):
			body.add_radiation(radiation_per_second * delta)
		elif body.has_method("fall_into_radiation"):
			body.fall_into_radiation()


func _draw() -> void:
	if texture == null:
		super()
		return
	draw_texture_rect(texture, Rect2(Vector2.ZERO, size), true)
	# Surface line: bright pixels drifting along, so the pool reads as liquid and dangerous.
	draw_rect(Rect2(0.0, 0.0, size.x, 1.0), SURFACE_DIM)
	var phase: int = int(_time * ripple_speed * 4.0)
	for x in range(0, int(size.x)):
		if (x + phase) % 7 == 0 or (x * 3 - phase) % 11 == 0:
			draw_rect(Rect2(float(x), 0.0, 1.0, 1.0), SURFACE)
	# A rising bubble now and then.
	var bx: float = fmod(37.0 + _time * 13.0, maxf(size.x - 2.0, 1.0))
	var by: float = size.y - fmod(_time * 9.0, size.y)
	draw_rect(Rect2(roundf(bx), roundf(by), 1.0, 1.0), SURFACE)
