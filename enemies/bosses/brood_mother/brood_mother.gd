extends "res://enemies/enemy.gd"
## Brood Mother, the Act 1 boss: a giant rat queen. She chases, screeches to call ash rats,
## and digs into the floor to burst out of a burrow in the arena wall and charge across.
## Hitting a wall at the end of a charge stuns her: the safest time to strike.
## Waits idle until a BossArena calls activate(). Below half health she is faster and calls more rats.
## When the player is out of reach above her (on a ledge) she backs off and waits instead of
## standing underneath. Digging shows her sinking and a mound of earth travelling to the burrow.

enum Mode { IDLE, CHASE, SCREECH, DIG, UNDER, TELL, CHARGE, STUN }


func _init() -> void:
	hit_sound = &"enemy_creature_hit"
	death_sound = &"boss_brood_mother_roar"

const DUST := Color("958d82")
const DUST_DARK := Color("57524f")
const ROCK := Color("3f3c3e")

@export var boss_id: StringName = &"brood_mother"
@export var name_key: String = "BOSS_BROOD_MOTHER"

@export_group("Pattern")
@export var chase_time: Vector2 = Vector2(2.5, 3.5)
@export var screech_time: float = 0.9
@export var dig_time: float = 0.7
## Shortest time underground; longer tunnels take distance / burrow_speed.
@export var under_time: float = 0.6
@export var burrow_speed: float = 200.0
## Warning (dust and stones) at the burrow she is about to burst from.
@export var tell_time: float = 0.9
@export var charge_speed: float = 170.0
@export var stun_time: float = 1.4
## How far down she sinks while digging (pixels), and how fast she rises out of a burrow (seconds).
@export var sink_depth: float = 24.0
@export var rise_time: float = 0.15
## The player counts as out of reach when this much higher than her feet...
@export var reach_height: float = 20.0
## ...and she then keeps at least this far away horizontally.
@export var back_off_distance: float = 80.0

@export_group("Rats")
@export var rat_scene: PackedScene
@export var rats_per_screech: int = 1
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
var _dig_from: float = 0.0
var _hole: Vector2 = Vector2.ZERO
var _waiting: bool = false
var _under_total: float = 0.6
## Seconds left of walking under a ledge to the far side after backing into a wall.
var _pass: float = 0.0

@onready var contact = $ContactHitbox
@onready var body_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	super()
	health.changed.connect(func(c: int, m: int) -> void: EventBus.boss_health_changed.emit(boss_id, c, m))


## Starts the fight. `holes` are the burrow mouths (floor-level points in the arena walls).
func activate(holes: Array[Vector2]) -> void:
	_holes = holes
	EventBus.boss_started.emit(boss_id, name_key, health.max_health)
	AudioManager.play_at(&"boss_brood_mother_roar", global_position)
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
			_chase(player, speed_scale)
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
			visual.position.y = roundf(sink_depth * (1.0 - clampf(_timer / dig_time, 0.0, 1.0)))
			if _timer <= 0.0:
				_dig_from = global_position.x
				_pick_hole(player)
				_under_total = maxf(under_time, absf(_hole.x - _dig_from) / burrow_speed)
				_set_mode(Mode.UNDER, _under_total)
		Mode.UNDER:
			queue_redraw()
			if _timer <= 0.0:
				global_position = _hole
				velocity = Vector2.ZERO
				_set_mode(Mode.TELL, tell_time / speed_scale)
		Mode.TELL:
			queue_redraw()
			if _timer <= 0.0:
				_set_mode(Mode.CHARGE, 0.0)
				visual.position.y = sink_depth
				var rise := create_tween()
				rise.tween_property(visual, "position:y", 0.0, rise_time)
				rise.tween_callback(func() -> void: visual.z_index = 0)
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


