extends CharacterBody2D
## Base enemy: patrols, chases the player when close, takes hits, staggers, dies, may drop loot.
## A little randomness (own pace, a pause and a random turn after losing the player, occasional
## patrol turns) keeps enemies that chased together from walking around as one stack.
## Attention: after watching the player for a while without a break, an enemy loses interest,
## turns away and ignores them for a few seconds (a hit brings it straight back), so enemies that
## can't reach the player don't stand there forever.
## Enemy types extend this script and override _on_death() for special behaviour.

const DEATH_SCENE: PackedScene = preload("res://enemies/enemy_death.tscn")

@export_group("Movement")
@export var move_speed: float = 30.0
@export var chase_speed: float = 60.0
@export var detect_range: float = 80.0
@export var detect_height: float = 32.0
@export var gravity: float = 800.0
@export var max_fall_speed: float = 300.0
@export var wall_check_distance: float = 8.0
@export var ledge_check_offset: float = 6.0

@export_group("Variety")
## Each enemy's patrol speed is scaled by a random factor in 1 ± this.
@export_range(0.0, 0.5) var patrol_speed_variation: float = 0.25
## Each enemy's chase speed is scaled by a random factor in 1 ± this.
@export_range(0.0, 0.5) var chase_speed_variation: float = 0.1
## After losing sight of the player: pause for a random time in this range (seconds)...
@export var lost_pause: Vector2 = Vector2(0.2, 1.2)
## ...then turn around with this chance.
@export_range(0.0, 1.0) var lost_turn_chance: float = 0.5
## While patrolling, consider turning around after a random time in this range (seconds).
@export var patrol_turn_interval: Vector2 = Vector2(2.5, 6.0)
@export_range(0.0, 1.0) var patrol_turn_chance: float = 0.5

@export_group("Attention")
## Seconds of watching the player without a break (random in this range) before losing interest...
@export var attention_span: Vector2 = Vector2(4.0, 7.0)
## ...and seconds it then ignores the player (random in this range), unless hit.
@export var bored_time: Vector2 = Vector2(2.5, 4.0)

@export_group("Hits")
@export_range(0.0, 1.0) var knockback_resistance: float = 0.0
@export var stagger_time: float = 0.2

@export_group("Death")
## Seconds the body stays after its death animation (needs a "die" animation on the sprite).
@export var corpse_time: float = 0.8
## Flying enemies: the corpse drops at this speed to the floor (0 = stays where it died).
@export var corpse_fall_speed: float = 0.0

@export_group("Sound")
## Sound names from audio/sfx/ (without .wav). Raiders, drones and bosses set their own in _init().
@export var hit_sound: StringName = &"enemy_creature_hit"
@export var death_sound: StringName = &"enemy_creature_death"

@export_group("Loot")
@export var drop_scene: PackedScene
@export_enum("food", "devices", "ammo", "cure") var drop_kind: String = "food"
@export_range(0.0, 1.0) var drop_chance: float = 0.3

var direction: int = -1
var _stagger: float = 0.0
var _patrol_factor: float = 1.0
var _chase_factor: float = 1.0
var _was_chasing: bool = false
var _pause: float = 0.0
var _turn_timer: float = 0.0
var _focus: float = 0.0
var _focus_limit: float = 5.0
var _bored: float = 0.0

@onready var health = $Health
@onready var hurtbox = $Hurtbox
@onready var visual: Node2D = $Visual
@onready var wall_ray: RayCast2D = $WallRay
@onready var ledge_ray: RayCast2D = $LedgeRay
@onready var sprite: AnimatedSprite2D = get_node_or_null("Visual/Sprite") as AnimatedSprite2D


func _ready() -> void:
	add_to_group("enemies")
	_patrol_factor = randf_range(1.0 - patrol_speed_variation, 1.0 + patrol_speed_variation)
	_chase_factor = randf_range(1.0 - chase_speed_variation, 1.0 + chase_speed_variation)
	_turn_timer = randf_range(patrol_turn_interval.x, patrol_turn_interval.y)
	_focus_limit = randf_range(attention_span.x, attention_span.y)
	hurtbox.hit.connect(_on_hit)
	health.died.connect(_on_died)
	health.damaged.connect(_on_damaged)


func _physics_process(delta: float) -> void:
	_update_attention(delta)
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	if _stagger > 0.0:
		_stagger -= delta
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	else:
		_move(delta)
	move_and_slide()
	visual.scale.x = direction
	_animate()


## Steps the walk cycle in time with the actual speed; freezes mid-stride when stopped.
## Enemy types with more animations override this.
func _animate() -> void:
	if sprite:
		sprite.speed_scale = clampf(absf(velocity.x) / maxf(move_speed, 1.0), 0.0, 2.0)


