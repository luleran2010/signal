extends "res://enemies/enemy.gd"
## Kiln shield raider: a riveted door shield blocks bullets and melee from the front. He turns
## slowly, so jumping over him and striking from behind works. Up close he bashes with the shield.

enum Mode { HUNT, WINDUP, BASH, RECOVER }


func _init() -> void:
	hit_sound = &"enemy_human_hit"
	death_sound = &"enemy_human_death"

const SPARK := Color("f0d29a")
const SPARK_HOT := Color("e8b96e")

@export_group("Shield")
## Seconds before he turns to face a player who got behind him.
@export var turn_delay: float = 0.7
## Hits landing this far in front of his centre (pixels) are blocked.
@export var block_margin: float = 1.0

@export_group("Bash")
@export var bash_range: float = 26.0
@export var windup_time: float = 0.45
@export var bash_time: float = 0.22
@export var bash_speed: float = 150.0
@export var recover_time: float = 0.6

var mode: Mode = Mode.HUNT
var _timer: float = 0.0
var _behind_time: float = 0.0
var _spark: float = 0.0
var _spark_y: float = -16.0

@onready var bash_box = $AttackPivot/AttackHitbox
@onready var bash_shape: CollisionShape2D = $AttackPivot/AttackHitbox/CollisionShape2D
@onready var attack_pivot: Node2D = $AttackPivot


func _move(delta: float) -> void:
	_timer -= delta
	if _spark > 0.0:
		_spark -= delta
		queue_redraw()
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	match mode:
		Mode.HUNT:
			if player == null or not _can_see(player):
				_behind_time = 0.0
				super(delta)
				return
			_was_chasing = true
			var side: int = 1 if player.global_position.x > global_position.x else -1
			if side != direction:
				_behind_time += delta
				velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
				if _behind_time >= turn_delay:
					direction = side
					_behind_time = 0.0
				return
			_behind_time = 0.0
			_update_rays()
			var blocked: bool = wall_ray.is_colliding() or (is_on_floor() and not ledge_ray.is_colliding())
			velocity.x = 0.0 if blocked else direction * chase_speed * _chase_factor
			var d: Vector2 = player.global_position - global_position
			if absf(d.x) <= bash_range and absf(d.y) <= 24.0 and is_on_floor():
				_set_mode(Mode.WINDUP, windup_time)
		Mode.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _timer <= 0.0:
				_set_mode(Mode.BASH, bash_time)
		Mode.BASH:
			_update_rays()
			var stop: bool = wall_ray.is_colliding() or (is_on_floor() and not ledge_ray.is_colliding())
			velocity.x = 0.0 if stop else direction * bash_speed
			if _timer <= 0.0:
				_set_mode(Mode.RECOVER, recover_time)
		Mode.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			if _timer <= 0.0:
				_set_mode(Mode.HUNT, 0.0)


func _set_mode(m: Mode, time: float) -> void:
	mode = m
	_timer = time
	attack_pivot.scale.x = direction
	if m == Mode.BASH:
		bash_box.reset_hits()
		AudioManager.play_at(&"melee_swing_heavy", global_position)
	bash_shape.set_deferred("disabled", m != Mode.BASH)


## True if a hit at `from` (global) lands on the shield side.
func is_blocked_from(from: Vector2) -> bool:
	return (from.x - global_position.x) * float(direction) > block_margin


func _on_hit(hitbox: Area2D) -> void:
	if is_blocked_from(hitbox.global_position):
		_refocus()
		_spark = 0.12
		AudioManager.play_at(&"raider_shield_block", hitbox.global_position)
		_spark_y = clampf(hitbox.global_position.y - global_position.y, -30.0, -6.0)
		queue_redraw()
		return
	super(hitbox)
	if mode == Mode.WINDUP:
		_set_mode(Mode.HUNT, 0.0)


func _animate() -> void:
	if sprite == null:
		return
	var anim: StringName = &"bash" if mode == Mode.WINDUP or mode == Mode.BASH else &"walk"
	if sprite.animation != anim:
		sprite.play(anim)
	if anim == &"walk":
		super()
	else:
		sprite.speed_scale = 1.0 if mode == Mode.BASH else 0.0


func _draw() -> void:
	if _spark <= 0.0:
		return
	var x: float = 11.0 * direction
	for p: Vector2 in [Vector2(0, 0), Vector2(2, -2), Vector2(3, 1), Vector2(1, 3), Vector2(4, -1)]:
		draw_rect(Rect2(Vector2(x + p.x * direction, _spark_y + p.y), Vector2(1, 1)), SPARK if p.x < 3 else SPARK_HOT)
