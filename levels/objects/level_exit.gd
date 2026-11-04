@tool
extends "res://levels/objects/sized_area.gd"
## End of the level: a breach in the wall with a lamp. Locks the player and announces completion.

## Drawn bottom-right aligned in the trigger area, so it can sit against the level's end wall.
@export var sprite: Texture2D = preload("res://art/sprites/level_exit.png"):
	set(value):
		sprite = value
		queue_redraw()

var _done: bool = false


func _ready() -> void:
	super()
	collision_layer = 0
	collision_mask = 2
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _done or not body.has_method("lock_controls"):
		return
	_done = true
	body.lock_controls()
	EventBus.level_completed.emit(owner.get("level_id"))


func _draw() -> void:
	super()
	if sprite:
		draw_texture(sprite, Vector2(size.x - sprite.get_width(), size.y - sprite.get_height()))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.78, 0.94, 0.35, 0.8), false, 1.0)
