extends "res://components/hitbox.gd"
## Player bullet: flies straight, damages enemy hurtboxes, stops at walls.
## Damage, speed, range and look are set by the gun that fired it (data/weapons/).

@export var speed: float = 320.0
@export var lifetime: float = 0.8

var direction: Vector2 = Vector2.RIGHT
var length: int = 6
var color: Color = Color(0.91, 0.73, 0.43)


func _ready() -> void:
	super()
	monitoring = true
	destroy_on_hit = true
	max_hits = 1
	rotation = direction.angle()
	var look: ColorRect = $Visual
	look.offset_left = -float(length) * 0.5
	look.offset_right = float(length) * 0.5
	look.color = color
	body_entered.connect(func(_body: Node2D) -> void: queue_free())


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
