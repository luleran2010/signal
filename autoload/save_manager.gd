extends Node
## Saves GameState as JSON in user://.
## GameState is fetched at runtime (not by its global name) so this script
## parses even when the editor loads it before the autoloads are registered.

const SAVE_PATH := "user://save.json"

@onready var _game_state = get_node("/root/GameState")


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_game_state.to_dict(), "\t"))


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if data is Dictionary:
		_game_state.from_dict(data)
		return true
	return false
