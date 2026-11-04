extends Area2D
## Receives hits from "hitbox" areas.
## Continuous mode re-checks overlaps every frame, so standing inside an enemy keeps hurting.

signal hit(hitbox: Area2D)

@export var continuous: bool = false

var invulnerable: bool = false


func _ready() -> void:
	monitorable = false
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	if not continuous:
		_try_hit(area)


func _physics_process(_delta: float) -> void:
	if not continuous or invulnerable:
		return
	for area in get_overlapping_areas():
		if _try_hit(area):
			return


func _try_hit(area: Area2D) -> bool:
	if invulnerable or not area.is_in_group("hitbox"):
		return false
	if area.has_method("can_hit") and not area.can_hit():
		return false
	hit.emit(area)
	if area.has_method("on_hit"):
		area.on_hit()
	return true
