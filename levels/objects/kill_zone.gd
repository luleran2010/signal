@tool
extends "res://levels/objects/sized_area.gd"
## Pit / fall-out area: damages the player and sends them back to the last checkpoint.


func _ready() -> void:
	super()
	collision_layer = 0
	collision_mask = 2
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("fall_into_pit"):
		body.fall_into_pit.call_deferred()
