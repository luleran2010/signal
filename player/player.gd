extends CharacterBody2D
## Player: movement, dodge roll, damage, radiation and respawn. Weapons live in player_weapons.gd.

signal stats_changed(stats: Dictionary)

enum State { NORMAL, DODGE, HURT, DEAD, LOCKED }

@export_group("Movement")
@export var run_speed: float = 90.0
@export var acceleration: float = 900.0
@export var friction: float = 1100.0
@export_range(0.0, 1.0) var air_control: float = 0.7
@export var gravity: float = 800.0
@export var fall_gravity_multiplier: float = 1.4
@export var max_fall_speed: float = 300.0
@export var jump_velocity: float = -250.0
@export_range(0.0, 1.0) var jump_cut: float = 0.45
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.12
@export var drop_through_time: float = 0.25

@export_group("Dodge")
@export var dodge_speed: float = 170.0
@export var dodge_time: float = 0.28
@export var dodge_cooldown: float = 0.5

@export_group("Damage")
@export var hurt_time: float = 0.25
@export var invulnerable_time: float = 0.8
@export var hurt_knockback: Vector2 = Vector2(120.0, -120.0)
@export var pit_damage: int = 1
@export var radiation_damage: int = 1
@export var cure_heal: int = 1
## At or above this share of the radiation bar, a cure only clears radiation;
## below it, a cure clears radiation and heals.
@export_range(0.0, 1.0) var cure_radiation_threshold: float = 0.5
@export var respawn_delay: float = 0.8

var state: State = State.NORMAL
var facing: int = 1
var spawn_point: Vector2 = Vector2.ZERO

var _coyote: float = 0.0
var _jump_buffer: float = 0.0
var _drop_timer: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_cd: float = 0.0
var _hurt_timer: float = 0.0
var _invuln_timer: float = 0.0

# Component nodes are untyped on purpose (no class_name, see GUIDELINES.md).
@onready var health = $Health
@onready var radiation = $Radiation
@onready var hurtbox = $Hurtbox
@onready var weapons = $Weapons
@onready var visual: Node2D = $Visual
@onready var melee_pivot: Node2D = $MeleePivot
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group("player")
	spawn_point = global_position
	hurtbox.hit.connect(_on_hurt)
	health.changed.connect(func(_c: int, _m: int) -> void: _emit_stats())
	health.died.connect(_on_died)
	radiation.changed.connect(func(_v: float) -> void: _emit_stats())
	radiation.overflowed.connect(_on_radiation_overflow)
	weapons.ammo_changed.connect(func(_a: int) -> void: _emit_stats())
	_emit_stats.call_deferred()


func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	match state:
		State.NORMAL:
			_state_normal(delta)
		State.DODGE:
			_state_dodge(delta)
		State.HURT:
			_state_hurt(delta)
		State.DEAD, State.LOCKED:
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)
			_apply_gravity(delta)
	move_and_slide()
	_update_visual()


# --- States -------------------------------------------------------------

func _state_normal(delta: float) -> void:
	var dir: float = Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
	var on_floor: bool = is_on_floor()
	var control: float = 1.0 if on_floor else air_control
	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * run_speed, acceleration * control * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * control * delta)

	if on_floor:
		_coyote = coyote_time
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = jump_buffer_time
	if _jump_buffer > 0.0 and on_floor and Input.is_action_pressed("aim_down"):
		_drop_through()
	elif _jump_buffer > 0.0 and _coyote > 0.0:
		_jump()
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut
	_apply_gravity(delta)

	if Input.is_action_just_pressed("dodge") and _dodge_cd <= 0.0:
		_start_dodge(dir)
	elif Input.is_action_just_pressed("melee"):
		weapons.melee()
	if Input.is_action_pressed("shoot"):
		_shoot()
	if Input.is_action_just_pressed("use_cure"):
		_use_cure()


func _state_dodge(delta: float) -> void:
	velocity.x = facing * dodge_speed
	_apply_gravity(delta)
	if _dodge_timer <= 0.0:
		state = State.NORMAL


func _state_hurt(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, friction * 0.3 * delta)
	_apply_gravity(delta)
	if _hurt_timer <= 0.0:
		state = State.NORMAL


# --- Actions ------------------------------------------------------------

func _apply_gravity(delta: float) -> void:
	var g: float = gravity * (fall_gravity_multiplier if velocity.y > 0.0 else 1.0)
	velocity.y = minf(velocity.y + g * delta, max_fall_speed)


func _jump() -> void:
	velocity.y = jump_velocity
	_coyote = 0.0
	_jump_buffer = 0.0


func _drop_through() -> void:
	_jump_buffer = 0.0
	set_collision_mask_value(8, false)
	_drop_timer = drop_through_time
	position.y += 1.0


