extends CharacterBody2D
## Base enemy: patrols, chases the player when close, takes hits, staggers, dies, may drop loot.
## Enemy types extend this script and override _on_death() for special behaviour.

@export_group("Movement")
@export var move_speed: float = 30.0
@export var chase_speed: float = 60.0
@export var detect_range: float = 80.0
@export var detect_height: float = 32.0
@export var gravity: float = 800.0
@export var max_fall_speed: float = 300.0
@export var wall_check_distance: float = 8.0
@export var ledge_check_offset: float = 6.0

@export_group("Hits")
@export_range(0.0, 1.0) var knockback_resistance: float = 0.0
@export var stagger_time: float = 0.2

@export_group("Loot")
@export var drop_scene: PackedScene
@export_enum("food", "devices", "ammo", "cure") var drop_kind: String = "food"
@export_range(0.0, 1.0) var drop_chance: float = 0.3

var direction: int = -1
var _stagger: float = 0.0

@onready var health = $Health
@onready var hurtbox = $Hurtbox
@onready var visual: Node2D = $Visual
@onready var wall_ray: RayCast2D = $WallRay
@onready var ledge_ray: RayCast2D = $LedgeRay


func _ready() -> void:
	add_to_group("enemies")
	hurtbox.hit.connect(_on_hit)
	health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	if _stagger > 0.0:
		_stagger -= delta
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	else:
		_move()
	move_and_slide()
	visual.scale.x = direction


func _move() -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var chasing: bool = player != null and _can_see(player)
	if chasing:
		direction = 1 if player.global_position.x > global_position.x else -1
	_update_rays()
	var blocked: bool = wall_ray.is_colliding() or (is_on_floor() and not ledge_ray.is_colliding())
	if blocked and not chasing:
		direction *= -1
		_update_rays()
		blocked = false
	if blocked:
		velocity.x = 0.0  # chasing up to an edge: wait there
	else:
		velocity.x = direction * (chase_speed if chasing else move_speed)


func _can_see(player: Node2D) -> bool:
	var d: Vector2 = player.global_position - global_position
	return absf(d.x) <= detect_range and absf(d.y) <= detect_height


func _update_rays() -> void:
	wall_ray.target_position.x = direction * wall_check_distance
	ledge_ray.position.x = direction * ledge_check_offset
	wall_ray.force_raycast_update()
	ledge_ray.force_raycast_update()


func _on_hit(hitbox: Area2D) -> void:
	health.take_damage(hitbox.get("damage"))
	var push: float = signf(global_position.x - hitbox.global_position.x)
	var kb: float = hitbox.get("knockback")
	velocity.x = push * kb * (1.0 - knockback_resistance)
	velocity.y = -60.0 * (1.0 - knockback_resistance)
	_stagger = stagger_time
	visual.modulate = Color(3, 3, 3)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.12)


func _on_died() -> void:
	if drop_scene and randf() < drop_chance:
		var drop: Node2D = drop_scene.instantiate()
		drop.set("kind", drop_kind)
		drop.position = position + Vector2(0.0, -8.0)
		get_parent().add_child.call_deferred(drop)
	_on_death()
	queue_free()


## Override in enemy types for death effects.
func _on_death() -> void:
	pass
