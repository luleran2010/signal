extends "res://enemies/enemy.gd"
## Kiln Captain, the Kiln Outpost boss: a raider officer in scrap power armour.
## Pattern: walks in, then either a flamethrower burst (wind-up, then a jet of fire in front) or a
## shield advance (the arm shield blocks bullets and melee from the front: jump over and hit his back).
## At two thirds and one third health he raises a flare and calls two scout drones.
## Teaches combining guns (drones, open back) and melee (after the flame, while he recovers).

enum Mode { IDLE, WALK, FLAME_WINDUP, FLAME, SHIELD, CALL, RECOVER }


func _init() -> void:
	hit_sound = &"enemy_human_hit"
	death_sound = &"boss_kiln_captain_roar"


var _flame_sound: AudioStreamPlayer2D

const FIRE := [Color("f0d29a"), Color("e8b96e"), Color("d18e4a"), Color("d1452e"), Color("57524f")]

@export var boss_id: StringName = &"kiln_captain"
@export var name_key: String = "BOSS_KILN_CAPTAIN"

@export_group("Pattern")
@export var walk_time: Vector2 = Vector2(1.4, 2.2)
@export var flame_range: float = 70.0
@export var flame_windup: float = 0.6
@export var flame_time: float = 1.3
## The flame re-hits a player standing in it this often (seconds).
@export var flame_tick: float = 0.35
@export var recover_time: float = 1.0
@export var shield_time: float = 3.2
@export var shield_speed: float = 34.0
## Seconds before he turns to face a player who jumped behind him.
@export var turn_delay: float = 0.6
@export var call_time: float = 1.1

@export_group("Drones")
@export var drone_scene: PackedScene
## Health shares at which he calls drones (each once).
@export var call_at: Array[float] = [0.66, 0.33]
@export var drones_per_call: int = 2

@export_group("Rage")
@export_range(0.0, 1.0) var rage_threshold: float = 0.5
@export var rage_speed_scale: float = 1.3

var mode: Mode = Mode.IDLE
var _timer: float = 0.0
var _cycle: int = 0
var _calls_done: int = 0
var _tick: float = 0.0
var _behind_time: float = 0.0
var _drones: Array[Node] = []
var _time: float = 0.0

@onready var flame_box = $AttackPivot/AttackHitbox
@onready var flame_shape: CollisionShape2D = $AttackPivot/AttackHitbox/CollisionShape2D
@onready var attack_pivot: Node2D = $AttackPivot


func _ready() -> void:
	super()
	health.changed.connect(_on_health_changed)
	_flame_sound = AudioManager.attach_loop(self, &"boss_kiln_captain_flame_loop", -2.0, false)


func activate(_holes: Array[Vector2]) -> void:
	EventBus.boss_started.emit(boss_id, name_key, health.max_health)
	AudioManager.play_at(&"boss_kiln_captain_roar", global_position)
	_set_mode(Mode.WALK, 1.0)


func is_raging() -> bool:
	return float(health.current) <= float(health.max_health) * rage_threshold


func _on_health_changed(c: int, m: int) -> void:
	EventBus.boss_health_changed.emit(boss_id, c, m)
	if _calls_done < call_at.size() and float(c) <= float(m) * call_at[_calls_done] and c > 0:
		_calls_done += 1
		_set_mode(Mode.CALL, call_time)


func _physics_process(delta: float) -> void:
	_timer -= delta
	_time += delta
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var s: float = rage_speed_scale if is_raging() else 1.0
	match mode:
		Mode.IDLE:
			velocity.x = 0.0
		Mode.WALK:
			if player:
				_face(player, delta, 0.0)
				var dist: float = absf(player.global_position.x - global_position.x)
				velocity.x = 0.0 if dist < 28.0 else direction * chase_speed * s
				if _timer <= 0.0:
					_cycle += 1
					if _cycle % 2 == 1 and dist <= flame_range * 1.6:
						_set_mode(Mode.FLAME_WINDUP, flame_windup / s)
					elif _cycle % 2 == 1:
						_set_mode(Mode.WALK, 0.6)  # close in first
						_cycle -= 1
					else:
						_set_mode(Mode.SHIELD, shield_time)
		Mode.FLAME_WINDUP:
			velocity.x = 0.0
			if _timer <= 0.0:
				_set_mode(Mode.FLAME, flame_time)
		Mode.FLAME:
			velocity.x = 0.0
			_tick -= delta
			if _tick <= 0.0:
				_tick = flame_tick
				flame_box.reset_hits()
				flame_shape.set_deferred("disabled", true)
				flame_shape.set_deferred("disabled", false)
			if _timer <= 0.0:
				_set_mode(Mode.RECOVER, recover_time / s)
		Mode.SHIELD:
			if player:
				_face(player, delta, turn_delay)
			velocity.x = direction * shield_speed * s
			_stop_at_edges()
			if _timer <= 0.0:
				_set_mode(Mode.WALK, randf_range(walk_time.x, walk_time.y) / s)
		Mode.CALL:
			velocity.x = 0.0
			if _timer <= 0.0:
				_call_drones()
				_set_mode(Mode.WALK, randf_range(walk_time.x, walk_time.y))
		Mode.RECOVER:
			velocity.x = 0.0
			if _timer <= 0.0:
				_set_mode(Mode.WALK, randf_range(walk_time.x, walk_time.y) / s)
	move_and_slide()
	visual.scale.x = direction
	attack_pivot.scale.x = direction
	_animate()
	queue_redraw()


