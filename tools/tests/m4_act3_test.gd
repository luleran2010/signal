extends "res://tools/tests/m4_smoke_test.gd"
## Runs only the Act 3 part of the M4 smoke test (levels 9 and 10 and the ending), for quick checks.


func _run() -> void:
	results_name = "m4_act3_results"
	await _level_09()
	await _level_10_and_ending()
