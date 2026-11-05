extends "res://enemies/enemy.gd"
## Spitter: keeps its distance and lobs acid in an arc at the player. The acid adds radiation
## and leaves a short-lived puddle. Weak up close: close the gap and use melee.

const SPIT_SCENE: PackedScene = preload("res://enemies/spitter/acid_spit.tscn")

@export_group("Spit")
## Backs away when the player is closer than this.
@export var keep_away: float = 56.0
@export var spit_interval: Vector2 = Vector2(1.6, 2.4)
## Seconds of the spit animation before the acid leaves the mouth.
@export var spit_windup: float = 0.35
## Flight time of the arc is this many seconds per pixel of horizontal distance (clamped).
@export var flight_per_px: float = 0.008
@export var flight_time_range: Vector2 = Vector2(0.45, 1.0)
@export var mouth_offset: Vector2 = Vector2(8.0, -18.0)

var _spit_cd: float = 1.0
var _windup: float = 0.0


func _move(delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null or not _can_see(player):
		_windup = 0.0
		super(delta)
		return
	_was_chasing = true
	direction = 1 if player.global_position.x > global_position.x else -1
	var dist: float = absf(player.global_position.x - global_position.x)
	velocity.x = 0.0
	if dist < keep_away and _windup <= 0.0:
		direction = -direction  # back off
		_update_rays()
		var blocked: bool = wall_ray.is_colliding() or (is_on_floor() and not ledge_ray.is_colliding())
		if not blocked:
			velocity.x = direction * move_speed * _patrol_factor
		direction = -direction  # keep facing the player
	_spit_cd -= delta
	if _windup > 0.0:
		_windup -= delta
		if _windup <= 0.0:
			_spit(player)
	elif _spit_cd <= 0.0:
		_windup = spit_windup
		_spit_cd = randf_range(spit_interval.x, spit_interval.y) + spit_windup


func _spit(player: Node2D) -> void:
	var start: Vector2 = global_position + Vector2(mouth_offset.x * direction, mouth_offset.y)
	var target: Vector2 = player.global_position + Vector2(0.0, -8.0)
	var d: Vector2 = target - start
	var spit: Node2D = SPIT_SCENE.instantiate()
	var g: float = spit.get("fall_gravity")
	var t: float = clampf(absf(d.x) * flight_per_px, flight_time_range.x, flight_time_range.y)
	spit.set("velocity", Vector2(d.x / t, (d.y - 0.5 * g * t * t) / t))
	spit.global_position = start
	get_parent().add_child(spit)
	AudioManager.play_at(&"spitter_spit", start)


func _on_hit(hitbox: Area2D) -> void:
	_windup = 0.0  # a hit interrupts the spit
	super(hitbox)


func _animate() -> void:
	if sprite == null:
		return
	var anim: StringName = &"spit" if _windup > 0.0 else &"walk"
	if sprite.animation != anim:
		sprite.play(anim)
	if anim == &"walk":
		super()
	else:
		sprite.speed_scale = 1.0
