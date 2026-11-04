extends Node
## Persistent progress: banked resources, upgrades, intel, unlocked levels.

var food: int = 0
var devices: int = 0
var cure_doses: int = 2
var collected_intel: Array[StringName] = []
var unlocked_levels: Array[StringName] = [&"level_01"]
var upgrades: Dictionary = {}


func to_dict() -> Dictionary:
	return {
		"food": food, "devices": devices, "cure_doses": cure_doses,
		"collected_intel": collected_intel, "unlocked_levels": unlocked_levels,
		"upgrades": upgrades,
	}


func from_dict(d: Dictionary) -> void:
	food = d.get("food", 0)
	devices = d.get("devices", 0)
	cure_doses = d.get("cure_doses", 2)
	collected_intel.assign(d.get("collected_intel", []))
	unlocked_levels.assign(d.get("unlocked_levels", ["level_01"]))
	upgrades = d.get("upgrades", {})
