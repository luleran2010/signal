extends Node
## Hit points.

signal changed(current: int, max_value: int)
signal damaged(amount: int)
signal died

@export var max_health: int = 5

var current: int = 0


func _ready() -> void:
	current = max_health


func is_alive() -> bool:
	return current > 0


func take_damage(amount: int) -> void:
	if current <= 0 or amount <= 0:
		return
	current = maxi(0, current - amount)
	damaged.emit(amount)
	changed.emit(current, max_health)
	if current == 0:
		died.emit()


func heal(amount: int) -> void:
	if current <= 0 or amount <= 0:
		return
	current = mini(max_health, current + amount)
	changed.emit(current, max_health)


## Sets the maximum and the current value (current < 0 means full).
func set_max(max_value: int, current_value: int = -1) -> void:
	max_health = maxi(1, max_value)
	current = max_health if current_value < 0 else clampi(current_value, 1, max_health)
	changed.emit(current, max_health)


func heal_full() -> void:
	current = max_health
	changed.emit(current, max_health)
