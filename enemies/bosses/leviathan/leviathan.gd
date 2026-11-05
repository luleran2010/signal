extends "res://enemies/enemy.gd"
## Leviathan Crane, the Flooded Docks boss: a mutated creature nested in a dock crane. Its head
## hangs from the jib on a long neck. It slides along the jib, picks the player's spot (dripping
## water warns where), and slams its head down; then it is stuck for a moment: the time for melee.
## Between slams it lobs acid. Bullets hurt it any time. Below half health it is faster and spits more.
## The root node sits on the jib (it never moves); the head moves in local coordinates.
## The water in the arena rises and falls on its own (liquid.gd), so the safe ground keeps changing.

enum Mode { IDLE, PATROL, TELL, SLAM, STUCK, RETRACT, SPIT }


func _init() -> void:
	hit_sound = &"enemy_creature_hit"
	death_sound = &"boss_leviathan_roar"


var _motor_sound: AudioStreamPlayer2D

const SPIT_SCENE: PackedScene = preload("res://enemies/spitter/acid_spit.tscn")
const NECK := [Color("1e2630"), Color("2f3d4a"), Color("4a5d6b")]
const BARNACLE := Color("958d82")
const DRIP := Color("7fb52a")
const DUST := Color("958d82")

@export var boss_id: StringName = &"leviathan"
@export var name_key: String = "BOSS_LEVIATHAN"

@export_group("Jib")
## How far the head can slide left and right of the root along the jib.
@export var jib_left: float = -150.0
@export var jib_right: float = 150.0
## Head rest height below the jib.
@export var hang_y: float = 48.0
## Half the head's height (sprite centre to jaw tip).
@export var head_half: float = 22.0

@export_group("Pattern")
@export var patrol_speed: float = 55.0
@export var patrol_time: Vector2 = Vector2(1.6, 2.4)
@export var tell_time: float = 0.85
@export var slam_speed: float = 420.0
@export var stuck_time: float = 1.4
@export var retract_speed: float = 110.0
@export var spit_windup: float = 0.5
@export var spits: int = 3
@export var spit_spread: float = 40.0
@export var spit_flight: float = 0.9

@export_group("Rage")
@export_range(0.0, 1.0) var rage_threshold: float = 0.5
@export var rage_speed_scale: float = 1.4
@export var rage_extra_spits: int = 2

var mode: Mode = Mode.IDLE
var head: Vector2 = Vector2.ZERO
var _timer: float = 0.0
var _target_x: float = 0.0
var _floor_y: float = 0.0
var _cycle: int = 0
var _time: float = 0.0

@onready var contact = $ContactHitbox


func _ready() -> void:
	super()
	head = Vector2(0.0, hang_y)
	health.changed.connect(func(c: int, m: int) -> void: EventBus.boss_health_changed.emit(boss_id, c, m))
	_place_head()
	_motor_sound = AudioManager.attach_loop(self, &"crane_motor_loop", -6.0, false)


func activate(_holes: Array[Vector2]) -> void:
	EventBus.boss_started.emit(boss_id, name_key, health.max_health)
	AudioManager.play_at(&"boss_leviathan_roar", global_position + head)
	_set_mode(Mode.SPIT, spit_windup)


func is_raging() -> bool:
	return float(health.current) <= float(health.max_health) * rage_threshold


func _physics_process(delta: float) -> void:
	_timer -= delta
	_time += delta
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var s: float = rage_speed_scale if is_raging() else 1.0
	match mode:
		Mode.IDLE:
			pass
		Mode.PATROL:
			if player:
				var want: float = clampf(player.global_position.x - global_position.x, jib_left, jib_right)
				head.x = move_toward(head.x, want, patrol_speed * s * delta)
			head.y = move_toward(head.y, hang_y, retract_speed * delta)
			if _timer <= 0.0:
				_cycle += 1
				if _cycle % 3 == 0:
					_set_mode(Mode.SPIT, spit_windup / s)
				else:
					_start_tell(player)
		Mode.TELL:
			head.x = move_toward(head.x, _target_x, patrol_speed * 2.0 * s * delta)
			if _timer <= 0.0:
				_set_mode(Mode.SLAM, 0.0)
		Mode.SLAM:
			head.y = move_toward(head.y, _floor_y - head_half, slam_speed * delta)
			if head.y >= _floor_y - head_half - 0.5:
				_set_mode(Mode.STUCK, stuck_time / s)
		Mode.STUCK:
			if _timer <= 0.0:
				_set_mode(Mode.RETRACT, 0.0)
		Mode.RETRACT:
			head.y = move_toward(head.y, hang_y, retract_speed * s * delta)
			if head.y <= hang_y + 0.5:
				_set_mode(Mode.PATROL, randf_range(patrol_time.x, patrol_time.y) / s)
		Mode.SPIT:
			if _timer <= 0.0:
				if player:
					_spit_volley(player)
				_set_mode(Mode.PATROL, randf_range(patrol_time.x, patrol_time.y) / s)
	_place_head()
	queue_redraw()


