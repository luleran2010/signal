extends "res://enemies/enemy.gd"
## Kiln raider grunt: chases and swings a scrap club after a short, readable wind-up.
## At low health he runs for cover (away from the player) for a few seconds, then comes back.
## Counter: combo and knockback; interrupt the wind-up with a hit.

enum Mode { HUNT, WINDUP, SWING, RECOVER, COVER }


func _init() -> void:
	hit_sound = &"enemy_human_hit"
	death_sound = &"enemy_human_death"

@export_group("Club")
## Starts the wind-up when the player is this close horizontally.
@export var swing_range: float = 20.0
@export var windup_time: float = 0.4
@export var swing_time: float = 0.16
@export var recover_time: float = 0.55

@export_group("Cover")
## Runs for cover once health is at or below this.
@export var cover_health: int = 1
@export var cover_time: float = 2.5
@export var cover_speed: float = 75.0

var mode: Mode = Mode.HUNT
var _timer: float = 0.0
var _took_cover: bool = false

@onready var attack = $AttackPivot/AttackHitbox
@onready var attack_shape: CollisionShape2D = $AttackPivot/AttackHitbox/CollisionShape2D
@onready var attack_pivot: Node2D = $AttackPivot


func _move(delta: float) -> void:
	_timer -= delta
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	match mode:
		Mode.HUNT:
			super(delta)
			if player and _can_see(player) and is_on_floor():
				var d: Vector2 = player.global_position - global_position
				if absf(d.x) <= swing_range and absf(d.y) <= 24.0:
					direction = 1 if d.x > 0.0 else -1
					_set_mode(Mode.WINDUP, windup_time)
		Mode.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _timer <= 0.0:
				_set_mode(Mode.SWING, swing_time)
		Mode.SWING:
			velocity.x = direction * 30.0
			if _timer <= 0.0:
				_set_mode(Mode.RECOVER, recover_time)
		Mode.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _timer <= 0.0:
				_set_mode(Mode.HUNT, 0.0)
		Mode.COVER:
			if player:
				direction = -1 if player.global_position.x > global_position.x else 1
			_update_rays()
			var blocked: bool = wall_ray.is_colliding() or (is_on_floor() and not ledge_ray.is_colliding())
			velocity.x = 0.0 if blocked else direction * cover_speed
			if _timer <= 0.0:
				_set_mode(Mode.HUNT, 0.0)


func _set_mode(m: Mode, time: float) -> void:
	mode = m
	_timer = time
	attack_pivot.scale.x = direction
	if m == Mode.SWING:
		attack.reset_hits()
		AudioManager.play_at(&"melee_swing", global_position, 0.0, -0.15)
	attack_shape.set_deferred("disabled", m != Mode.SWING)


func _on_hit(hitbox: Area2D) -> void:
	super(hitbox)
	if mode == Mode.WINDUP or mode == Mode.SWING:
		_set_mode(Mode.HUNT, 0.0)  # a hit breaks the swing
	if not _took_cover and health.is_alive() and health.current <= cover_health:
		_took_cover = true
		_set_mode(Mode.COVER, cover_time)


func _animate() -> void:
	if sprite == null:
		return
	var anim: StringName = &"walk"
	match mode:
		Mode.WINDUP:
			anim = &"windup"
		Mode.SWING, Mode.RECOVER:
			anim = &"swing"
		Mode.COVER:
			anim = &"cower"
	if sprite.animation != anim:
		sprite.play(anim)
	if anim == &"walk" or anim == &"cower":
		super()
	else:
		sprite.speed_scale = 1.0
