extends Area2D
## Deals damage, knockback and optional radiation to hurtboxes that touch it.

@export var damage: int = 1
@export var knockback: float = 120.0
@export var radiation: float = 0.0
@export var destroy_on_hit: bool = false


func _ready() -> void:
	add_to_group("hitbox")
	monitoring = false


## Called by the hurtbox that was hit.
func on_hit() -> void:
	if destroy_on_hit:
		queue_free()
