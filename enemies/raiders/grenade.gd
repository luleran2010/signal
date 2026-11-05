extends Node2D
## A thrown grenade: flies in an arc, settles where it lands, blinks its fuse, then explodes.
## It is not a hitbox itself; only the explosion hurts.

const EXPLOSION_SCENE: PackedScene = preload("res://enemies/raiders/explosion.tscn")
const BODY := Color("4a5d6b")
const BODY_LIGHT := Color("7a8f9a")
const FUSE := Color("d1452e")
const FUSE_HOT := Color("f0d29a")

@export var fall_gravity: float = 420.0
## Seconds between landing and the blast.
@export var fuse_time: float = 0.7
## Explodes in the air after this long even if it never lands.
@export var max_flight: float = 3.0

var velocity: Vector2 = Vector2.ZERO
var _landed: bool = false
var _timer: float = 0.0


func _physics_process(delta: float) -> void:
	_timer += delta
	if _landed:
		if _timer >= fuse_time:
			_explode()
		queue_redraw()
		return
	if _timer >= max_flight:
		_explode()
		return
	velocity.y += fall_gravity * delta
	var from: Vector2 = global_position
	var to: Vector2 = from + velocity * delta
	var query := PhysicsRayQueryParameters2D.create(from, to, 1 | 128)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position = to
	elif hit["normal"].y < -0.5:
		global_position = hit["position"] + Vector2(0.0, -2.0)
		_landed = true
		_timer = 0.0
		AudioManager.play_at(&"grenade_bounce", global_position)
	else:
		velocity.x = -velocity.x * 0.4  # bounces off walls
		AudioManager.play_at(&"grenade_bounce", global_position)
	queue_redraw()


func _explode() -> void:
	var blast: Node2D = EXPLOSION_SCENE.instantiate()
	blast.global_position = global_position
	get_parent().add_child.call_deferred(blast)
	queue_free()


func _draw() -> void:
	draw_rect(Rect2(-2.0, -2.0, 4.0, 4.0), BODY)
	draw_rect(Rect2(-2.0, -2.0, 4.0, 1.0), BODY_LIGHT)
	var hot: bool = _landed and int(_timer * (8.0 + 16.0 * _timer)) % 2 == 0
	draw_rect(Rect2(0.0, -3.0, 1.0, 1.0), FUSE_HOT if hot else FUSE)
	if _landed:
		# Warning ring showing the blast radius.
		draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 24, Color(0.82, 0.27, 0.18, 0.25 + 0.35 * float(hot)), 1.0)
