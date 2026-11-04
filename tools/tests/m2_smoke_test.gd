extends Node
## Automated M2 smoke test: one full loop Title -> Haven -> Level 1 -> Haven with simulated input.
## Checks the clinic, workshop, archive, route map, intel, checkpoint saving, completion,
## save/load and the pause menu. Uses its own save file. Screenshots go to tools/tests/shots/m2_*.

const T: float = 16.0

var results: Array[String] = []
var failures: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.save_path = "user://test_save.json"
	SaveManager.delete_save()
	GameState.new_game()
	_start.call_deferred()


func _start() -> void:
	# Survive scene changes: this node stays under root but stops being the current scene.
	get_tree().current_scene = null
	_run()


func _run() -> void:
	SceneLoader.go_to_title()
	await _wait(1.0)
	await _shot("m2_01_title")
	_check("title screen opens", _scene_name() == "Title", _scene_name())
	_key("ui_accept")  # New game is the first button when there is no save
	await _wait(1.0)
	_check("new game goes to Haven", _scene_name() == "Haven", _scene_name())
	_check("new game writes a save", SaveManager.has_save(), "")
	var haven: Node = get_tree().current_scene
	var player: Node = _player()
	_check("no combat in Haven", player.combat_enabled == false, "")
	await _shot("m2_02_haven")

	# Clinic: treatment
	GameState.food = 10
	GameState.player_hp = 2
	GameState.player_rad = 40.0
	EventBus.progress_changed.emit()
	await _wait(0.1)
	_check("Haven player loads carried health", player.health.current == 2, "hp=%d" % player.health.current)
	await _use_at(160.0)
	_check("clinic panel opens", haven.get_node("UI/ClinicPanel").visible, "")
	_check("player locked while panel open", player.state == 4, "state=%d" % player.state)
	await _shot("m2_03_clinic")
	_key("ui_accept")
	await _wait(0.2)
	_check("treatment restores health", player.health.current == player.health.max_health, "hp=%d" % player.health.current)
	_check("treatment clears radiation", player.radiation.value == 0.0, "rad=%.1f" % player.radiation.value)
	_check("treatment costs food", GameState.food == 10 - GameState.data.treatment_cost, "food=%d" % GameState.food)
	_key("ui_down")
	await _wait(0.1)
	var cures0: int = GameState.cure_doses
	_key("ui_accept")
	await _wait(0.2)
	_check("cure dose bought", GameState.cure_doses == cures0 + 1, "%d -> %d" % [cures0, GameState.cure_doses])
	_key("ui_cancel")
	await _wait(0.2)
	_check("Esc closes panel and frees player", not haven.get_node("UI/ClinicPanel").visible and player.state == 0, "")

	# Workshop: max health
	GameState.devices = 4
	await _use_at(296.0)
	_key("ui_down")  # health is the second upgrade
	await _wait(0.1)
	await _shot("m2_04_workshop")
	_key("ui_accept")
	await _wait(0.2)
	_check("upgrade bought", GameState.upgrade_tier(&"health") == 1 and GameState.devices == 0, "tier=%d dev=%d" % [GameState.upgrade_tier(&"health"), GameState.devices])
	_check("upgrade applies to player", player.health.max_health == 6, "max=%d" % player.health.max_health)
	_key("ui_cancel")
	await _wait(0.2)

	# Archive is empty, map shows level 1 only
	await _use_at(430.0)
	_check("archive empty at start", haven.get_node("UI/ArchivePanel").list_box.get_child_count() == 0, "")
	_key("ui_cancel")
	await _wait(0.2)
	await _use_at(32.0)
	await _shot("m2_05_map")
	var list: Node = haven.get_node("UI/MapPanel").list_box
	_check("map lists 10 routes, only level 1 open", list.get_child_count() == 10 and not list.get_child(0).disabled and list.get_child(1).disabled, "")
	_key("ui_accept")
	await _wait(1.2)
	_check("gate leads to Level 1", _scene_name() == "Level01", _scene_name())
	_check("current level set", GameState.current_level == &"level_01", str(GameState.current_level))

	# Level 1: carried state and intel
	player = _player()
	_check("level player keeps upgraded health", player.health.max_health == 6, "max=%d" % player.health.max_health)
	_place(player, 1136.0, -80.0)
	await _wait(0.4)
	_check("story intel collected", GameState.has_intel(&"doc_l01_log"), "")
	await _shot("m2_06_intel_toast")
	_place(player, 248.0, -64.0)
	await _wait(0.4)
	_check("hidden intel collected", GameState.has_intel(&"doc_l01_letter"), "")

	# Checkpoint saves to disk
	SaveManager.delete_save()
	GameState.food = 7
	_place(player, 776.0, 0.0)
	await _wait(0.4)
	var saved: String = FileAccess.get_file_as_string(SaveManager.save_path)
	_check("checkpoint saves intel and food", saved.contains("doc_l01_log") and saved.contains("\"food\": 7"), "")

	# Pause menu -> Return to Haven, then back out through the gate
	_key("pause")
	await _wait(0.2)
	_check("pause stops the game", get_tree().paused, "")
	await _shot("m2_07_pause")
	_key("ui_down")
	await _wait(0.1)
	_key("ui_accept")
	await _wait(1.2)
	_check("pause menu returns to Haven", _scene_name() == "Haven" and not get_tree().paused, _scene_name())
	await _use_at(32.0)
	_key("ui_accept")
	await _wait(1.2)
	player = _player()
	_check("intel does not respawn", get_tree().current_scene.get_node("Intel").get_child_count() == 0 or _alive_intel() == 0, "")

	# Exit -> back to Haven, next level unlocked
	get_tree().current_scene.set("restart_delay", 0.5)
	_place(player, 1600.0, -2.0)
	await _wait(0.3)
	_key("interact")
	await _wait(2.0)
	_check("level exit returns to Haven", _scene_name() == "Haven", _scene_name())
	_check("level 1 marked cleared", GameState.is_cleared(&"level_01"), "")
	_check("level 2 unlocked", GameState.is_unlocked(&"level_02"), "")

	# Archive reader
	haven = get_tree().current_scene
	await _use_at(430.0)
	_check("archive lists both documents", haven.get_node("UI/ArchivePanel").list_box.get_child_count() == 2, "")
	_key("ui_accept")
	await _wait(0.2)
	await _shot("m2_08_archive_reader")
	_key("ui_cancel")
	await _wait(0.1)
	_key("ui_cancel")
	await _wait(0.2)

	# NPC lines change after clearing a level
	var medic: Node = haven.get_node("Interactables/Medic")
	medic.talk()
	_check("NPC line advances with progress", medic._line == tr("NPC_MEDIC_1"), medic._line)
	await _shot("m2_09_npc")

	# Save / load round trip
	var before: Dictionary = GameState.to_dict()
	SaveManager.save_game()
	GameState.new_game()
	SaveManager.load_game()
	_check("save/load round trip", JSON.stringify(before) == JSON.stringify(GameState.to_dict()), "")

	SaveManager.delete_save()
	print("\n=== M2 SMOKE TEST ===")
	for r in results:
		print(r)
	print("FAILURES: %d" % failures)
	var f := FileAccess.open("res://tools/tests/shots/m2_results.txt", FileAccess.WRITE)
	f.store_string("\n".join(results) + "\nFAILURES: %d\n" % failures)
	f.close()
	if OS.get_environment("SIGNAL_TEST_QUIT") == "1":
		get_tree().quit(failures)


# --- Helpers ------------------------------------------------------------

func _scene_name() -> String:
	var s: Node = get_tree().current_scene
	return String(s.name) if s else "<none>"


func _player() -> Node:
	return get_tree().get_first_node_in_group("player")


func _alive_intel() -> int:
	var n: int = 0
	for c in get_tree().current_scene.get_node("Intel").get_children():
		if not c.is_queued_for_deletion():
			n += 1
	return n


func _place(player: Node, x: float, y: float) -> void:
	player.global_position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	player.camera.reset_smoothing()


## Walks the Haven player to `x` and presses interact there.
func _use_at(x: float) -> void:
	_place(_player(), x, 0.0)
	await _wait(0.25)
	_key("interact")
	await _wait(0.35)


func _key(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)


func _check(label: String, ok: bool, detail: String) -> void:
	results.append("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("res://tools/tests/shots/%s.png" % shot_name)
