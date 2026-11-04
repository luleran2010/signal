extends Node2D
## Level root: applies camera limits to the player, handles completion and saving.

@export var level_id: StringName = &"level_01"
@export var next_level: StringName = &"level_02"
@export var camera_limits: Rect2i = Rect2i(0, -200, 1632, 264)
@export var restart_delay: float = 2.5


func _ready() -> void:
	EventBus.level_completed.connect(_on_level_completed)
	var player: Node = get_tree().get_first_node_in_group("player")
	if player:
		var cam: Camera2D = player.get_node("Camera2D")
		cam.limit_left = camera_limits.position.x
		cam.limit_top = camera_limits.position.y
		cam.limit_right = camera_limits.end.x
		cam.limit_bottom = camera_limits.end.y
		cam.reset_smoothing()


func _on_level_completed(id: StringName) -> void:
	if id != level_id:
		return
	if not GameState.unlocked_levels.has(next_level):
		GameState.unlocked_levels.append(next_level)
	SaveManager.save_game()
	# Until the Haven hub exists (M2), the level restarts.
	await get_tree().create_timer(restart_delay).timeout
	get_tree().reload_current_scene()
