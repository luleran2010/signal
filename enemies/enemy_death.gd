extends AnimatedSprite2D
## Plays a dead enemy's "die" animation where it fell, lies still for corpse_time, blinks out
## during the last part of it and frees itself. Spawned by enemy.gd; not interactive.

## Seconds the corpse stays after the animation ends (0 = gone at once).
@export var corpse_time: float = 0.8
## The last this-many seconds of corpse_time blink.
@export var blink_time: float = 0.4
@export var blink_rate: float = 16.0
## Flying enemies: the wreck falls at this speed until it reaches a floor (0 = stays put).
@export var fall_speed: float = 0.0

var _age: float = -1.0  # < 0 while the animation is still playing


func _ready() -> void:
	animation_finished.connect(func() -> void: _age = 0.0)
	play(&"die")


func _process(delta: float) -> void:
	if fall_speed > 0.0:
		_fall(delta)
	if _age < 0.0:
		return
	_age += delta
	if _age >= corpse_time:
		queue_free()
	elif _age >= corpse_time - blink_time:
		visible = int(_age * blink_rate) % 2 == 0


func _fall(delta: float) -> void:
	var step := Vector2(0.0, fall_speed * delta)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1 | 128))
	if hit.is_empty():
		global_position += step
	else:
		global_position = hit["position"]
		fall_speed = 0.0
