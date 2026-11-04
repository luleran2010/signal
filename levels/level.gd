extends Node2D
## Level root: camera limits, checkpoint saves, and returning to Haven on completion.

@export var level_id: StringName = &"level_01"
@export var next_level: StringName = &"level_02"
@export var camera_limits: Rect2i = Rect2i(0, -200, 1632, 264)
## Seconds the "area cleared" message shows before returning to Haven.
@export var restart_delay: float = 2.5

var _player: Node


func _ready() -> void:
	GameState.current_level = level_id
	EventBus.level_completed.connect(_on_level_completed)
	EventBus.checkpoint_reached.connect(_on_checkpoint)
	_player = get_tree().get_first_node_in_group("player")
	if _player:
		var cam: Camera2D = _player.get_node("Camera2D")
		cam.limit_left = camera_limits.position.x
		cam.limit_top = camera_limits.position.y
		cam.limit_right = camera_limits.end.x
		cam.limit_bottom = camera_limits.end.y
		cam.reset_smoothing()


## Checkpoints bank everything collected so far.
func _on_checkpoint(_id: StringName) -> void:
	save_progress()


func save_progress() -> void:
	if _player:
		_player.sync_to_game_state()
	SaveManager.save_game()


func _on_level_completed(id: StringName) -> void:
	if id != level_id:
		return
	GameState.complete_level(level_id, next_level)
	save_progress()
	await get_tree().create_timer(restart_delay).timeout
	if is_inside_tree():
		SceneLoader.go_to_haven()
