extends Node
## Radiation meter. Each full bar adds one max-health penalty until cured.

signal changed(value: float, penalty: int)

@export var bar_size: float = 100.0
@export_range(0.0, 1.0) var resistance: float = 0.0

var value: float = 0.0
var penalty: int = 0


func add(amount: float) -> void:
	if amount <= 0.0:
		return
	value += amount * (1.0 - resistance)
	while value >= bar_size:
		value -= bar_size
		penalty += 1
	changed.emit(value, penalty)


## Field cure: clears the meter and restores one penalty segment.
func cure_dose() -> void:
	value = 0.0
	penalty = maxi(0, penalty - 1)
	changed.emit(value, penalty)


## Clinic cure: clears everything.
func cure_full() -> void:
	value = 0.0
	penalty = 0
	changed.emit(value, penalty)


func needs_cure() -> bool:
	return value > 0.0 or penalty > 0
