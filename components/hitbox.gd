extends Area2D
## Deals damage, knockback and optional radiation to hurtboxes that touch it.
## max_hits limits how many targets one attack can hit (0 = unlimited).

@export var damage: int = 1
@export var knockback: float = 120.0
@export var radiation: float = 0.0
@export var destroy_on_hit: bool = false
@export var max_hits: int = 0

## This hitbox just hit a hurtbox (the player's melee uses it for the impact sound).
signal landed

var _hits: int = 0


func _ready() -> void:
	add_to_group("hitbox")
	monitoring = false


func can_hit() -> bool:
	return max_hits <= 0 or _hits < max_hits


## Called by the hurtbox that was hit.
func on_hit() -> void:
	_hits += 1
	landed.emit()
	if destroy_on_hit:
		queue_free()


## Starts a new attack (e.g. each melee swing).
func reset_hits() -> void:
	_hits = 0
