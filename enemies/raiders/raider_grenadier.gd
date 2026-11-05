extends "res://enemies/enemy.gd"
## Kiln grenadier: holds high ground and lobs grenades in arcs at the player. Grenades land, blink
## and explode (the ring shows the blast). Counter: keep moving, shoot him, or climb up to him.

enum Mode { HUNT, WINDUP, THROW }


func _init() -> void:
	hit_sound = &"enemy_human_hit"
	death_sound = &"enemy_human_death"

const GRENADE_SCENE: PackedScene = preload("res://enemies/raiders/grenade.tscn")

@export_group("Grenades")
@export var throw_interval: Vector2 = Vector2(2.2, 3.0)
@export var windup_time: float = 0.45
@export var throw_time: float = 0.3
@export var hand_offset: Vector2 = Vector2(10.0, -30.0)
## Flight time is this many seconds per pixel of horizontal distance (clamped).
@export var flight_per_px: float = 0.007
@export var flight_time_range: Vector2 = Vector2(0.55, 1.1)
## Keeps to his post: wanders at most this far from where he started.
@export var post_range: float = 40.0

var mode: Mode = Mode.HUNT
var _timer: float = 0.0
var _throw_cd: float = 1.0
var _home_x: float = 0.0


func _ready() -> void:
	super()
	_home_x = global_position.x


func _move(delta: float) -> void:
	_timer -= delta
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	match mode:
		Mode.HUNT:
			if player == null or not _can_see(player):
				super(delta)
				if absf(global_position.x - _home_x) > post_range:
					direction = 1 if global_position.x < _home_x else -1
				return
			_was_chasing = true
			direction = 1 if player.global_position.x > global_position.x else -1
			velocity.x = 0.0
			_throw_cd -= delta
			if _throw_cd <= 0.0 and is_on_floor():
				_set_mode(Mode.WINDUP, windup_time)
		Mode.WINDUP:
			velocity.x = 0.0
			if _timer <= 0.0:
				if player:
					_throw(player)
				_set_mode(Mode.THROW, throw_time)
		Mode.THROW:
			velocity.x = 0.0
			if _timer <= 0.0:
				_throw_cd = randf_range(throw_interval.x, throw_interval.y)
				_set_mode(Mode.HUNT, 0.0)


func _throw(player: Node2D) -> void:
	var start: Vector2 = global_position + Vector2(hand_offset.x * direction, hand_offset.y)
	var target: Vector2 = player.global_position + Vector2(player.velocity.x * 0.3, -2.0)
	var d: Vector2 = target - start
	var g: Node2D = GRENADE_SCENE.instantiate()
	var grav: float = g.get("fall_gravity")
	var t: float = clampf(absf(d.x) * flight_per_px, flight_time_range.x, flight_time_range.y)
	g.set("velocity", Vector2(d.x / t, (d.y - 0.5 * grav * t * t) / t))
	g.global_position = start
	get_parent().add_child(g)
	AudioManager.play_at(&"melee_swing", start, 0.0, 0.2)


func _set_mode(m: Mode, time: float) -> void:
	mode = m
	_timer = time


func _on_hit(hitbox: Area2D) -> void:
	super(hitbox)
	if mode == Mode.WINDUP:
		_throw_cd = 0.8
		_set_mode(Mode.HUNT, 0.0)


func _animate() -> void:
	if sprite == null:
		return
	var anim: StringName = &"walk"
	match mode:
		Mode.WINDUP:
			anim = &"windup"
		Mode.THROW:
			anim = &"throw"
	if sprite.animation != anim:
		sprite.play(anim)
	if anim == &"walk":
		super()
	else:
		sprite.speed_scale = 1.0
