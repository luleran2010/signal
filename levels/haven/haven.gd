extends Node2D
## Haven hub: walkable street with the gate (route map), clinic, workshop, archive and radio room.
## Interactables emit an action; this script opens the matching panel and locks the player meanwhile.

@export var camera_limits: Rect2i = Rect2i(-16, -152, 672, 180)

var _open_panel: Control = null

@onready var player = $Player
@onready var interactables: Node = $Interactables
@onready var panels: Dictionary = {
	&"map": $UI/MapPanel,
	&"clinic": $UI/ClinicPanel,
	&"workshop": $UI/WorkshopPanel,
	&"archive": $UI/ArchivePanel,
}


func _ready() -> void:
	AudioManager.set_ambience(&"ambience_haven_loop", 0)
	MusicManager.play_scene_track(&"music_haven")
	GameState.current_level = &""
	player.combat_enabled = false
	var cam: Camera2D = player.get_node("Camera2D")
	cam.limit_left = camera_limits.position.x
	cam.limit_top = camera_limits.position.y
	cam.limit_right = camera_limits.end.x
	cam.limit_bottom = camera_limits.end.y
	cam.reset_smoothing()
	for node in interactables.get_children():
		if node.has_signal("interacted"):
			node.interacted.connect(_on_interact)
	for panel: Control in panels.values():
		panel.closed.connect(_on_panel_closed)
	$UI/MapPanel.level_chosen.connect(_on_level_chosen)
	# In Haven, GameState is the source of truth: purchases reload the player,
	# and anything the player changes (a cure dose) is written straight back.
	EventBus.progress_changed.connect(func() -> void: player.inventory.apply_game_state())
	player.stats_changed.connect(func(_s: Dictionary) -> void: player.sync_to_game_state())
	SaveManager.save_game()


func _on_interact(action: StringName) -> void:
	if _open_panel != null:
		return
	if action == &"radio":
		AudioManager.play(&"transmitter_signal")
		EventBus.toast.emit(tr("RADIO_ACT_%d" % _current_act()))
		return
	var panel: Control = panels.get(action)
	if panel == null:
		return
	_open_panel = panel
	player.lock_controls()
	_set_interactables(false)
	panel.open()


func _on_panel_closed() -> void:
	_open_panel = null
	player.unlock_controls()
	_set_interactables(true)


func _set_interactables(value: bool) -> void:
	for node in interactables.get_children():
		node.set("enabled", value)


func _on_level_chosen(level_id: StringName) -> void:
	var level: Resource = GameState.get_level(level_id)
	GameState.start_level(level_id)
	SaveManager.save_game()
	SceneLoader.change_to(level.scene_path)


## Act 1 until level 4 is cleared, act 2 until level 8, then act 3.
func _current_act() -> int:
	if GameState.is_cleared(&"level_08"):
		return 3
	if GameState.is_cleared(&"level_04"):
		return 2
	return 1
