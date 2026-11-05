extends "res://enemies/enemy.gd"
## Husk: slow irradiated human that releases a radiation burst when it dies.

const BURST_SCENE: PackedScene = preload("res://enemies/husk/radiation_burst.tscn")


func _on_death() -> void:
	var burst: Node2D = BURST_SCENE.instantiate()
	burst.position = position
	get_parent().add_child.call_deferred(burst)
	AudioManager.play_at(&"husk_radiation_burst", global_position)
