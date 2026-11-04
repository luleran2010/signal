extends Node
## Screenshots enemy death animations into tools/tests/shots/death_*.png. Not part of the game.

const RAT: PackedScene = preload("res://enemies/ash_rat/ash_rat.tscn")
const HUSK: PackedScene = preload("res://enemies/husk/husk.tscn")
const TIMES: Array[float] = [0.05, 0.12, 0.12, 0.12, 0.15, 0.2, 0.3, 0.3]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.save_path = "user://test_save.json"
	GameState.new_game()
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null  # keep this node alive across the scene change
	get_tree().change_scene_to_file("res://levels/level_01/level_01.tscn")
	await _wait(0.6)
	var level: Node = get_tree().current_scene
	var player: Node = get_tree().get_first_node_in_group("player")
	player.global_position = Vector2(1400, 0)
	player.camera.reset_smoothing()
	player.lock_controls()
	var rat: Node2D = RAT.instantiate()
	rat.position = Vector2(1460, -4)
	var husk: Node2D = HUSK.instantiate()
	husk.position = Vector2(1520, -4)
	level.add_child(rat)
	level.add_child(husk)
	await _wait(0.4)
	rat.health.take_damage(99)
	husk.health.take_damage(99)
	for i in TIMES.size():
		await _wait(TIMES[i])
		await _shot("death_%d" % i)
	SaveManager.delete_save()
	print("DEATH REVIEW DONE")


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tools/tests/shots/%s.png" % shot_name)
