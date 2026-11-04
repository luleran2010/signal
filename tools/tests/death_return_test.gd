extends Node
## Checks that dying in a level returns the player to Haven with 1 health, no radiation and
## every pickup kept. Prints PASS/FAIL lines. Not part of the game.

var failures: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.save_path = "user://test_save.json"
	GameState.new_game()
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null  # keep this node alive across scene changes
	get_tree().change_scene_to_file("res://levels/level_01/level_01.tscn")
	await _wait(0.6)
	var player: Node = get_tree().get_first_node_in_group("player")
	player.collect("food", 3)
	player.collect("devices", 2)
	player.radiation.set_value(60.0)
	player.health.take_damage(99)
	await _wait(0.3)
	_check("still in the level during the death pause", get_tree().current_scene.name == "Level01", get_tree().current_scene.name)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tools/tests/shots/death_return_0.png")
	await _wait(2.0)
	var scene: Node = get_tree().current_scene
	_check("back in Haven", scene != null and scene.scene_file_path.ends_with("haven.tscn"), scene.scene_file_path if scene else "none")
	var p: Node = get_tree().get_first_node_in_group("player")
	_check("arrives with 1 health", p != null and p.health.current == 1, str(p.health.current) if p else "")
	_check("radiation cleared", p != null and p.radiation.value == 0.0, str(p.radiation.value) if p else "")
	_check("food kept", GameState.food == 3, str(GameState.food))
	_check("devices kept", GameState.devices == 2, str(GameState.devices))
	_check("saved", FileAccess.get_file_as_string(SaveManager.save_path).contains("\"player_hp\": 1"), "")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tools/tests/shots/death_return_1.png")
	SaveManager.delete_save()
	print("DEATH RETURN TEST: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))


func _check(label: String, ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
	print("%s  %s %s" % ["PASS" if ok else "FAIL", label, ("(" + detail + ")") if detail != "" else ""])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
