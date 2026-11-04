@tool
extends Area2D
## Checkpoint flag: touching it sets the player's respawn point. Red cloth until reached, then green.

const FLAG_OFF: Texture2D = preload("res://art/sprites/flag_off.png")
const FLAG_ON: Texture2D = preload("res://art/sprites/flag_on.png")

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
	var tex: Texture2D = FLAG_ON if active else FLAG_OFF
	draw_texture(tex, Vector2(-2.0, -float(tex.get_height())))