func _start_tell(player: Node2D) -> void:
	if player == null:
		_set_mode(Mode.PATROL, 1.0)
		return
	_target_x = clampf(player.global_position.x - global_position.x, jib_left, jib_right)
	# Find what the head will hit: the floor, a crate or a platform under the target.
	var from: Vector2 = global_position + Vector2(_target_x, hang_y + head_half)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 400.0), 1 | 128))
	_floor_y = (hit["position"].y - global_position.y) if not hit.is_empty() else hang_y + 200.0
	_set_mode(Mode.TELL, tell_time / (rage_speed_scale if is_raging() else 1.0))


func _spit_volley(player: Node2D) -> void:
	var count: int = spits + (rage_extra_spits if is_raging() else 0)
	var mouth: Vector2 = global_position + head + Vector2(0.0, head_half - 4.0)
	AudioManager.play_at(&"spitter_spit", mouth, 0.0, -0.3)
	for i in count:
		var t: float = 0.0 if count <= 1 else float(i) / float(count - 1) - 0.5
		var target: Vector2 = player.global_position + Vector2(t * spit_spread * 2.0, -4.0)
		var d: Vector2 = target - mouth
		var glob: Node2D = SPIT_SCENE.instantiate()
		var g: float = glob.get("fall_gravity")
		var ft: float = spit_flight + 0.08 * float(i)
		glob.set("velocity", Vector2(d.x / ft, (d.y - 0.5 * g * ft * ft) / ft))
		glob.global_position = mouth
		get_parent().add_child(glob)


func _set_mode(m: Mode, time: float) -> void:
	mode = m
	_timer = time
	var moving: bool = m == Mode.PATROL or m == Mode.TELL or m == Mode.RETRACT
	if _motor_sound and moving != _motor_sound.playing:
		if moving:
			_motor_sound.play()
		else:
			_motor_sound.stop()
	if m == Mode.STUCK:
		AudioManager.play_at(&"boss_leviathan_splash", global_position + head)


func _place_head() -> void:
	visual.position = head.round()
	hurtbox.position = head
	contact.position = head


func _on_hit(hitbox: Area2D) -> void:
	if mode == Mode.IDLE:
		return
	health.take_damage(hitbox.get("damage"))
	visual.modulate = Color(3, 3, 3)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.12)


func _on_death() -> void:
	EventBus.boss_defeated.emit(boss_id)


## The head drops from the jib (the neck is gone with the boss node).
func _spawn_corpse() -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var fx: AnimatedSprite2D = DEATH_SCENE.instantiate()
	fx.sprite_frames = sprite.sprite_frames
	fx.offset = sprite.offset
	fx.position = position + head
	fx.set("corpse_time", 4.0)
	fx.set("fall_speed", 160.0)
	get_parent().add_child.call_deferred(fx)


func _animate() -> void:
	pass  # the head animates in _process (it never uses the walking enemy's stepping)


func _process(_delta: float) -> void:
	if sprite == null:
		return
	var anim: StringName = &"idle"
	match mode:
		Mode.SPIT:
			anim = &"spit"
		Mode.SLAM:
			anim = &"slam"
		Mode.STUCK:
			anim = &"stun"
	if sprite.animation != anim:
		sprite.play(anim)


func _draw() -> void:
	# Trolley on the jib and the neck down to the head.
	var top := Vector2(roundf(head.x), 0.0)
	draw_rect(Rect2(top.x - 7.0, -6.0, 14.0, 7.0), NECK[1])
	draw_rect(Rect2(top.x - 7.0, -6.0, 14.0, 1.0), NECK[2])
	var neck_end: float = head.y - head_half + 2.0
	var y: float = 1.0
	var i: int = 0
	while y < neck_end:
		var sway: float = roundf(sin(_time * 2.0 + y * 0.08) * minf(y * 0.04, 2.0))
		draw_rect(Rect2(top.x - 4.0 + sway, y, 8.0, 4.0), NECK[1] if i % 2 == 0 else NECK[0])
		draw_rect(Rect2(top.x - 4.0 + sway, y, 2.0, 4.0), NECK[2])
		if i % 3 == 1:
			draw_rect(Rect2(top.x + 2.0 + sway, y + 1.0, 1.0, 1.0), BARNACLE)
		y += 4.0
		i += 1
	# Tell: drips falling where it will slam, and a dark spot on the ground.
	if mode == Mode.TELL:
		for k in 3:
			var dy: float = fmod(_time * 160.0 + float(k) * 40.0, maxf(_floor_y - hang_y, 1.0))
			draw_rect(Rect2(roundf(_target_x) - 1.0 + float(k - 1) * 4.0, hang_y + head_half + dy, 1.0, 2.0), DRIP)
		draw_rect(Rect2(roundf(_target_x) - 10.0, _floor_y - 1.0, 20.0, 1.0), Color(0.05, 0.05, 0.07, 0.6))
	if mode == Mode.STUCK and _timer > stuck_time - 0.3:
		for k in 6:
			var a: float = float(k) / 6.0 * PI
			draw_rect(Rect2(Vector2(head.x + cos(a) * 16.0, _floor_y - 2.0 - sin(a) * 4.0).round(), Vector2(2, 1)), DUST)
