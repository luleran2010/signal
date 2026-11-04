@tool
extends "res://levels/objects/sized_area.gd"
## End of the level: locks the player and announces completion.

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
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.78, 0.94, 0.35, 0.8), false, 1.0)
