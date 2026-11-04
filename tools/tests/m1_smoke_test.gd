extends Node
## Automated M1 smoke test: drives the player through Level 1 with simulated input,
## checks core mechanics and saves screenshots to tools/tests/shots/. Not part of the game.

const LEVEL: PackedScene = preload("res://levels/level_01/level_01.tscn")
const T: float = 16.0

var level: Node
var player: CharacterBody2D
var results: Array[String] = []
var failures: int = 0
var completed: bool = false


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	GameState.new_game()
	level = LEVEL.instantiate()
	add_child(level)
	level.set("restart_delay", 9999.0)
	player = get_tree().get_first_node_in_group("player")
	EventBus.level_completed.connect(func(_id: StringName) -> void: completed = true)
	_run.call_deferred()


func _run() -> void:
	await _wait(0.5)
	await _shot("01_start")
	var x0: float = player.global_position.x

	_hold("move_right", true)
	await _wait(0.8)
	_check("walks right", player.global_position.x > x0 + 50.0, "dx=%.1f" % (player.global_position.x - x0))
	_hold("jump", true)
	await _wait(0.25)
	_hold("jump", false)
	_check("jumps", player.global_position.y < -20.0, "y=%.1f" % player.global_position.y)
	await _wait(0.6)
	_hold("move_right", false)
	_check("lands", player.is_on_floor(), "")

	# Single-target: one swing and one bullet each hit only one of two stacked husks
	_place(4.0 * T, 0.0)
	player.facing = 1
	await _wait(0.2)
	var pair: Array[Node2D] = [_spawn_husk(player.global_position.x + 20.0), _spawn_husk(player.global_position.x + 21.0)]
	await _wait(0.1)
	_tap("melee")
	await _wait(0.3)
	_check("melee hits one enemy", _hp_lost(pair) == 1, "hp lost %d" % _hp_lost(pair))
	_place(1.0 * T, 0.0)
	player.facing = 1
	await _wait(0.6)
	var lost_before: int = _hp_lost(pair)
	_tap("shoot")
	await _wait(0.5)
	_check("bullet hits one enemy", _hp_lost(pair) - lost_before == 1, "hp lost %d" % (_hp_lost(pair) - lost_before))
	for h in pair:
		if is_instance_valid(h):
			h.queue_free()
	# A rat right in front of the player dies to one swing (rats are small)
	_place(4.0 * T, 0.0)
	player.facing = 1
	await _wait(0.4)
	var rat: Node2D = load("res://enemies/ash_rat/ash_rat.tscn").instantiate()
	rat.position = Vector2(player.global_position.x + 16.0, 0.0)
	rat.set("move_speed", 0.0)
	rat.set("chase_speed", 0.0)
	rat.set("drop_chance", 0.0)
	level.add_child(rat)
	await _wait(0.1)
	_tap("melee")
	await _wait(0.3)
	_check("melee reaches a rat", not is_instance_valid(rat), "")

	# Melee vs rats
	_place(26.0 * T, 0.0)
	await _wait(0.6)
	await _shot("02_rats")
	var rats_before: int = _count_enemies()
	player.health.heal_full()
	for i in 14:
		_tap("melee")
		await _wait(0.2)
	_check("melee kills rats", _count_enemies() < rats_before, "%d -> %d" % [rats_before, _count_enemies()])
	await _shot("03_after_melee")

	# Radiation pool and cure
	_place(41.0 * T, 16.0)
	await _wait(2.0)
	var rad: float = player.radiation.value
	_check("radiation rises in pool", rad > 20.0, "rad=%.1f" % rad)
	await _shot("04_radiation")
	_place(6.0 * T, 0.0)  # empty start area, away from enemies
	await _wait(0.3)
	player.health.heal_full()
	player.health.take_damage(1)
	var hp_hurt: int = player.health.current
	_tap("use_cure")
	await _wait(0.1)
	_check("cure at >=50% radiation clears it", player.radiation.value < 1.0, "rad=%.1f" % player.radiation.value)
	_check("...and does not heal", player.health.current == hp_hurt, "%d -> %d" % [hp_hurt, player.health.current])
	player.radiation.add(20.0)
	_tap("use_cure")
	await _wait(0.1)
	_check("cure below 50% heals 1", player.health.current == hp_hurt + 1, "%d -> %d" % [hp_hurt, player.health.current])
	_check("...and clears radiation", player.radiation.value < 1.0, "rad=%.1f" % player.radiation.value)
	player.health.heal_full()
	var hp_before_rad: int = player.health.current
	_place(41.0 * T, 16.0)
	await _wait(3.6)
	_check("full radiation bar costs 1 health", player.health.current == hp_before_rad - 1, "%d -> %d" % [hp_before_rad, player.health.current])
	player.radiation.cure()

	# Shooting a husk (and its radiation burst)
	var target: Node2D = level.get_node("Enemies/Husk1")
	var ammo_pickup: Node = level.get_node_or_null("Pickups/Ammo2")
	if ammo_pickup:
		ammo_pickup.queue_free()
	player.health.heal_full()
	# Stand on whichever side of the husk is solid ground (GroundMid spans tiles 46-60).
	var hx: float = target.global_position.x
	var side: int = -1 if hx - 64.0 > 46.0 * T + 8.0 else 1
	_place(hx + side * 64.0 - 8.0, 0.0)
	player.facing = -side
	await _wait(0.3)
	var ammo0: int = player.weapons.ammo
	var husks_before: int = _count_enemies()
	_hold("shoot", true)
	await _wait(1.6)
	_hold("shoot", false)
	_check("pistol uses ammo", player.weapons.ammo < ammo0, "%d -> %d" % [ammo0, player.weapons.ammo])
	_check("bullets kill husk", _count_enemies() < husks_before, "%d -> %d" % [husks_before, _count_enemies()])
	await _wait(0.05)
	await _shot("05_husk_burst")

	# Pit: back to checkpoint with one damage
	player.set_checkpoint(Vector2(48.0 * T + 8.0, 0.0))
	player.health.heal_full()
	var hp0: int = player.health.current
	_place(23.0 * T, -8.0)
	await _wait(1.2)
	_check("pit respawns at checkpoint", absf(player.global_position.x - (48.0 * T + 8.0)) < 24.0, "x=%.1f" % player.global_position.x)
	_check("pit costs one health", player.health.current == hp0 - 1, "%d -> %d" % [hp0, player.health.current])

	# A stack of rats that loses the player spreads out instead of moving as one
	var stack: Array[Node2D] = []
	for i in 4:
		var r: Node2D = load("res://enemies/ash_rat/ash_rat.tscn").instantiate()
		r.position = Vector2(300.0, 0.0)
		r.set("drop_chance", 0.0)
		level.add_child(r)
		stack.append(r)
	_place(15.0 * T, 0.0)
	await _wait(0.4)
	_place(2.0 * T, 0.0)
	await _wait(3.0)
	var xs: Array[float] = []
	for r in stack:
		if is_instance_valid(r):
			xs.append(r.global_position.x)
	var spread: float = xs.max() - xs.min() if xs.size() > 1 else 0.0
	_check("rats spread out after losing the player", spread > 12.0, "spread=%.1f px" % spread)
	for r in stack:
		if is_instance_valid(r):
			r.queue_free()
	player.health.heal_full()

	# Enemies can't walk into the exit
	var walker: Node2D = load("res://enemies/husk/husk.tscn").instantiate()
	walker.position = Vector2(1530.0, 0.0)
	walker.set("direction", 1)
	walker.set("detect_range", 0.0)
	level.add_child(walker)
	await _wait(3.0)
	var exit_left: float = level.get_node("LevelExit").global_position.x + 48.0 - 60.0
	_check("enemy stays out of the exit", walker.global_position.x < exit_left, "x=%.1f exit art from %.1f" % [walker.global_position.x, exit_left])
	walker.queue_free()

	# Upper route and exit
	_place(70.0 * T, -4.0 * T)
	await _wait(0.5)
	await _shot("06_upper")
	_place(98.0 * T, 0.0)
	_hold("move_right", true)
	await _wait(0.6)
	_hold("move_right", false)
	await _wait(0.3)
	_check("exit waits for interact", not completed, "")
	await _tap("interact")
	await _wait(0.2)
	_check("exit completes level on E", completed, "")
	await _wait(0.3)
	await _shot("07_exit")

	print("\n=== M1 SMOKE TEST ===")
	for r in results:
		print(r)
	print("FAILURES: %d" % failures)
	var f := FileAccess.open("res://tools/tests/shots/results.txt", FileAccess.WRITE)
	f.store_string("\n".join(results) + "\nFAILURES: %d\n" % failures)
	f.close()
	if OS.get_environment("SIGNAL_TEST_QUIT") == "1":
		get_tree().quit(failures)


func _check(label: String, ok: bool, detail: String) -> void:
	results.append("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _place(x: float, y: float) -> void:
	player.global_position = Vector2(x + 8.0, y)
	player.velocity = Vector2.ZERO
	player.camera.reset_smoothing()


func _spawn_husk(x: float) -> Node2D:
	var h: Node2D = load("res://enemies/husk/husk.tscn").instantiate()
	h.position = Vector2(x, 0.0)
	h.set("move_speed", 0.0)
	h.set("chase_speed", 0.0)
	h.set("knockback_resistance", 1.0)
	level.add_child(h)
	return h


func _hp_lost(husks: Array[Node2D]) -> int:
	var lost: int = 0
	for h in husks:
		lost += 3 - (h.health.current if is_instance_valid(h) else 0)
	return lost


func _count_enemies() -> int:
	var n: int = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_queued_for_deletion():
			n += 1
	return n


func _hold(action: String, pressed: bool) -> void:
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _tap(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("res://tools/tests/shots/%s.png" % shot_name)
