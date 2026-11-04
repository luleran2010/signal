extends AnimatedSprite2D
## Plays a dead enemy's "die" animation where it fell, lies still for corpse_time, blinks out
## during the last part of it and frees itself. Spawned by enemy.gd; not interactive.

## Seconds the corpse stays after the animation ends (0 = gone at once).
@export var corpse_time: float = 0.8
## The last this-many seconds of corpse_time blink.
@export var blink_time: float = 0.4
@export var blink_rate: float = 16.0

var _age: float = -1.0  # < 0 while the animation is still playing


func _ready() -> void:
	animation_finished.connect(func() -> void: _age = 0.0)
	play(&"die")


func _process(delta: float) -> void:
	if _age < 0.0:
		return
	_age += delta
	if _age >= corpse_time:
		queue_free()
	elif _age >= corpse_time - blink_time:
		visible = int(_age * blink_rate) % 2 == 0
