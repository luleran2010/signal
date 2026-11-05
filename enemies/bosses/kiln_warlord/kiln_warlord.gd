extends "res://enemies/enemy.gd"
## Kiln Warlord, the final boss, fought on top of Relay 7. Three phases by health:
## 1. Duel: closes in and swings a cleaver after a wind-up; at range, a rifle burst with a laser sight.
## 2. Wrecking: adds a leap onto the player; the landing sends a shockwave along the floor (jump it)
##    and brings down the crumbling platforms around him.
## 3. At the transmitter: falls back to guard it (the arena's first marker), lobs grenades and fires
##    bursts, and swings at anyone who gets close. Faster.
## Each phase change starts with a roar (he can't be hurt during it).

enum Mode { IDLE, WALK, WINDUP, SWING, RECOVER, AIM, BURST, CROUCH, LEAP, LAND, ROAR, GUARD, THROW }


func _init() -> void:
	hit_sound = &"enemy_human_hit"
	death_sound = &"boss_kiln_warlord_roar"

const BULLET_SCENE: PackedScene = preload("res://enemies/raiders/enemy_bullet.tscn")
const GRENADE_SCENE: PackedScene = preload("res://enemies/raiders/grenade.tscn")

@export var boss_id: StringName = &"kiln_warlord"
@export var name_key: String = "BOSS_KILN_WARLORD"

@export_group("Phases")
## Health shares where phase 2 and phase 3 begin.
@export var phase_at: Vector2 = Vector2(0.66, 0.33)
@export var roar_time: float = 1.2
@export var phase3_speed_scale: float = 1.3

@export_group("Cleaver")
@export var swing_range: float = 34.0
@export var windup_time: float = 0.45
@export var swing_time: float = 0.2
@export var recover_time: float = 0.6

@export_group("Rifle")
@export var aim_time: float = 0.8
@export var lock_time: float = 0.3
@export var burst_count: int = 3
@export var burst_gap: float = 0.12
@export var muzzle_offset: Vector2 = Vector2(18.0, -31.0)

@export_group("Leap")
@export var crouch_time: float = 0.5
@export var leap_time: float = 0.8
@export var land_time: float = 0.7
## The landing shockwave runs this far each side along the floor.
@export var shock_reach: float = 72.0
## Crumbling platforms within this distance of the landing come down.
@export var wreck_radius: float = 110.0

@export_group("Guard")
@export var throw_interval: float = 1.6
@export var hand_offset: Vector2 = Vector2(4.0, -40.0)

var mode: Mode = Mode.IDLE
var phase: int = 1
var _timer: float = 0.0
var _cycle: int = 0
var _shots: int = 0
var _aim_dir: Vector2 = Vector2.RIGHT
var _post_x: float = 0.0
var _time: float = 0.0
var _shock_t: float = -1.0

@onready var swing_box = $AttackPivot/AttackHitbox
@onready var swing_shape: CollisionShape2D = $AttackPivot/AttackHitbox/CollisionShape2D
@onready var attack_pivot: Node2D = $AttackPivot
## Floor-level hitbox for the landing shockwave (sized to shock_reach in the scene).
@onready var shock = $Shockwave
@onready var shock_shape: CollisionShape2D = $Shockwave/CollisionShape2D
## Draws the laser sight, the shockwave dust and the roar (warlord_fx.gd).
@onready var fx: Node2D = $FX


func _ready() -> void:
	super()
	_post_x = global_position.x
	health.changed.connect(_on_health_changed)
	(shock_shape.shape as RectangleShape2D).size = Vector2(shock_reach * 2.0, 8.0)


## `markers`: the arena's Marker2D children; the first is his post at the transmitter for phase 3.
func activate(markers: Array[Vector2]) -> void:
	if not markers.is_empty():
		_post_x = markers[0].x
	EventBus.boss_started.emit(boss_id, name_key, health.max_health)
	AudioManager.play_at(&"boss_kiln_warlord_roar", global_position)
	_set_mode(Mode.ROAR, roar_time)


func _on_health_changed(c: int, m: int) -> void:
	EventBus.boss_health_changed.emit(boss_id, c, m)
	var want: int = 1
	if float(c) <= float(m) * phase_at.y:
		want = 3
	elif float(c) <= float(m) * phase_at.x:
		want = 2
	if want > phase and c > 0:
		phase = want
		_set_mode(Mode.ROAR, roar_time)


