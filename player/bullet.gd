extends "res://components/hitbox.gd"
## Player bullet: flies straight, damages enemy hurtboxes, stops at walls.

@export var speed: float = 320.0
@export var lifetime: float = 0.8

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
