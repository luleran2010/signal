extends Node
## Global signals so systems stay decoupled.
@warning_ignore_start("unused_signal")

signal pickup_collected(kind: StringName, amount: int)
signal intel_found(document_id: StringName)
signal player_died
signal checkpoint_reached(checkpoint_id: StringName)
signal boss_defeated(boss_id: StringName)
signal radiation_changed(value: float, max_value: float)
signal level_completed(level_id: StringName)
