extends Node2D
## Level root: camera limits, checkpoint saves, darkness, and returning to Haven on completion or death.

const LightTexture = preload("res://levels/objects/light_texture.gd")

@export var level_id: StringName = &"level_01"
@export var next_level: StringName = &"level_02"
@export var camera_limits: Rect2i = Rect2i(0, -200, 1632, 264)
## Seconds the "area cleared" message shows before returning to Haven.
@export var restart_delay: float = 2.5
## Seconds the player lies dead before the fade back to Haven.
@export var death_delay: float = 1.2
## Health the player arrives in Haven with after dying (radiation is cleared, pickups are kept).
@export var death_return_hp: int = 3
## Background loop from audio/sfx/. Storms and dock water ask for their own, which win.
@export var ambience: StringName = &"ambience_wind_loop"
## Music track from audio/music/; empty uses the track for this level's act.
@export var music: StringName = &""

@export_group("Darkness")
## Dark levels tint everything with `darkness`; only lamps and the player's lantern light it.
@export var dark: bool = false
@export var darkness: Color = Color(0.13, 0.13, 0.17)
@export var lantern_radius: int = 56
@export var lantern_color: Color = Color("e8b96e")

var _player: Node


func _ready() -> void:
	GameState.current_level = level_id
	AudioManager.set_ambience(ambience, 0)
	MusicManager.play_scene_track(music if music != &"" else _act_track())
	EventBus.level_completed.connect(_on_level_completed)
	EventBus.checkpoint_reached.connect(_on_checkpoint)
	EventBus.player_died.connect(_on_player_died)
	_player = get_tree().get_first_node_in_group("player")
	if _player:
		var cam: Camera2D = _player.get_node("Camera2D")
		cam.limit_left = camera_limits.position.x
		cam.limit_top = camera_limits.position.y
		cam.limit_right = camera_limits.end.x
		cam.limit_bottom = camera_limits.end.y
		cam.reset_smoothing()
	if dark:
		_make_dark()


func _make_dark() -> void:
	var cm := CanvasModulate.new()
	cm.color = darkness
	add_child(cm)
	if _player:
		var lantern := PointLight2D.new()
		lantern.name = "Lantern"
		lantern.texture = LightTexture.make(lantern_radius)
		lantern.color = lantern_color
		lantern.position = Vector2(0.0, -16.0)
		_player.add_child(lantern)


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


## Out of health: everything picked up is kept; back to Haven with little health and no radiation.
func _on_player_died() -> void:
	if _player:
		_player.sync_to_game_state()  # keeps the ammo count
	GameState.player_hp = death_return_hp
	GameState.player_rad = 0.0
	SaveManager.save_game()
	await get_tree().create_timer(death_delay).timeout
	if is_inside_tree():
		SceneLoader.go_to_haven()


func _act_track() -> StringName:
	var data: Resource = GameState.get_level(level_id)
	return MusicManager.track_for_act(data.act if data else 1)
