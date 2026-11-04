extends Node
## Radiation meter. Each time the bar fills, `overflowed` fires (the owner takes damage)
## and the meter starts again from the remainder.

signal changed(value: float)
signal overflowed(times: int)

@export var bar_size: float = 100.0
@export_range(0.0, 1.0) var resistance: float = 0.0

var value: float = 0.0


func add(amount: float) -> void:
	if amount <= 0.0:
		return
	value += amount * (1.0 - resistance)
	var times: int = 0
	while value >= bar_size:
		value -= bar_size
		times += 1
	changed.emit(value)
	if times > 0:
		overflowed.emit(times)


## Sets the meter directly (loading carried state). Never overflows.
func set_value(amount: float) -> void:
	value = clampf(amount, 0.0, bar_size - 0.01)
	changed.emit(value)


## Cure dose (field) and clinic both clear the meter.
func cure() -> void:
	value = 0.0
	changed.emit(value)


func needs_cure() -> bool:
	return value > 0.0
