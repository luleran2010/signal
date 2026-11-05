extends Node
## Global signals so systems stay decoupled.
@warning_ignore_start("unused_signal")

signal pickup_collected(kind: StringName, amount: int)
signal intel_found(document_id: StringName)
signal player_died
signal checkpoint_reached(checkpoint_id: StringName)
signal boss_defeated(boss_id: StringName)
## A boss fight began (the HUD shows its health bar).
signal boss_started(boss_id: StringName, name_key: String, max_health: int)
signal boss_health_changed(boss_id: StringName, current: int, max_health: int)
signal radiation_changed(value: float, max_value: float)
signal level_completed(level_id: StringName)
## Banked resources, upgrades or carried player state changed (Haven panels refresh on this).
signal progress_changed
## Short on-screen notice (already translated text).
signal toast(text: String)
