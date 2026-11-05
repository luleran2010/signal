extends "res://tools/tests/test_base.gd"
## Automated M3 smoke test: Act 1. Opens levels 2 to 4, checks their content, and drives each new
## mechanic: glow hound charge, spitter acid, ceiling crawler drop, crumbling span, falling debris,
## dark tunnels and lamps, the Brood Mother fight, the map fragment and the return to Haven.
## Uses its own save file. Screenshots go to tools/tests/shots/m3_*.

const T: float = 16.0


func _run() -> void:
	results_name = "m3_results"
	for n in [2, 3, 4]:
		var l: Resource = GameState.get_level(StringName("level_0%d" % n))
		_check("level %d has a scene" % n, l.scene_path != "" and ResourceLoader.exists(l.scene_path), l.scene_path)
	await _level_02()
	await _level_03()
	await _level_04()
	await _haven_after_act1()


func _level_02() -> void:
	GameState.unlocked_levels.assign([&"level_01", &"level_02"])
	var level: Node = await _open("res://levels/level_02/level_02.tscn")
	_check("level 2 opens", _scene_name() == "Level02", _scene_name())
	_check("level 2 has story and hidden intel", level.get_node("Intel").get_child_count() == 2)
	await _shot("m3_l2_01_start")
	# Glow hound: winds up, charges, then pants.
	var hound: Node = level.get_node("Enemies/Hound1")
	_place(hound.global_position.x - 70.0, 0.0)
	_check("hound winds up when the player is close", await _wait_for(func() -> bool: return hound.mode == 1, 2.0))
	await _shot("m3_l2_02_hound_glow")
	_check("hound charges after the wind-up", await _wait_for(func() -> bool: return hound.mode == 2, 1.5))
	_check("hound pants after the charge", await _wait_for(func() -> bool: return hound.mode == 3, 2.0))
	# Aiming down with S: straight down, or diagonally down with A/D held (on the ground too).
	var player: Node = _player()
	var aims: Array[Vector2] = []
	player.weapons.shot.connect(func(aim: Vector2) -> void: aims.append(aim))
	_place(4.0 * T, 0.0)
	await _wait(0.3)
	_hold("aim_down", true)
	player.call("_shoot")
	await _wait(0.3)
	_hold("move_right", true)
	player.call("_shoot")
	_hold("move_right", false)
	_hold("aim_down", false)
	await _wait(0.2)
	_check("S aims the gun straight down", aims.size() >= 1 and aims[0] == Vector2.DOWN, str(aims))
	_check("S + D aims diagonally down", aims.size() >= 2 and aims[1].x > 0.0 and aims[1].y > 0.0, str(aims))
	_place(30.0 * T, -40.0)  # out of the way on the house floor
	await _wait(0.3)
	await _shot("m3_l2_03_house")
	_place(80.0 * T, -40.0)
	await _wait(0.4)
	await _shot("m3_l2_04_raised")


func _level_03() -> void:
	var level: Node = await _open("res://levels/level_03/level_03.tscn")
	_check("level 3 opens", _scene_name() == "Level03", _scene_name())
	var player: Node = _player()
	# Spitter: acid adds radiation from range.
	var spitter: Node = level.get_node("Enemies/Spitter0")
	_place(spitter.global_position.x - 110.0, 0.0)
	var rad0: float = player.radiation.value
	var spat: bool = await _wait_for(func() -> bool: return player.radiation.value > rad0, 5.0)
	_check("spitter acid adds radiation", spat, "rad=%.1f" % player.radiation.value)
	await _shot("m3_l3_01_spitter")
	player.radiation.cure()
	# Falling debris on the climb.
	_place(21.0 * T, 0.0)
	var dropped: bool = await _wait_for(func() -> bool: return _count_named(level.get_node("Hazards"), "debris_rock") > 0, 4.0)
	_check("debris falls near the climb", dropped)
	await _shot("m3_l3_02_climb")
	# Crumbling span: the first piece gives way under the player.
	var span: Node = level.get_node("Terrain/Span1")
	_place(span.global_position.x + 16.0, span.global_position.y - 1.0)
	player.set_checkpoint(Vector2(79.0 * T, -192.0))
	await _wait(0.2)
	await _shot("m3_l3_03_span")
	var gone: bool = await _wait_for(func() -> bool: return span.get("_down") == true, 1.5)
	_check("span crumbles under the player", gone)
	await _wait(1.0)
	_place(102.0 * T, -192.0)
	await _wait(0.3)
	await _shot("m3_l3_04_deck_end")


