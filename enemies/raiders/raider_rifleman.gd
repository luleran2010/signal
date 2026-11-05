extends "res://enemies/enemy.gd"
## Kiln rifleman: keeps his distance and fires 3-round bursts. Before each burst a red laser sight
## tracks the player, then locks for a moment (the cue to dodge roll through or jump).
## A scout drone that has spotted the player "marks" him: riflemen nearby see further and aim faster.

enum Mode { HUNT, AIM, BURST, COOLDOWN }


func _init() -> void:
	hit_sound = &"enemy_human_hit"
	death_sound = &"enemy_human_death"

const BULLET_SCENE: PackedScene = preload("res://enemies/raiders/enemy_bullet.tscn")
const LASER := Color(0.82, 0.27, 0.18, 0.75)
const LASER_LOCKED := Color(0.94, 0.33, 0.2, 1.0)

@export_group("Rifle")
## Backs away when the player is closer than this.
@export var keep_away: float = 72.0
@export var aim_time: float = 0.9
## Last part of the aim: the laser stops tracking (dodge window).
@export var lock_time: float = 0.3
@export var burst_count: int = 3
@export var burst_gap: float = 0.1
@export var cooldown: Vector2 = Vector2(1.6, 2.4)
@export var muzzle_offset: Vector2 = Vector2(14.0, -23.0)
@export var laser_length: float = 260.0

@export_group("Marked")
## While marked by a drone: detection range multiplier and aim time multiplier.
@export var marked_range_scale: float = 1.6
@export var marked_aim_scale: float = 0.6

var mode: Mode = Mode.HUNT
var _timer: float = 0.0
var _shots_left: int = 0
var _aim_dir: Vector2 = Vector2.RIGHT
var _marked: float = 0.0
var _aim_total: float = 0.9


func _ready() -> void:
	super()
	add_to_group("riflemen")


## Called by scout drones that can see the player.
func mark(seconds: float) -> void:
	_marked = maxf(_marked, seconds)


func is_marked() -> bool:
	return _marked > 0.0


func _in_range(player: Node2D) -> bool:
	var d: Vector2 = player.global_position - global_position
	var s: float = marked_range_scale if is_marked() else 1.0
	return absf(d.x) <= detect_range * s and absf(d.y) <= detect_height * s


func _move(delta: float) -> void:
	_timer -= delta
	_marked -= delta
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var sees: bool = player != null and _can_see(player)
	match mode:
		Mode.HUNT:
			if not sees:
				super(delta)
				return
			_was_chasing = true
			_face(player)
			_keep_distance(player)
			if is_on_floor():
				_aim_total = aim_time * (marked_aim_scale if is_marked() else 1.0)
				_set_mode(Mode.AIM, _aim_total)
		Mode.AIM:
			velocity.x = 0.0
			if player and _timer > lock_time:
				_face(player)
				_aim_dir = (player.global_position + Vector2(0.0, -10.0) - _muzzle()).normalized()
				if signf(_aim_dir.x) != float(direction):
					_aim_dir.x = absf(_aim_dir.x) * direction
			if _timer <= 0.0:
				_shots_left = burst_count
				_set_mode(Mode.BURST, 0.0)
		Mode.BURST:
			velocity.x = 0.0
			if _timer <= 0.0:
				_fire()
				_shots_left -= 1
				_timer = burst_gap
				if _shots_left <= 0:
					_set_mode(Mode.COOLDOWN, randf_range(cooldown.x, cooldown.y))
		Mode.COOLDOWN:
			if sees:
				_face(player)
				_keep_distance(player)
			else:
				velocity.x = 0.0
			if _timer <= 0.0:
				_set_mode(Mode.HUNT, 0.0)
	queue_redraw()


func _face(player: Node2D) -> void:
	direction = 1 if player.global_position.x > global_position.x else -1


func _keep_distance(player: Node2D) -> void:
	velocity.x = 0.0
	if absf(player.global_position.x - global_position.x) < keep_away:
		direction = -direction
		_update_rays()
		var blocked: bool = wall_ray.is_colliding() or (is_on_floor() and not ledge_ray.is_colliding())
		if not blocked:
			velocity.x = direction * move_speed * _patrol_factor
		direction = -direction


func _muzzle() -> Vector2:
	return global_position + Vector2(muzzle_offset.x * direction, muzzle_offset.y)


func _fire() -> void:
	var b: Node2D = BULLET_SCENE.instantiate()
	b.set("direction", _aim_dir)
	b.global_position = _muzzle()
	get_parent().add_child(b)
	AudioManager.play_at(&"raider_rifle_shot", b.global_position)


func _set_mode(m: Mode, time: float) -> void:
	mode = m
	_timer = time
	queue_redraw()


func _on_hit(hitbox: Area2D) -> void:
	super(hitbox)
	if mode == Mode.AIM:
		_set_mode(Mode.COOLDOWN, 0.4)  # a hit spoils the aim


func _animate() -> void:
	if sprite == null:
		return
	var anim: StringName = &"walk"
	match mode:
		Mode.AIM:
			anim = &"aim"
		Mode.BURST:
			anim = &"shoot"
	if sprite.animation != anim or (anim == &"shoot" and not sprite.is_playing()):
		sprite.play(anim)
	if anim == &"walk":
		super()
	else:
		sprite.speed_scale = 1.0


func _draw() -> void:
	if mode != Mode.AIM:
		return
	var from: Vector2 = _muzzle() - global_position
	var to: Vector2 = from + _aim_dir * laser_length
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters2D.create(global_position + from, global_position + to, 1))
	if not hit.is_empty():
		to = hit["position"] - global_position
	var locked: bool = _timer <= lock_time
	draw_line(from, to, LASER_LOCKED if locked else LASER, 1.0)
	draw_rect(Rect2(to.round() - Vector2(1, 1), Vector2(2, 2)), LASER_LOCKED)
