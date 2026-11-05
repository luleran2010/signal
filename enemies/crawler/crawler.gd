extends "res://enemies/enemy.gd"
## Ceiling crawler: clings to the ceiling until the player passes underneath, sheds a trickle of
## dust as a warning, then drops. Once down it hunts like any ground enemy.
## Place it with its origin on the ceiling's underside; it hangs from there.

enum Mode { HANG, TELL, DROP, GROUND }

const DUST := Color("958d82")
const DUST_DARK := Color("57524f")

@export_group("Ambush")
## Drops when the player is within this horizontal distance below it...
@export var trigger_width: float = 28.0
## ...and no more than this far below.
@export var trigger_depth: float = 140.0
@export var tell_time: float = 0.45
## Height of the hanging body. Place the crawler with its origin on the ceiling's underside;
## it moves down by this much so its body (and hurtbox) hangs below the ceiling.
@export var hang_height: float = 14.0

var mode: Mode = Mode.HANG
var _tell: float = 0.0
var _dust_time: float = 0.0


func _ready() -> void:
	super()
	position.y += hang_height
	visual.scale.y = -1.0  # upside down on the ceiling
	visual.position.y = -hang_height


func _physics_process(delta: float) -> void:
	if mode == Mode.HANG or mode == Mode.TELL:
		_hang(delta)
		return
	if mode == Mode.DROP:
		# Falls straight down (no walking in mid-air), so it lands right under where it hung.
		velocity.x = 0.0
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
		move_and_slide()
		_animate()
		if is_on_floor():
			mode = Mode.GROUND
			_turn_toward_player()
		return
	super(delta)


func _hang(delta: float) -> void:
	velocity = Vector2.ZERO
	_dust_time += delta
	queue_redraw()
	if mode == Mode.TELL:
		_tell -= delta
		visual.position.x = 1.0 if int(_tell * 30.0) % 2 == 0 else 0.0  # shiver
		if _tell <= 0.0:
			_drop()
		return
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var d: Vector2 = player.global_position - global_position
	if absf(d.x) <= trigger_width and d.y > 0.0 and d.y <= trigger_depth:
		mode = Mode.TELL
		_tell = tell_time


func _drop() -> void:
	mode = Mode.DROP
	AudioManager.play_at(&"crawler_skitter", global_position)
	visual.scale.y = 1.0
	visual.position = Vector2.ZERO
	velocity = Vector2(0.0, 40.0)
	queue_redraw()


## Landed in glowing water (radiation zone): it dies.
func fall_into_radiation() -> void:
	if mode == Mode.DROP or mode == Mode.GROUND:
		health.take_damage(health.current)


## Shot or struck while hanging: lets go at once.
func _on_hit(hitbox: Area2D) -> void:
	if mode == Mode.HANG or mode == Mode.TELL:
		_drop()
	super(hitbox)


func _turn_toward_player() -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player:
		direction = 1 if player.global_position.x > global_position.x else -1


func _animate() -> void:
	if sprite == null:
		return
	var anim: StringName = &"walk"
	if mode == Mode.HANG or mode == Mode.TELL:
		anim = &"hang"
	elif mode == Mode.DROP:
		anim = &"drop"
	if sprite.animation != anim:
		sprite.play(anim)
	if anim == &"walk":
		super()
	else:
		sprite.speed_scale = 1.0


## A thin trickle of dust under a hanging crawler; heavy while it is about to drop.
func _draw() -> void:
	if mode != Mode.HANG and mode != Mode.TELL:
		return
	var heavy: bool = mode == Mode.TELL
	var count: int = 5 if heavy else 1
	for i in count:
		var fall: float = fmod(_dust_time * (60.0 if heavy else 25.0) + i * 17.0, 70.0 if heavy else 40.0)
		var x: float = float((i * 5) % 9 - 4) if heavy else 0.0
		draw_rect(Rect2(x, 2.0 + roundf(fall), 1.0, 1.0), DUST if i % 2 == 0 else DUST_DARK)
