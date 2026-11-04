extends Node
## Takes review screenshots of Haven and Level 1 art into tools/tests/shots/art_*.png. Not part of the game.

const SPOTS_HAVEN: Array[float] = [100.0, 300.0, 520.0]
const SPOTS_LEVEL: Array[Vector2] = [Vector2(660, -40), Vector2(790, 0), Vector2(1400, 0), Vector2(1600, -2)]
const PANELS: Array[StringName] = [&"clinic", &"workshop", &"archive", &"map"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.save_path = "user://test_save.json"
	GameState.new_game()
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://levels/haven/haven.tscn")
	await _wait(0.6)
	for i in SPOTS_HAVEN.size():
		_place(SPOTS_HAVEN[i], 0.0)
		await _wait(0.5)
		await _shot("art_haven_%d" % i)
	# Panels with some content in them.
	GameState.food = 7
	GameState.devices = 5
	GameState.player_hp = 3
	GameState.player_rad = 40.0
	GameState.add_intel(&"doc_l01_log")
	GameState.add_intel(&"doc_l01_letter")
	var haven: Node = get_tree().current_scene
	for action in PANELS:
		haven._on_interact(action)
		await _wait(0.4)
		await _shot("art_panel_%s" % action)
		if action == &"archive":
			haven.get_node("UI/ArchivePanel")._activate(0)
			await _wait(0.3)
			await _shot("art_panel_reader")
			haven.get_node("UI/ArchivePanel")._on_cancel()
		haven.panels[action].close()
		await _wait(0.2)
	get_tree().change_scene_to_file("res://levels/level_01/level_01.tscn")
	await _wait(0.6)
	var player: Node = _player()
	player.radiation.set_value(80.0)
	player.health.take_damage(2)
	for i in SPOTS_LEVEL.size():
		_place(SPOTS_LEVEL[i].x, SPOTS_LEVEL[i].y)
		await _wait(0.6)
		await _shot("art_level_%d" % i)
	SaveManager.delete_save()
	print("ART REVIEW DONE")


func _player() -> Node:
	return get_tree().get_first_node_in_group("player")


func _place(x: float, y: float) -> void:
	var p: Node = _player()
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO
	p.camera.reset_smoothing()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tools/tests/shots/%s.png" % shot_name)
