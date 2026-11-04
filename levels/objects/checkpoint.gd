@tool
extends Area2D
## Checkpoint flag: touching it sets the player's respawn point.

var active: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12.0, 32.0)
	shape.shape = rect
	shape.position = Vector2(0.0, -16.0)
	add_child(shape)
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if active or not body.has_method("set_checkpoint"):
		return
	active = true
	body.set_checkpoint(global_position)
	EventBus.checkpoint_reached.emit(StringName(name))
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-1.0, -28.0, 2.0, 28.0), Color("958d82"))
	var flag: Color = Color("c8f05a") if active else Color("8c2421")
	draw_rect(Rect2(1.0, -28.0, 9.0, 6.0), flag)