## Walks at the player; if the player is out of reach above her, backs off to a distance and waits.
func _chase(player: Node2D, speed_scale: float) -> void:
	_waiting = false
	if player == null:
		velocity.x = 0.0
		return
	var dx: float = player.global_position.x - global_position.x
	var toward: int = 1 if dx > 0.0 else -1
	if _pass > 0.0:
		_pass -= get_physics_process_delta_time()
		velocity.x = direction * chase_speed * speed_scale
		return
	if global_position.y - player.global_position.y > reach_height:
		if absf(dx) < back_off_distance:
			direction = -toward
			velocity.x = direction * chase_speed * speed_scale
			if is_on_wall():  # cornered: go under the ledge to the far side
				direction = toward
				_pass = 2.0 * back_off_distance / maxf(chase_speed * speed_scale, 1.0)
		else:
			direction = toward
			velocity.x = 0.0
			_waiting = true
		return
	direction = toward
	velocity.x = direction * chase_speed * speed_scale


func _chase_time() -> float:
	return randf_range(chase_time.x, chase_time.y)


func _set_mode(m: Mode, time: float) -> void:
	mode = m
	_timer = time
	_play_mode_sound(m)
	var under: bool = m == Mode.UNDER or m == Mode.TELL
	visual.visible = not under
	body_shape.set_deferred("disabled", under)
	hurtbox.set_deferred("monitoring", not under)
	contact.set_deferred("monitorable", not under)
	contact.knockback = 220.0 if m == Mode.CHARGE else 140.0
	# Below the floor line while digging, so the terrain covers the sinking body.
	visual.z_index = -1 if m == Mode.DIG or m == Mode.CHARGE else 0  # CHARGE resets it once risen
	if m != Mode.DIG and m != Mode.CHARGE:
		visual.position.y = 0.0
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
	_hole = best
	var center_x: float = player.global_position.x if player else best.x
	direction = 1 if center_x > best.x else -1


func _play_mode_sound(m: Mode) -> void:
	match m:
		Mode.SCREECH:
			AudioManager.play_at(&"boss_brood_mother_roar", global_position)
		Mode.DIG:
			AudioManager.play_at(&"platform_collapse", global_position, 0.0, -0.2)
		Mode.CHARGE:
			AudioManager.play_at(&"debris_impact", global_position)


func _call_rats() -> void:
	if rat_scene == null:
		return
	AudioManager.play_at(&"boss_brood_mother_spawn", global_position)
	var alive: Array[Node] = []
	for r in _rats:  # freed rats can't be passed to a typed lambda, so check them here
		if is_instance_valid(r) and not r.is_queued_for_deletion():
			alive.append(r)
	_rats = alive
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
	if mode == Mode.CHASE and _waiting:
		anim = &"idle"
	if sprite.animation != anim:
		sprite.play(anim)
	sprite.speed_scale = 1.0


## Dust and stones spraying from the burrow she is about to burst out of.
func _draw() -> void:
	if mode == Mode.UNDER:
		_draw_mound()
		return
	if mode != Mode.TELL:
		return
	for i in 10:
		var t: float = fmod(_dust_time * 3.0 + i * 0.37, 1.0)
		var x: float = float(direction) * (4.0 + t * 26.0) + float((i * 7) % 11 - 5)
		var y: float = -6.0 - 18.0 * sin(t * PI) + float((i * 5) % 9)
		var c: Color = ROCK if i % 3 == 0 else (DUST if i % 2 == 0 else DUST_DARK)
		draw_rect(Rect2(roundf(x), roundf(y), 2.0 if i % 3 == 0 else 1.0, 2.0 if i % 3 == 0 else 1.0), c)


## While she tunnels: a mound of loose earth moving along the floor toward the burrow.
func _draw_mound() -> void:
	var t: float = 1.0 - clampf(_timer / _under_total, 0.0, 1.0)
	var x: float = roundf(lerpf(_dig_from, _hole.x, t) - global_position.x)
	var y: float = _hole.y - global_position.y
	draw_rect(Rect2(x - 6.0, y - 2.0, 12.0, 2.0), DUST_DARK)
	draw_rect(Rect2(x - 4.0, y - 4.0, 8.0, 2.0), DUST)
	for i in 3:
		var hop: float = fmod(_dust_time * 9.0 + i * 0.4, 1.0)
		draw_rect(Rect2(x - 4.0 + i * 4.0, roundf(y - 5.0 - 5.0 * sin(hop * PI)), 1.0, 1.0), ROCK if i == 1 else DUST)
