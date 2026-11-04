@tool
extends "res://levels/objects/sized_area.gd"
## End of the level: a breach in the wall with a lamp. While the player stands in it, a prompt
## shows; pressing interact (E) locks the player and announces completion.

const UiFont = preload("res://ui/ui_font.gd")

## Drawn bottom-right aligned in the trigger area, so it can sit against the level's end wall.
@export var sprite: Texture2D = preload("res://art/sprites/level_exit.png"):
	set(value):
		sprite = value
		queue_redraw()
@export var prompt_key: String = "EXIT_PROMPT"
## Invisible wall on physics layer 9 ("enemy_barrier") in front of the exit art:
## enemies turn back at it, the player walks through.
@export var enemy_barrier_height: float = 96.0
@export var enemy_barrier_gap: float = 4.0

var _done: bool = false
var _player: Node2D = null


func _ready() -> void:
	super()
	collision_layer = 0
	collision_mask = 2
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)
		_add_enemy_barrier()


func _add_enemy_barrier() -> void:
	var art_width: float = float(sprite.get_width()) if sprite else size.x
	var barrier := StaticBody2D.new()
	barrier.collision_layer = 256
	barrier.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(4.0, enemy_barrier_height)
	shape.shape = rect
	barrier.add_child(shape)
	barrier.position = Vector2(size.x - art_width - enemy_barrier_gap - 2.0, size.y - enemy_barrier_height * 0.5)
	add_child(barrier)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("lock_controls"):
		_player = body
		queue_redraw()


func _on_body_exited(body: Node2D) -> void:
	if body == _player:
		_player = null
		queue_redraw()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or _done or _player == null:
		return
	if Input.is_action_just_pressed("interact"):
		_done = true
		_player.lock_controls()
		queue_redraw()
		EventBus.level_completed.emit(owner.get("level_id"))


func _draw() -> void:
	super()
	if sprite:
		draw_texture(sprite, Vector2(size.x - sprite.get_width(), size.y - sprite.get_height()))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.78, 0.94, 0.35, 0.8), false, 1.0)
	if _player != null and not _done:
		_draw_prompt()


func _draw_prompt() -> void:
	var font: Font = UiFont.get_font()
	var text: String = "E  " + tr(prompt_key)
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var art_height: float = float(sprite.get_height()) if sprite else size.y
	var top: float = size.y - art_height - 6.0
	# Centred over the exit, but never past its right edge (exits sit at the end of the screen).
	var pos := Vector2(roundf(minf(size.x * 0.5 - w * 0.5, size.x - w - 6.0)), top)
	draw_rect(Rect2(pos.x - 3.0, pos.y - 7.0, w + 6.0, 10.0), Color(0.05, 0.05, 0.07, 0.85))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("e8b96e"))
