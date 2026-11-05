extends Node
## Shared helpers for the automated smoke tests: checks, waits, input, placing the player,
## screenshots and writing the results file. Tests extend this script and override _run().

var results: Array[String] = []
var failures: int = 0
## Name of the results file written to tools/tests/shots/.
var results_name: String = "results"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.save_path = "user://test_save.json"
	SaveManager.delete_save()
	GameState.new_game()
	_start.call_deferred()


func _start() -> void:
	# Survive scene changes: this node stays under root but stops being the current scene.
	get_tree().current_scene = null
	await _run()
	_finish()


## Override in tests.
func _run() -> void:
	await get_tree().process_frame


func _finish() -> void:
	for r in results:
		print(r)
	print("FAILURES: %d" % failures)
	var f := FileAccess.open("res://tools/tests/shots/%s.txt" % results_name, FileAccess.WRITE)
	f.store_string("\n".join(results) + "\nFAILURES: %d\n" % failures)
	f.close()
	SaveManager.delete_save()
	await _wait(20.0)  # leave time to read the debugger output before quitting
	get_tree().quit(failures)


func _check(label: String, ok: bool, detail: String = "") -> void:
	results.append("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


## Waits until `cond` returns true or `timeout` seconds pass. Returns whether it became true.
func _wait_for(cond: Callable, timeout: float) -> bool:
	var t: float = 0.0
	while t < timeout:
		if cond.call():
			return true
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return cond.call()


func _open(path: String) -> Node:
	SceneLoader.change_to(path)
	await _wait(0.9)
	return get_tree().current_scene


func _scene_name() -> String:
	var s: Node = get_tree().current_scene
	return String(s.name) if s else "<none>"


func _player() -> Node:
	return get_tree().get_first_node_in_group("player")


func _place(x: float, y: float) -> void:
	var player: Node = _player()
	player.global_position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	player.camera.reset_smoothing()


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


func _hold(action: String, pressed: bool) -> void:
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("res://tools/tests/shots/%s.png" % shot_name)
