extends "res://components/hitbox.gd"
## A falling chunk of concrete. Hurts the player once and shatters on the ground.

const STONE := [Color("2c2a2f"), Color("57524f"), Color("736c65"), Color("958d82")]
const INK := Color("0e0e12")

@export var fall_gravity: float = 600.0
@export var max_speed: float = 320.0
@export var shatter_time: float = 0.35

var _velocity: float = 0.0
var _shatter: float = -1.0


func _ready() -> void:
	super()
	max_hits = 1


func _physics_process(delta: float) -> void:
	if _shatter >= 0.0:
		_shatter += delta
		queue_redraw()
		if _shatter >= shatter_time:
			queue_free()
		return
	_velocity = minf(_velocity + fall_gravity * delta, max_speed)
	var from: Vector2 = global_position
	var to: Vector2 = from + Vector2(0.0, _velocity * delta)
	var query := PhysicsRayQueryParameters2D.create(from, to + Vector2(0.0, 4.0), 1 | 128)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position = to
		return
	global_position = hit["position"] - Vector2(0.0, 4.0)
	_shatter = 0.0
	AudioManager.play_at(&"debris_impact", global_position)
	set_deferred("monitorable", false)


func on_hit() -> void:
	super()
	AudioManager.play_at(&"debris_impact", global_position)
	_shatter = 0.0
	set_deferred("monitorable", false)


func _draw() -> void:
	if _shatter < 0.0:
		draw_rect(Rect2(-5.0, -4.0, 10.0, 8.0), INK)
		draw_rect(Rect2(-4.0, -3.0, 8.0, 6.0), STONE[1])
		draw_rect(Rect2(-4.0, -3.0, 5.0, 2.0), STONE[2])
		draw_rect(Rect2(1.0, 0.0, 2.0, 2.0), STONE[0])
		return
	var t: float = _shatter / shatter_time
	for i in 6:
		var a: float = float(i) / 6.0 * PI + PI
		var p := Vector2(cos(a), sin(a)) * (2.0 + 10.0 * t) + Vector2(0.0, 6.0 * t * t)
		draw_rect(Rect2(p.round(), Vector2(2.0, 2.0)), STONE[i % STONE.size()])
