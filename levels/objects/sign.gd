@tool
extends Area2D
## Tutorial sign: shows a translated hint above it while the player is near.

const UiFont = preload("res://ui/ui_font.gd")

@export var text_key: String = "SIGN_MOVE"
@export var font_size: int = 8

var _showing: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(64.0, 48.0)
	shape.shape = rect
	shape.position = Vector2(0.0, -24.0)
	add_child(shape)
	if not Engine.is_editor_hint():
		body_entered.connect(func(b: Node2D) -> void: _set_showing(b, true))
		body_exited.connect(func(b: Node2D) -> void: _set_showing(b, false))


func _set_showing(body: Node2D, value: bool) -> void:
	if body.is_in_group("player"):
		_showing = value
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-1.0, -12.0, 2.0, 12.0), Color("736c65"))
	draw_rect(Rect2(-6.0, -16.0, 12.0, 6.0), Color("b9b0a1"))
	if not (_showing or Engine.is_editor_hint()):
		return
	var font: Font = UiFont.get_font()
	var text: String = tr(text_key)
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := Vector2(-w * 0.5, -24.0)
	draw_rect(Rect2(pos.x - 3.0, pos.y - 8.0, w + 6.0, 11.0), Color(0.05, 0.05, 0.07, 0.8))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("ddd5c4"))
