@tool
extends Area2D
## Something the player can use with the interact key (E). Shows a prompt while the player is near.
## The owning scene connects to `interacted` and decides what happens.

signal interacted(action: StringName)

const UiFont = preload("res://ui/ui_font.gd")

@export var action: StringName = &""
@export var prompt_key: String = ""
## When 0 or more, the prompt text is a format string and this number is filled in ("Unlock (%d dev)").
@export var prompt_value: int = -1
@export var size: Vector2 = Vector2(24, 32):
	set(value):
		size = value
		_rebuild()
@export var prompt_offset: float = 6.0

var enabled: bool = true
var _player_near: bool = false
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_rebuild()
	if not Engine.is_editor_hint():
		body_entered.connect(func(b: Node2D) -> void: _set_near(b, true))
		body_exited.connect(func(b: Node2D) -> void: _set_near(b, false))


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = Vector2(0.0, -size.y * 0.5)
	queue_redraw()


func _set_near(body: Node2D, value: bool) -> void:
	if body.is_in_group("player"):
		_player_near = value
		queue_redraw()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if enabled and _player_near and Input.is_action_just_pressed("interact"):
		interacted.emit(action)


func is_player_near() -> bool:
	return _player_near


func _draw() -> void:
	if not ((_player_near and enabled) or Engine.is_editor_hint()) or prompt_key == "":
		return
	var font: Font = UiFont.get_font()
	var text: String = "E  " + (tr(prompt_key) % prompt_value if prompt_value >= 0 else tr(prompt_key))
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var pos := Vector2(roundf(-w * 0.5), -size.y - prompt_offset)
	draw_rect(Rect2(pos.x - 3.0, pos.y - 7.0, w + 6.0, 10.0), Color(0.05, 0.05, 0.07, 0.85))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("e8b96e"))
