extends "res://enemies/enemy.gd"
## Brood Mother, the Act 1 boss: a giant rat queen. She chases, screeches to call ash rats,
## and digs into the floor to burst out of a burrow in the arena wall and charge across.
## Hitting a wall at the end of a charge stuns her: the safest time to strike.
## Waits idle until a BossArena calls activate(). Below half health she is faster and calls more rats.

enum Mode { IDLE, CHASE, SCREECH, DIG, UNDER, TELL, CHARGE, STUN }

const DUST := Color("958d82")
const DUST_DARK := Color("57524f")
const ROCK := Color("3f3c3e")

@export var boss_id: StringName = &"brood_mother"
@export var name_key: String = "BOSS_BROOD_MOTHER"

@export_group("Pattern")
@export var chase_time: Vector2 = Vector2(2.5, 3.5)
@export var screech_time: float = 0.9
@export var dig_time: float = 0.7
@export var under_time: float = 0.6
## Warning (dust and stones) at the burrow she is about to burst from.
@export var tell_time: float = 0.9
@export var charge_speed: float = 170.0
@export var stun_time: float = 1.4

@export_group("Rats")
@export var rat_scene: PackedScene
@export var rats_per_screech: int = 2
@export var max_rats: int = 5

@export_group("Rage")
## Below this share of health she moves faster and calls more rats.
@export_range(0.0, 1.0) var rage_threshold: float = 0.5
@export var rage_speed_scale: float = 1.35
@export var rage_extra_rats: int = 1

var mode: Mode = Mode.IDLE
var _timer: float = 0.0
var _holes: Array[Vector2] = []
var _rats: Array[Node] = []
var _cycle: int = 0
var _dust_time: float = 0.0

@onready var contact = $ContactHitbox
@onready var body_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	super()
	health.changed.connect(func(c: int, m: int) -> void: EventBus.boss_health_changed.emit(boss_id, c, m))


## Starts the fight. `holes` are the burrow mouths (floor-level points in the arena walls).
func activate(holes: Array[Vector2]) -> void:
	_holes = holes
	EventBus.boss_started.emit(boss_id, name_key, health.max_health)
	_set_mode(Mode.SCREECH, screech_time)


func is_raging() -> bool:
	return float(health.current) <= float(health.max_health) * rage_threshold


func _physics_process(delta: float) -> void:
	_timer -= delta
	_dust_time += delta
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var speed_scale: float = rage_speed_scale if is_raging() else 1.0
	match mode:
		Mode.IDLE:
			velocity.x = 0.0
		Mode.CHASE:
			if player:
				direction = 1 if player.global_position.x > global_position.x else -1
			velocity.x = direction * chase_speed * speed_scale
			if _timer <= 0.0:
				_cycle += 1
				if _cycle % 2 == 1:
					_set_mode(Mode.SCREECH, screech_time)
				else:
					_set_mode(Mode.DIG, dig_time)
		Mode.SCREECH:
			velocity.x = 0.0
			if _timer <= 0.0:
				_call_rats()
				_set_mode(Mode.CHASE, _chase_time())
		Mode.DIG:
			velocity.x = 0.0
			if _timer <= 0.0:
				_set_mode(Mode.UNDER, under_time)
		Mode.UNDER:
			if _timer <= 0.0:
				_pick_hole(player)
				_set_mode(Mode.TELL, tell_time / speed_scale)
		Mode.TELL:
			queue_redraw()
			if _timer <= 0.0:
				_set_mode(Mode.CHARGE, 0.0)
		Mode.CHARGE:
			velocity.x = direction * charge_speed * speed_scale
			if is_on_wall():
				_set_mode(Mode.STUN, stun_time)
		Mode.STUN:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _timer <= 0.0:
				_set_mode(Mode.CHASE, _chase_time())
	if mode != Mode.UNDER and mode != Mode.TELL:
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
		move_and_slide()
	visual.scale.x = direction
	_animate()


func _chase_time() -> float:
	return randf_range(chase_time.x, chase_time.y)


func _set_mode(m: Mode, time: float) -> void:
	mode = m
	_timer = time
	var under: bool = m == Mode.UNDER or m == Mode.TELL
	visual.visible = not under
	body_shape.set_deferred("disabled", under)
	hurtbox.set_deferred("monitoring", not under)
	contact.set_deferred("monitorable", not under)
	contact.knockback = 220.0 if m == Mode.CHARGE else 140.0
	queue_redraw()


## Bursts from the burrow farthest from the player, so the charge runs toward them.
func _pick_hole(player: Node2D) -> void:
	if _holes.is_empty():
		return
	var best: Vector2 = _holes[0]
	if player:
		for h in _holes:
			if absf(h.x - player.global_position.x) > absf(best.x - player.global_position.x):
				best = h
	global_position = best
	velocity = Vector2.ZERO
	var center_x: float = player.global_position.x if player else best.x
	direction = 1 if center_x > best.x else -1


func _call_rats() -> void:
	if rat_scene == null:
		return
	_rats = _rats.filter(func(r: Node) -> bool: return is_instance_valid(r))
	var count: int = rats_per_screech + (rage_extra_rats if is_raging() else 0)
	count = mini(count, max_rats - _rats.size())
	for i in count:
		var rat: CharacterBody2D = rat_scene.instantiate()
		rat.position = position + Vector2(randf_range(-16.0, 16.0), -6.0)
		rat.velocity = Vector2(randf_range(-90.0, 90.0), -140.0)
		get_parent().add_child.call_deferred(rat)
		_rats.append(rat)


## No knockback or stagger: just the hit flash.
func _on_hit(hitbox: Area2D) -> void:
	if mode == Mode.IDLE:
		return
	health.take_damage(hitbox.get("damage"))
	visual.modulate = Color(3, 3, 3)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.12)


func _on_death() -> void:
	for r in _rats:
		if is_instance_valid(r) and r.has_node("Health"):
			r.get_node("Health").take_damage(99)
	EventBus.boss_defeated.emit(boss_id)


func _animate() -> void:
	if sprite == null:
		return
	var anim: StringName = &"walk"
	match mode:
		Mode.IDLE:
			anim = &"idle"
		Mode.SCREECH:
			anim = &"screech"
		Mode.DIG:
			anim = &"dig"
		Mode.CHARGE:
			anim = &"charge"
		Mode.STUN:
			anim = &"stun"
	if sprite.animation != anim:
		sprite.play(anim)
	sprite.speed_scale = 1.0


## Dust and stones spraying from the burrow she is about to burst out of.
func _draw() -> void:
	if mode != Mode.TELL:
		return
	for i in 10:
		var t: float = fmod(_dust_time * 3.0 + i * 0.37, 1.0)
		var x: float = float(direction) * (4.0 + t * 26.0) + float((i * 7) % 11 - 5)
		var y: float = -6.0 - 18.0 * sin(t * PI) + float((i * 5) % 9)
		var c: Color = ROCK if i % 3 == 0 else (DUST if i % 2 == 0 else DUST_DARK)
		draw_rect(Rect2(roundf(x), roundf(y), 2.0 if i % 3 == 0 else 1.0, 2.0 if i % 3 == 0 else 1.0), c)
