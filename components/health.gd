extends Node
## Hit points. The usable maximum can be lowered by a penalty (radiation).

signal changed(current: int, max_value: int)
signal damaged(amount: int)
signal died

@export var max_health: int = 5

var current: int = 0
var max_penalty: int = 0


func _ready() -> void:
	current = max_health


func effective_max() -> int:
	return maxi(1, max_health - max_penalty)


func is_alive() -> bool:
	return current > 0


func take_damage(amount: int) -> void:
	if current <= 0 or amount <= 0:
		return
	current = maxi(0, current - amount)
	damaged.emit(amount)
	changed.emit(current, effective_max())
	if current == 0:
		died.emit()


func heal_full() -> void:
	current = effective_max()
	changed.emit(current, effective_max())


func set_penalty(penalty: int) -> void:
	max_penalty = clampi(penalty, 0, max_health - 1)
	current = mini(current, effective_max())
	changed.emit(current, effective_max())
