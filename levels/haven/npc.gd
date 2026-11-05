@tool
extends "res://levels/objects/interactable.gd"
## A Haven resident. Talking shows a line that changes as more levels are cleared.
## Lines are translation keys: <line_prefix>_0, <line_prefix>_1, ...

const UiFontNpc = preload("res://ui/ui_font.gd")

@export var line_prefix: String = "NPC_MEDIC"
@export var line_count: int = 2
## Resident sprite (an "idle" animation). Without one, a grey-box figure in body_color is drawn.
@export var sprite_frames: SpriteFrames:
	set(value):
		sprite_frames = value
		_update_sprite()
@export var body_color: Color = Color("8a6f55"):
	set(value):
		body_color = value
		queue_redraw()
@export var facing: int = 1:
	set(value):
		facing = value
		_update_sprite()
@export var bubble_time: float = 4.0
@export var bubble_width: float = 150.0

var _line: String = ""
var _bubble_timer: float = 0.0


func _ready() -> void:
	super()
	_update_sprite()
	if not Engine.is_editor_hint():
		interacted.connect(func(_a: StringName) -> void: talk())


func _update_sprite() -> void:
	if not is_inside_tree():
		return
	var sprite: AnimatedSprite2D = get_node_or_null("Sprite") as AnimatedSprite2D
	if sprite == null:
		return
	sprite.sprite_frames = sprite_frames
	sprite.visible = sprite_frames != null
	sprite.flip_h = facing < 0
	if sprite_frames and sprite_frames.has_animation(&"idle"):
		sprite.play(&"idle")
		# Start residents on different frames so they don't breathe in step.
		sprite.frame = int(absf(global_position.x)) % sprite_frames.get_frame_count(&"idle")
	queue_redraw()


func talk() -> void:
	var index: int = mini(GameState.cleared_levels.size(), line_count - 1)
	_line = tr("%s_%d" % [line_prefix, index])
	_bubble_timer = bubble_time
	queue_redraw()
	AudioManager.play_burst(&"npc_talk", global_position, 4, 0.08)


func _process(delta: float) -> void:
	super(delta)
	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0:
			queue_redraw()


func _draw() -> void:
	if sprite_frames == null:
		_draw_grey_box()
	if _bubble_timer > 0.0 and _line != "":
		_draw_bubble()
	else:
		super()


func _draw_grey_box() -> void:
	draw_rect(Rect2(-4.0, -10.0, 3.0, 10.0), Color("3a3532"))
	draw_rect(Rect2(1.0, -10.0, 3.0, 10.0), Color("3a3532"))
	draw_rect(Rect2(-5.0, -24.0, 10.0, 15.0), body_color)
	draw_rect(Rect2(-3.0, -30.0, 7.0, 6.0), Color("c9a27e"))
	draw_rect(Rect2(1.0 if facing > 0 else -2.0, -28.0, 1.0, 1.0), Color("1d1b1f"))


func _draw_bubble() -> void:
	var font: Font = UiFontNpc.get_font()
	var text_size: Vector2 = font.get_multiline_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, bubble_width, 8)
	var r := Rect2(roundf(-text_size.x * 0.5) - 3.0, -40.0 - text_size.y, text_size.x + 6.0, text_size.y + 4.0)
	draw_rect(r, Color(0.05, 0.05, 0.07, 0.9))
	draw_rect(r, Color("958d82"), false, 1.0)
	draw_multiline_string(font, r.position + Vector2(3.0, 8.0), _line, HORIZONTAL_ALIGNMENT_LEFT, bubble_width, 8, -1, Color("ddd5c4"))
