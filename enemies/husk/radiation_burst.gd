extends "res://components/hitbox.gd"
## Short-lived radiation cloud left by a dying husk. Adds radiation, no damage.

@export var lifetime: float = 0.45
@export var radius: float = 28.0

var _age: float = 0.0


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= lifetime:
		queue_free()


func _draw() -> void:
	var t: float = clampf(_age / lifetime, 0.0, 1.0)
	draw_circle(Vector2(0.0, -12.0), radius * (0.6 + 0.4 * t), Color(0.5, 0.71, 0.16, 0.5 * (1.0 - t)))