func _physics_process(delta: float) -> void:
	_timer -= delta
	_time += delta
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var s: float = phase3_speed_scale if phase == 3 else 1.0
	match mode:
		Mode.IDLE:
			velocity.x = 0.0
		Mode.ROAR:
			velocity.x = 0.0
			if _timer <= 0.0:
				_set_mode(Mode.GUARD if phase == 3 else Mode.WALK, 1.0)
		Mode.WALK:
			_walk(player, s)
		Mode.GUARD:
			_guard(player, s)
		Mode.WINDUP:
			velocity.x = 0.0
			if _timer <= 0.0:
				_set_mode(Mode.SWING, swing_time)
		Mode.SWING:
			velocity.x = direction * 40.0
			if _timer <= 0.0:
				_set_mode(Mode.RECOVER, recover_time / s)
		Mode.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _timer <= 0.0:
				_set_mode(Mode.GUARD if phase == 3 else Mode.WALK, 1.0)
		Mode.AIM:
			velocity.x = 0.0
			if player and _timer > lock_time:
				_face(player)
				_aim_dir = (player.global_position + Vector2(0.0, -10.0) - _muzzle()).normalized()
				if signf(_aim_dir.x) != float(direction):
					_aim_dir.x = absf(_aim_dir.x) * direction
			if _timer <= 0.0:
				_shots = burst_count
				_set_mode(Mode.BURST, 0.0)
		Mode.BURST:
			velocity.x = 0.0
			if _timer <= 0.0:
				_fire()
				_shots -= 1
				_timer = burst_gap
				if _shots <= 0:
					_set_mode(Mode.RECOVER, recover_time)
		Mode.CROUCH:
			velocity.x = 0.0
			if _timer <= 0.0:
				_leap(player)
		Mode.LEAP:
			if is_on_floor() and _timer <= leap_time - 0.15:
				_land()
		Mode.LAND:
			velocity.x = 0.0
			if _timer <= 0.0:
				_set_mode(Mode.WALK, 1.0)
		Mode.THROW:
			velocity.x = 0.0
			if _timer <= 0.0:
				if player:
					_throw(player)
				_set_mode(Mode.GUARD, throw_interval / s)
	move_and_slide()
	if _shock_t >= 0.0:
		_shock_t -= delta
		if _shock_t < 0.0:
			shock_shape.set_deferred("disabled", true)
	visual.scale.x = direction
	attack_pivot.scale.x = direction
	_animate()
	fx.queue_redraw()


## Phases 1 and 2: close in; swing up close, shoot at range, and in phase 2 leap every few moves.
func _walk(player: Node2D, s: float) -> void:
	if player == null:
		velocity.x = 0.0
		return
	_face(player)
	var dist: float = absf(player.global_position.x - global_position.x)
	velocity.x = 0.0 if dist < swing_range * 0.7 else direction * chase_speed * s
	_stop_at_edges()
	if dist <= swing_range and absf(player.global_position.y - global_position.y) < 30.0:
		_set_mode(Mode.WINDUP, windup_time / s)
	elif _timer <= 0.0:
		_cycle += 1
		if phase == 2 and _cycle % 2 == 0:
			_set_mode(Mode.CROUCH, crouch_time)
		elif dist > 80.0:
			_set_mode(Mode.AIM, aim_time)
		else:
			_timer = 1.0


## Phase 3: hold the transmitter; grenades and bursts, the cleaver for anyone close.
func _guard(player: Node2D, s: float) -> void:
	var to_post: float = _post_x - global_position.x
	if absf(to_post) > 6.0:
		direction = 1 if to_post > 0.0 else -1
		velocity.x = direction * chase_speed * s
		_stop_at_edges()
		return
	velocity.x = 0.0
	if player == null:
		return
	_face(player)
	var dist: float = absf(player.global_position.x - global_position.x)
	if dist <= swing_range and absf(player.global_position.y - global_position.y) < 30.0:
		_set_mode(Mode.WINDUP, windup_time / s)
	elif _timer <= 0.0:
		_cycle += 1
		_set_mode(Mode.THROW if _cycle % 2 == 0 else Mode.AIM, 0.4 if _cycle % 2 == 0 else aim_time / s)


func _face(player: Node2D) -> void:
	direction = 1 if player.global_position.x > global_position.x else -1