func _move(delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var chasing: bool = player != null and _can_see(player)
	if chasing:
		_was_chasing = true
		_pause = 0.0
		direction = 1 if player.global_position.x > global_position.x else -1
	else:
		if _was_chasing:
			_lost_player()
		if _pause > 0.0:
			_pause -= delta
			velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
			return
		_turn_timer -= delta
		if _turn_timer <= 0.0:
			_turn_timer = randf_range(patrol_turn_interval.x, patrol_turn_interval.y)
			if randf() < patrol_turn_chance:
				direction *= -1
	_update_rays()
	var blocked: bool = wall_ray.is_colliding() or (is_on_floor() and not ledge_ray.is_colliding())
	if blocked and not chasing:
		direction *= -1
		_update_rays()
		blocked = false
	if blocked:
		velocity.x = 0.0  # chasing up to an edge: wait there
	else:
		velocity.x = direction * (chase_speed * _chase_factor if chasing else move_speed * _patrol_factor)


## Lost sight of the player: stop for a moment, then maybe turn, so a group doesn't move as one.
func _lost_player() -> void:
	_was_chasing = false
	_pause = randf_range(lost_pause.x, lost_pause.y)
	if randf() < lost_turn_chance:
		direction *= -1
	_turn_timer = randf_range(patrol_turn_interval.x, patrol_turn_interval.y)


## True while the enemy is paying attention to a player inside its detection area.
func _can_see(player: Node2D) -> bool:
	return _bored <= 0.0 and _in_range(player)


## The player is inside the detection area (whether or not the enemy still cares).
func _in_range(player: Node2D) -> bool:
	var d: Vector2 = player.global_position - global_position
	return absf(d.x) <= detect_range and absf(d.y) <= detect_height


func is_bored() -> bool:
	return _bored > 0.0


## Counts how long the player has been watched; past the attention span the enemy loses interest.
## Out of range, the count drains away again.
func _update_attention(delta: float) -> void:
	if _bored > 0.0:
		_bored -= delta
		return
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player != null and _in_range(player):
		_focus += delta
		if _focus >= _focus_limit:
			_lose_interest(player)
	else:
		_focus = maxf(0.0, _focus - delta)


func _lose_interest(player: Node2D) -> void:
	_bored = randf_range(bored_time.x, bored_time.y)
	_focus = 0.0
	_focus_limit = randf_range(attention_span.x, attention_span.y)
	_was_chasing = false
	_pause = 0.0
	direction = -1 if player.global_position.x > global_position.x else 1  # turn away


## A hit brings the enemy's attention straight back.
func _refocus() -> void:
	_bored = 0.0
	_focus = 0.0


func _update_rays() -> void:
	wall_ray.target_position.x = direction * wall_check_distance
	ledge_ray.position.x = direction * ledge_check_offset
	wall_ray.force_raycast_update()
	ledge_ray.force_raycast_update()


func _on_hit(hitbox: Area2D) -> void:
	_refocus()
	health.take_damage(hitbox.get("damage"))
	var push: float = signf(global_position.x - hitbox.global_position.x)
	var kb: float = hitbox.get("knockback")
	velocity.x = push * kb * (1.0 - knockback_resistance)
	velocity.y = -60.0 * (1.0 - knockback_resistance)
	_stagger = stagger_time
	visual.modulate = Color(3, 3, 3)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.12)


func _on_damaged(_amount: int) -> void:
	if health.is_alive():
		AudioManager.play_at(hit_sound, global_position)


func _on_died() -> void:
	AudioManager.play_at(death_sound, global_position)
	if drop_scene and randf() < drop_chance:
		var drop: Node2D = drop_scene.instantiate()
		drop.set("kind", drop_kind)
		drop.position = _floor_below(position) + Vector2(0.0, -8.0)
		get_parent().add_child.call_deferred(drop)
	_on_death()
	_spawn_corpse()
	queue_free()


## The floor under `at` (so drops from flying enemies land where the player can reach them).
func _floor_below(at: Vector2) -> Vector2:
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0.0, 240.0), 1 | 128))
	return at if hit.is_empty() else at + Vector2(0.0, hit["position"].y - global_position.y)


## Leaves the death animation behind where the enemy fell (the enemy itself is removed at once).
func _spawn_corpse() -> void:
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(&"die"):
		return
	var fx: AnimatedSprite2D = DEATH_SCENE.instantiate()
	fx.sprite_frames = sprite.sprite_frames
	fx.offset = sprite.offset
	fx.scale.x = direction
	fx.position = position
	fx.set("corpse_time", corpse_time)
	fx.set("fall_speed", corpse_fall_speed)
	get_parent().add_child.call_deferred(fx)


## Override in enemy types for death effects.
func _on_death() -> void:
	pass