func _start_dodge(dir: float) -> void:
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
	state = State.DODGE
	_dodge_timer = dodge_time
	_dodge_cd = dodge_time + dodge_cooldown
	if not is_on_floor():
		velocity.y = minf(velocity.y, 0.0)


func _shoot() -> void:
	var aim := Vector2(facing, 0.0)
	var horizontal: bool = Input.get_axis("move_left", "move_right") != 0.0
	if Input.is_action_pressed("aim_up"):
		aim = Vector2(facing, -1.0).normalized() if horizontal else Vector2.UP
	elif Input.is_action_pressed("aim_down") and not is_on_floor():
		aim = Vector2.DOWN
	weapons.shoot(aim, get_parent(), global_position + Vector2(0.0, -16.0))


func _use_cure() -> void:
	if GameState.cure_doses <= 0:
		return
	if radiation.value >= radiation.bar_size * cure_radiation_threshold:
		radiation.cure()
	elif health.current < health.max_health or radiation.needs_cure():
		radiation.cure()
		health.heal(cure_heal)
	else:
		return  # nothing to cure: keep the dose
	GameState.cure_doses -= 1
	_emit_stats()


# --- Called by level objects -------------------------------------------

func collect(kind: String, amount: int) -> void:
	match kind:
		"ammo":
			weapons.add_ammo(amount)
		"cure":
			GameState.cure_doses += amount
		"food":
			GameState.food += amount
		"devices":
			GameState.devices += amount
	EventBus.pickup_collected.emit(StringName(kind), amount)
	_emit_stats()


func add_radiation(amount: float) -> void:
	if state != State.DEAD:
		radiation.add(amount)


func set_checkpoint(point: Vector2) -> void:
	spawn_point = point


func fall_into_pit() -> void:
	if state == State.DEAD:
		return
	health.take_damage(pit_damage)
	if health.is_alive():
		_respawn_at_checkpoint()


func lock_controls() -> void:
	state = State.LOCKED


func get_stats() -> Dictionary:
	return {
		"hp": health.current, "max_hp": health.max_health,
		"rad": radiation.value, "rad_max": radiation.bar_size,
		"ammo": weapons.ammo, "cures": GameState.cure_doses, "food": GameState.food, "devices": GameState.devices,
	}


# --- Damage and death ---------------------------------------------------

func _on_hurt(hitbox: Area2D) -> void:
	if state == State.DEAD:
		return
	_invuln_timer = invulnerable_time
	var rad: float = hitbox.get("radiation")
	if rad > 0.0:
		radiation.add(rad)
	var dmg: int = hitbox.get("damage")
	if dmg <= 0:
		return
	health.take_damage(dmg)
	if health.is_alive():
		var away: float = signf(global_position.x - hitbox.global_position.x)
		if away == 0.0:
			away = -facing
		velocity = Vector2(away * hurt_knockback.x, hurt_knockback.y)
		state = State.HURT
		_hurt_timer = hurt_time


## A full radiation bar costs health directly.
func _on_radiation_overflow(times: int) -> void:
	if state != State.DEAD:
		health.take_damage(times * radiation_damage)


func _on_died() -> void:
	state = State.DEAD
	weapons.cancel()
	EventBus.player_died.emit()
	await get_tree().create_timer(respawn_delay).timeout
	health.heal_full()
	_respawn_at_checkpoint()
	state = State.NORMAL


func _respawn_at_checkpoint() -> void:
	global_position = spawn_point
	velocity = Vector2.ZERO
	camera.reset_smoothing()
	_invuln_timer = invulnerable_time


# --- Helpers ------------------------------------------------------------

func _tick_timers(delta: float) -> void:
	_coyote -= delta
	_jump_buffer -= delta
	_dodge_timer -= delta
	_dodge_cd -= delta
	_hurt_timer -= delta
	_invuln_timer -= delta
	if _drop_timer > 0.0:
		_drop_timer -= delta
		if _drop_timer <= 0.0:
			set_collision_mask_value(8, true)
	hurtbox.invulnerable = _invuln_timer > 0.0 or state == State.DODGE or state == State.DEAD


func _update_visual() -> void:
	visual.scale.x = facing
	melee_pivot.scale.x = facing
	var blinking: bool = _invuln_timer > 0.0 and int(_invuln_timer * 20.0) % 2 == 0
	visual.visible = not blinking
	if state == State.DEAD:
		visual.modulate = Color(0.82, 0.27, 0.18)
	elif state == State.DODGE:
		visual.modulate = Color(1, 1, 1, 0.5)
	else:
		visual.modulate = Color.WHITE


func _emit_stats() -> void:
	stats_changed.emit(get_stats())