func _level_04() -> void:
	var level: Node = await _open("res://levels/level_04/level_04.tscn")
	_check("level 4 opens", _scene_name() == "Level04", _scene_name())
	var player: Node = _player()
	_check("tunnels are dark", _count_type(level, "CanvasModulate") == 1)
	_check("player carries a lantern", player.has_node("Lantern"))
	await _shot("m3_l4_01_start")
	# Lamp switch.
	var lamp: Node = level.get_node("Lights/Lamp1")
	_place(lamp.global_position.x, 0.0)
	await _wait(0.2)
	_key("interact")
	await _wait(0.4)
	_check("E switches a lamp on", lamp.lit)
	await _shot("m3_l4_02_lamp")
	# Ceiling crawler drops when the player passes under it.
	var crawler: Node = level.get_node("Enemies/Crawler1")
	_place(crawler.global_position.x - 4.0, 0.0)
	_check("crawler drops on the player", await _wait_for(func() -> bool: return crawler.mode >= 2, 2.0))
	await _wait(0.2)
	await _shot("m3_l4_03_crawler")
	player.health.heal_full()
	# A crawler that drops into the glowing water dies.
	var swimmer: Node = level.get_node("Enemies/Crawler4")
	swimmer.global_position.x = 72.0 * T  # over open water, between the floats
	swimmer.call("_drop")
	var swimmer_ref: WeakRef = weakref(swimmer)  # the lambda must not hold the crawler once it dies
	swimmer = null
	var drowned: bool = await _wait_for(func() -> bool:
		var c: Object = swimmer_ref.get_ref()
		return c == null or (c as Node).is_queued_for_deletion(), 3.0)
	_check("crawler dies in glowing water", drowned)
	_check("other enemies don't die in it", is_instance_valid(level.get_node_or_null("Enemies/Husk1")))
	# Boss.
	await _boss(level)


func _boss(level: Node) -> void:
	var player: Node = _player()
	var boss: Node = level.get_node("Enemies/BroodMother")
	var hud: Node = level.get_node("HUD/HUD")
	var entry: Node = level.get_node("Gates/EntryGate")
	var rubble: Node = level.get_node("Gates/ExitRubble")
	_check("boss waits idle", boss.mode == 0)
	player.health.set_max(60)  # the test player tanks every hit so the fight can be forced
	_place(110.0 * T, 0.0)
	await _wait(0.6)
	_check("entering the arena closes the gate", entry.closed)
	_check("boss wakes", boss.mode != 0, "mode=%d" % boss.mode)
	_check("HUD shows the boss bar", hud.get("_boss_name") != "")
	_check("arena lamps switch on", level.get_node("Lights/ArenaLampA").lit)
	var called: bool = await _wait_for(func() -> bool: return boss.get("_rats").any(func(r: Variant) -> bool: return is_instance_valid(r)), 3.0)
	_check("screech calls ash rats", called)
	await _shot("m3_l4_04_boss")
	# Calling rats again after they all died must not fail (bug: freed rats in the list).
	for r in boss.get("_rats"):
		if is_instance_valid(r):
			r.get_node("Health").take_damage(99)
	await _wait(0.3)
	boss.call("_call_rats")
	await _wait(0.2)
	_check("rats can be called again after all died", boss.get("_rats").size() > 0)
	# Player on a ledge: she backs off instead of waiting underneath.
	var ledge: Node2D = level.get_node("Terrain/Ledge1")
	_place(ledge.global_position.x + 24.0, ledge.global_position.y - 1.0)
	boss.global_position.x = ledge.global_position.x + 24.0
	boss._set_mode(1, 6.0)
	await _wait(2.0)
	var gap: float = absf(boss.global_position.x - _player().global_position.x)
	_check("boss backs off from a player on a ledge", gap >= 70.0, "gap=%d" % gap)
	await _shot("m3_l4_04b_ledge")
	# Force the burrow attack: she must vanish, burst out of a burrow and charge into a wall.
	_place(120.0 * T, -48.0)
	boss._set_mode(3, 0.1)
	var under: bool = await _wait_for(func() -> bool: return boss.mode == 4 or boss.mode == 5, 1.5)
	_check("boss digs under the floor", under)
	var charging: bool = await _wait_for(func() -> bool: return boss.mode == 6, 3.0)
	_check("boss bursts out of a burrow and charges", charging, "x=%d" % boss.global_position.x)
	await _shot("m3_l4_05_boss_charge")
	var stunned: bool = await _wait_for(func() -> bool: return boss.mode == 7, 4.0)
	_check("charging into a wall stuns her", stunned)
	boss.health.take_damage(boss.health.max_health / 2 + 1)
	_check("boss rages below half health", boss.is_raging())
	var rats: Array = boss.get("_rats").duplicate()
	boss.health.take_damage(boss.health.max_health)
	await _wait(0.8)
	_check("boss defeated opens the rubble", not rubble.closed)
	_check("called rats die with her", not rats.any(func(r: Variant) -> bool: return is_instance_valid(r) and not r.is_queued_for_deletion()))
	await _shot("m3_l4_06_boss_down")
	# Map fragment and exit.
	_place(139.0 * T, 0.0)
	await _wait(0.4)
	_check("map fragment collected", GameState.has_intel(&"doc_l04_map"))
	_place(148.0 * T, 0.0)
	await _wait(0.3)
	_key("interact")
	await _wait(4.0)
	_check("level 4 returns to Haven", _scene_name() == "Haven", _scene_name())
	_check("level 4 cleared, level 5 unlocked", GameState.is_cleared(&"level_04") and GameState.is_unlocked(&"level_05"))


