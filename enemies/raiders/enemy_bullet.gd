extends "res://components/hitbox.gd"
## Raider bullet: flies straight, hurts the player, stops at walls. Drawn as a short tracer.

const COL_HOT := Color("f0d29a")
const COL_TAIL := Color("d1452e")

@export var speed: float = 220.0
@export var lifetime: float = 1.6

var direction: Vector2 = Vector2.RIGHT


func _ready() -> void:
	super()
	monitoring = true
	destroy_on_hit = true
	max_hits = 1
	rotation = direction.angle()
	body_entered.connect(func(_body: Node2D) -> void: queue_free())


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(-4.0, -0.5, 3.0, 1.0), COL_TAIL)
	draw_rect(Rect2(-1.0, -1.0, 3.0, 2.0), COL_HOT)
