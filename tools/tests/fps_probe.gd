extends "res://tools/tests/test_base.gd"
## Frame-rate probe: measures fps in each Act 1 level, and in level 4 with its lights switched off,
## to find what costs frames. Results in tools/tests/shots/fps_results.txt.


func _run() -> void:
	results_name = "fps_results"
	for n in [1, 2, 3, 4]:
		await _open("res://levels/level_0%d/level_0%d.tscn" % [n, n])
		await _wait(2.0)
		_check("level %d fps" % n, true, "fps=%d" % Performance.get_monitor(Performance.TIME_FPS))
	var level: Node = get_tree().current_scene
	for l in _all(level, "PointLight2D"):
		l.enabled = false
	await _wait(2.0)
	_check("level 4, lights off", true, "fps=%d" % Performance.get_monitor(Performance.TIME_FPS))
	for c in _all(level, "CanvasModulate"):
		c.visible = false
	await _wait(2.0)
	_check("level 4, no darkness", true, "fps=%d" % Performance.get_monitor(Performance.TIME_FPS))
	_check("vsync / max fps", true, "vsync=%d max=%d" % [DisplayServer.window_get_vsync_mode(), Engine.max_fps])


func _all(node: Node, type_name: String) -> Array[Node]:
	var out: Array[Node] = []
	for c in node.get_children():
		if c.get_class() == type_name:
			out.append(c)
		out.append_array(_all(c, type_name))
	return out
