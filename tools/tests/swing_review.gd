extends Node
## Screenshots the 3-hit melee combo's swing effect into tools/tests/shots/swing_*.png. Not part of the game.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.save_path = "user://test_save.json"
	GameState.new_game()
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null  # keep this node alive across the scene change
	get_tree().change_scene_to_file("res://levels/level_01/level_01.tscn")
	await _wait(0.6)
	var player: Node = get_tree().get_first_node_in_group("player")
	player.global_position = Vector2(200, 0)
	player.camera.reset_smoothing()
	await _wait(0.5)
	for i in 3:
		player.get_node("Weapons").melee()
		await get_tree().process_frame
		await _shot("swing_%d" % (i + 1))
		await _wait(0.3)
	player.facing = -1
	await _wait(0.3)
	player.get_node("Weapons").melee()
	await get_tree().process_frame
	await _shot("swing_left")
	SaveManager.delete_save()
	print("SWING REVIEW DONE")


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tools/tests/shots/%s.png" % shot_name)
