extends Area2D
## Acid splash on the floor: adds radiation while the player stands in it, then dries up.

const COL_DARK := Color("3f6b1c")
const COL_MID := Color("7fb52a")
const COL_HOT := Color("c8f05a")

@export var radiation_per_second: float = 35.0
@export var lifetime: float = 2.5
@export var width: float = 14.0

var _age: float = 0.0


func _ready() -> void:
	collision_layer = 64
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 4.0)
	shape.shape = rect
	shape.position = Vector2(0.0, -2.0)
	add_child(shape)
	AudioManager.play_at(&"acid_sizzle", global_position)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	for body in get_overlapping_bodies():
		if body.has_method("add_radiation"):
			body.add_radiation(radiation_per_second * delta)
	queue_redraw()


func _draw() -> void:
	var left: float = 1.0 - clampf(_age / lifetime, 0.0, 1.0)
	var w: float = roundf(width * (0.5 + 0.5 * left))
	draw_rect(Rect2(-roundf(w * 0.5), -1.0, w, 1.0), COL_MID)
	draw_rect(Rect2(-roundf(w * 0.5) + 1.0, 0.0, w - 2.0, 1.0), COL_DARK)
	if int(_age * 8.0) % 3 == 0:
		draw_rect(Rect2(roundf(sin(_age * 7.0) * w * 0.3), -2.0, 1.0, 1.0), COL_HOT)