func _stop_at_edges() -> void:
	_update_rays()
	if wall_ray.is_colliding() or (is_on_floor() and not ledge_ray.is_colliding()):
		velocity.x = 0.0


func _leap(player: Node2D) -> void:
	var target_x: float = player.global_position.x if player else global_position.x
	velocity.x = (target_x - global_position.x) / leap_time
	velocity.y = -gravity * leap_time * 0.5
	if velocity.x != 0.0:
		direction = 1 if velocity.x > 0.0 else -1
	_set_mode(Mode.LEAP, leap_time)


## Landing: a shockwave along the floor (jump it) and the nearby crumbling platforms come down.
func _land() -> void:
	velocity.x = 0.0
	_set_mode(Mode.LAND, land_time)
	shock.reset_hits()
	shock_shape.set_deferred("disabled", false)
	_shock_t = 0.15
	for n in get_tree().get_nodes_in_group("crumbles"):
		if n is Node2D and (n as Node2D).global_position.distance_to(global_position) <= wreck_radius:
			n.collapse()


func _muzzle() -> Vector2:
	return global_position + Vector2(muzzle_offset.x * direction, muzzle_offset.y)


func _fire() -> void:
	var b: Node2D = BULLET_SCENE.instantiate()
	b.set("direction", _aim_dir)
	b.global_position = _muzzle()
	get_parent().add_child(b)
	AudioManager.play_at(&"raider_rifle_shot", b.global_position)


func _throw(player: Node2D) -> void:
	var start: Vector2 = global_position + Vector2(hand_offset.x * direction, hand_offset.y)
	var d: Vector2 = player.global_position + Vector2(0.0, -2.0) - start
	var g: Node2D = GRENADE_SCENE.instantiate()
	var grav: float = g.get("fall_gravity")
	var t: float = clampf(absf(d.x) * 0.007, 0.55, 1.1)
	g.set("velocity", Vector2(d.x / t, (d.y - 0.5 * grav * t * t) / t))
	g.global_position = start
	get_parent().add_child(g)
	AudioManager.play_at(&"melee_swing", start, 0.0, 0.2)


func _set_mode(m: Mode, time: float) -> void:
	mode = m
	_timer = time
	_play_mode_sound(m)
	if m == Mode.SWING:
		swing_box.reset_hits()
	swing_shape.set_deferred("disabled", m != Mode.SWING)


func _play_mode_sound(m: Mode) -> void:
	match m:
		Mode.ROAR:
			AudioManager.play_at(&"boss_kiln_warlord_roar", global_position)
		Mode.SWING:
			AudioManager.play_at(&"melee_swing_heavy", global_position)
		Mode.LEAP:
			AudioManager.play_at(&"melee_swing_heavy", global_position, 0.0, -0.3)
		Mode.LAND:
			AudioManager.play_at(&"boss_kiln_warlord_slam", global_position)


func _on_hit(hitbox: Area2D) -> void:
	if mode == Mode.IDLE or mode == Mode.ROAR:
		return
	health.take_damage(hitbox.get("damage"))
	visual.modulate = Color(3, 3, 3)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.12)


func _on_death() -> void:
	EventBus.boss_defeated.emit(boss_id)


func _animate() -> void:
	if sprite == null:
		return
	var anim: StringName = &"walk"
	match mode:
		Mode.WINDUP:
			anim = &"windup"
		Mode.SWING, Mode.RECOVER:
			anim = &"swing"
		Mode.AIM:
			anim = &"aim"
		Mode.BURST:
			anim = &"shoot"
		Mode.CROUCH, Mode.LAND:
			anim = &"land"
		Mode.LEAP:
			anim = &"leap"
		Mode.ROAR:
			anim = &"roar"
		Mode.THROW:
			anim = &"throw"
	if sprite.animation != anim or (anim == &"shoot" and not sprite.is_playing()):
		sprite.play(anim)
	if anim == &"walk":
		sprite.speed_scale = clampf(absf(velocity.x) / 30.0, 0.0, 2.0)
	else:
		sprite.speed_scale = 1.0


func is_shocking() -> bool:
	return _shock_t >= 0.0


func timer_left() -> float:
	return _timer


func aim_dir() -> Vector2:
	return _aim_dir


func muzzle() -> Vector2:
	return _muzzle()
