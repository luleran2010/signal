extends Node
## Saves GameState as JSON in user://. Written on returning to Haven and at checkpoints.
## GameState is fetched at runtime (not by its global name) so this script
## parses even when the editor loads it before the autoloads are registered.

## Tests point this at a separate file so they never touch the real save.
var save_path: String = "user://save_dev.json" if OS.is_debug_build() else "user://save.json"

@onready var _game_state = get_node("/root/GameState")


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save_game() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_game_state.to_dict(), "\t"))
	else:
		push_error("SaveManager: could not write %s" % save_path)


func load_game() -> bool:
	if not has_save():
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if data is Dictionary:
		_game_state.from_dict(data)
		return true
	push_warning("SaveManager: save file is unreadable, starting fresh")
	return false


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
