@tool
extends "res://levels/objects/sized_area.gd"
## Hazard: adds radiation every second the player stands inside.

@export var radiation_per_second: float = 30.0


func _ready() -> void:
	super()
	collision_layer = 64
	collision_mask = 2


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	for body in get_overlapping_bodies():
		if body.has_method("add_radiation"):
			body.add_radiation(radiation_per_second * delta)