func _haven_after_act1() -> void:
	GameState.cleared_levels.assign([&"level_01", &"level_02", &"level_03", &"level_04"])
	var haven: Node = get_tree().current_scene
	var archive: Node = haven.get_node("UI/ArchivePanel")
	_place(430.0, 0.0)
	await _wait(0.25)
	_key("interact")
	await _wait(0.4)
	var docs: Array[Resource] = GameState.collected_documents()
	_check("archive lists the map fragment", docs.any(func(d: Resource) -> bool: return d.id == &"doc_l04_map"))
	var map_index: int = docs.find(GameState.get_document(&"doc_l04_map"))
	archive.call("_activate", map_index)
	await _wait(0.3)
	_check("the map fragment has its picture", archive.get("_reader_image").texture != null)
	await _shot("m3_h_01_map_reader")
	archive.call("_on_cancel")
	archive.call("_on_cancel")
	await _wait(0.3)
	var mech: Node = haven.get_node("Interactables/Mechanic")
	mech.talk()
	_check("residents speak about Act 1's end", mech.get("_line") == tr("NPC_MECHANIC_4"), mech.get("_line"))
	_place(358.0, 0.0)
	await _wait(0.3)
	await _shot("m3_h_02_mechanic")
	_check("radio room moves to Act 2", haven.call("_current_act") == 2)
	# Workshop: devices into ammo (last row of the list).
	GameState.devices = 2
	GameState.ammo = 10
	var workshop: Node = haven.get_node("UI/WorkshopPanel")
	_place(296.0, 0.0)
	await _wait(0.25)
	_key("interact")
	await _wait(0.4)
	workshop.call("_on_focus", GameState.data.upgrades.size())
	await _wait(0.1)
	await _shot("m3_h_03_workshop_ammo")
	workshop.call("_activate", GameState.data.upgrades.size())
	await _wait(0.2)
	_check("workshop turns a device into ammo", GameState.devices == 1 and GameState.ammo == 16, "dev=%d ammo=%d" % [GameState.devices, GameState.ammo])
	_check("Haven player gets the new ammo", _player().weapons.ammo == 16, "ammo=%d" % _player().weapons.ammo)
	GameState.ammo = GameState.max_ammo()
	_check("no crafting past the carry limit", not GameState.craft_ammo() and GameState.devices == 1)
	workshop.call("_on_cancel")


## Children of `parent` instanced from the scene file `scene_name`.tscn (spawned nodes get @-names).
func _count_named(parent: Node, scene_name: String) -> int:
	var n: int = 0
	for c in parent.get_children():
		if c.scene_file_path.get_file() == scene_name + ".tscn" and not c.is_queued_for_deletion():
			n += 1
	return n


func _count_type(parent: Node, type_name: String) -> int:
	var n: int = 0
	for c in parent.get_children():
		if c.get_class() == type_name:
			n += 1
	return n