## Turns toward the player; with a delay, he keeps facing the old way for that long first.
func _face(player: Node2D, delta: float, delay: float) -> void:
	var side: int = 1 if player.global_position.x > global_position.x else -1
	if side == direction:
		_behind_time = 0.0
		return
	_behind_time += delta
	if _behind_time >= delay:
		direction = side
		_behind_time = 0.0


func _stop_at_edges() -> void:
	_update_rays()
	if wall_ray.is_colliding() or (is_on_floor() and not ledge_ray.is_colliding()):
		velocity.x = 0.0


func _call_drones() -> void:
	if drone_scene == null:
		return
	for i in drones_per_call:
		var d: Node2D = drone_scene.instantiate()
		d.position = position + Vector2((-48.0 if i % 2 == 0 else 48.0), -80.0)
		get_parent().add_child(d)
		_drones.append(d)


func _set_mode(m: Mode, time: float) -> void:
	mode = m
	_timer = time
	_tick = 0.0
	flame_shape.set_deferred("disabled", m != Mode.FLAME)
	if _flame_sound and (m == Mode.FLAME) != _flame_sound.playing:
		if m == Mode.FLAME:
			_flame_sound.play()
		else:
			_flame_sound.stop()
	if m == Mode.CALL:
		AudioManager.play_at(&"transmitter_signal", global_position)


func is_blocked_from(from: Vector2) -> bool:
	return mode == Mode.SHIELD and (from.x - global_position.x) * float(direction) > 1.0


func _on_hit(hitbox: Area2D) -> void:
	if mode == Mode.IDLE:
		return
	if is_blocked_from(hitbox.global_position):
		AudioManager.play_at(&"raider_shield_block", hitbox.global_position)
		return
	health.take_damage(hitbox.get("damage"))
	visual.modulate = Color(3, 3, 3)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.12)


func _on_death() -> void:
	for d in _drones:
		if is_instance_valid(d) and d.has_node("Health"):
			d.get_node("Health").take_damage(99)
	EventBus.boss_defeated.emit(boss_id)


func _animate() -> void:
	if sprite == null:
		return
	var anim: StringName = &"walk"
	match mode:
		Mode.FLAME_WINDUP, Mode.FLAME:
			anim = &"flame"
		Mode.SHIELD:
			anim = &"shield"
		Mode.CALL:
			anim = &"call"
	if sprite.animation != anim:
		sprite.play(anim)
	if anim == &"walk" or anim == &"shield":
		sprite.speed_scale = clampf(absf(velocity.x) / 30.0, 0.0, 2.0)
	elif anim == &"flame":
		sprite.speed_scale = 1.0
		if mode == Mode.FLAME_WINDUP:
			sprite.frame = 0
			sprite.pause()
		elif sprite.frame == 0:
			sprite.play(&"flame")
	else:
		sprite.speed_scale = 1.0


func _draw() -> void:
	if mode == Mode.FLAME:
		# A jet of fire: flickering blocks spreading out from the nozzle.
		var nozzle := Vector2(18.0 * direction, -26.0)
		for i in 26:
			var d: float = fmod(float(i) * 7.3 + _time * 220.0, 56.0)
			var spread: float = d * 0.22
			var off: float = sin(float(i) * 12.9898 + _time * 9.0) * spread
			var p := nozzle + Vector2(d * direction, off)
			var col: Color = FIRE[mini(int(d / 56.0 * FIRE.size()), FIRE.size() - 1)]
			var sz: float = 1.0 + floorf(d / 18.0)
			draw_rect(Rect2(p.round(), Vector2(sz, sz)), col)
	elif mode == Mode.FLAME_WINDUP and int(_time * 16.0) % 2 == 0:
		draw_rect(Rect2(Vector2(19.0 * direction, -27.0), Vector2(2, 2)), FIRE[1])
	elif mode == Mode.CALL:
		var flare := Vector2(7.0 * direction, -44.0 - fmod(_time * 30.0, 12.0))
		draw_rect(Rect2(flare.round(), Vector2(2, 2)), FIRE[3])
