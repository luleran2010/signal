extends Resource
## A workshop upgrade with tiers. `values[0]` is the base value; buying tier i sets values[i].
## `costs[i]` is the device cost of going from tier i to tier i + 1.

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
@export_enum("max_health", "radiation_resistance", "max_ammo", "max_cures", "melee_bonus", "gun_bonus") var stat: String = "max_health"
@export var values: Array[float] = [0.0]
@export var costs: Array[int] = []
