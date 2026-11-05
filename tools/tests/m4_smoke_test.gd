extends "res://tools/tests/test_base.gd"
## Automated M4 smoke test: Acts 2 and 3. Starts with the Kiln raiders and the new guns in a test
## arena, then opens each Act 2 and 3 level and drives its new mechanics and boss.
## Uses its own save file. Screenshots go to tools/tests/shots/m4_*.

const T: float = 16.0
const ARENA := "res://tools/tests/arenas/raider_arena.tscn"


func _run() -> void:
	results_name = "m4_results"
	await _raiders_and_guns()
	for n in [5, 6, 7, 8]:
		var l: Resource = GameState.get_level(StringName("level_0%d" % n))
		_check("level %d has a scene" % n, l.scene_path != "" and ResourceLoader.exists(l.scene_path), l.scene_path)
	await _level_05()
	await _level_06()
	await _level_07()
	await _level_08()
	_act2_story()
	await _haven_act2()
	for n in [9, 10]:
		var l3: Resource = GameState.get_level(StringName("level_%02d" % n))
		_check("level %d has a scene" % n, l3.scene_path != "" and ResourceLoader.exists(l3.scene_path), l3.scene_path)
	await _level_09()
	await _level_10_and_ending()


## Gives the player plenty of health so a test sequence can't end in a trip back to Haven.
func _tough_player() -> Node:
	var player: Node = _player()
	player.health.set_max(99)
	return player


func _raiders_and_guns() -> void:
	var arena: Node = await _open(ARENA)
	_check("raider arena opens", _scene_name() == "RaiderArena", _scene_name())
	var player: Node = _tough_player()
	# These checks need enemies that keep watching; attention is tested on its own at the end.
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set("_focus_limit", 999.0)
	# Guns: pick up the shotgun and rifle, cycle, check pellets and damage.
	_place(4.0 * T, 0.0)
	await _wait(0.3)
	_check("shotgun pickup adds the shotgun", GameState.has_weapon(&"shotgun"))
	_check("the new gun goes in hand", player.weapons.weapon.id == &"shotgun", str(player.weapons.weapon.id))
	_place(6.0 * T, 0.0)
	await _wait(0.3)
	_check("rifle pickup adds the rifle", GameState.has_weapon(&"rifle"))
	player.weapons.cycle_weapon()
	_check("switching cycles to the next owned gun", player.weapons.weapon.id == &"pistol", str(player.weapons.weapon.id))
	player.weapons.cycle_weapon()
	_check("...and on to the shotgun", player.weapons.weapon.id == &"shotgun", str(player.weapons.weapon.id))
	player.weapons.add_ammo(30)
	var ammo0: int = player.weapons.ammo
	var before: int = _count_bullets(arena)
	player.call("_shoot")
	await get_tree().physics_frame
	_check("shotgun fires 3 pellets", _count_bullets(arena) - before == 3, str(_count_bullets(arena) - before))
	_check("shotgun costs 2 ammo", ammo0 - player.weapons.ammo == 2, "%d -> %d" % [ammo0, player.weapons.ammo])
	await _shot("m4_a_01_shotgun")
	await _wait(0.7)
	# Grunt: winds up, swings, runs for cover at low health.
	var grunt: Node = arena.get_node("Enemies/Grunt")
	_place(grunt.global_position.x - 16.0, 0.0)
	_check("grunt winds up a swing up close", await _wait_for(func() -> bool: return grunt.mode == 1, 2.0))
	await _shot("m4_a_02_grunt_windup")
	var hp0: int = player.health.current
	_check("grunt swing hits the player", await _wait_for(func() -> bool: return player.health.current < hp0, 1.5),
		"%d -> %d" % [hp0, player.health.current])
	await _wait(0.9)
	grunt.health.take_damage(grunt.health.current - 2)
	var strike: Node = player.get_node("MeleePivot/MeleeHitbox")
	strike.damage = 1
	grunt.call("_on_hit", strike)
	_check("grunt runs for cover at low health", grunt.mode == 4, "mode=%d" % grunt.mode)
	var gx: float = grunt.global_position.x
	await _wait(0.8)
	_check("...away from the player", absf(grunt.global_position.x - player.global_position.x) > absf(gx - player.global_position.x),
		"%.0f -> %.0f" % [gx, grunt.global_position.x])
	grunt.health.take_damage(9)
	# Rifleman: laser aim, locks, bursts.
	var rifleman: Node = arena.get_node("Enemies/Rifleman")
	_place(rifleman.global_position.x - 130.0, 0.0)
	_check("rifleman aims (laser sight)", await _wait_for(func() -> bool: return rifleman.mode == 1, 3.0))
	await _wait(0.5)
	await _shot("m4_a_03_rifleman_laser")
	hp0 = player.health.current
	_check("rifleman burst hits a player standing still", await _wait_for(func() -> bool: return player.health.current < hp0, 2.0),
		"%d -> %d" % [hp0, player.health.current])
	# Drone marks the player for riflemen.
	var drone: Node = arena.get_node("Enemies/Drone")
	drone.global_position = player.global_position + Vector2(0.0, -70.0)
	_check("drone marks the player for nearby riflemen", await _wait_for(func() -> bool: return rifleman.is_marked(), 1.5))
	rifleman.health.take_damage(9)
	player.radiation.cure()
	await _wait(1.0)
	_check("drone beam slowly irradiates the player", player.radiation.value > 2.0 and player.radiation.value < 15.0,
		"rad=%.1f after 1 s" % player.radiation.value)
	player.radiation.cure()
	await _shot("m4_a_04_drone_mark")
	# Drone dies to bullets fired up and drops devices on the floor.
	player.weapons.set_weapon(GameState.get_weapon(&"pistol"))
	var dev0: int = GameState.devices
	_place(drone.global_position.x, 0.0)
	_hold("aim_up", true)
	var down: bool = false
	for i in 12:
		player.call("_shoot")
		await _wait(0.3)
		if not is_instance_valid(drone):
			down = true
			break
	_hold("aim_up", false)
	_check("drone shot down from below", down)
	await _wait(0.2)
	# The devices land on the floor under the wreck (the player standing there picks them up at once).
	var drop: Node2D = _find_drop(arena, "devices")
	_check("drone drops devices within reach", GameState.devices > dev0 or (drop != null and drop.global_position.y > -20.0),
		"devices %d -> %d, drop y=%s" % [dev0, GameState.devices, str(drop.global_position.y) if drop else "none"])
	# Shield raider: blocks from the front, hit from behind works.
	var shield: Node = arena.get_node("Enemies/Shield")
	shield.direction = -1
	_place(shield.global_position.x - 60.0, 0.0)
	player.facing = 1
	await _wait(0.4)
	var shp: int = shield.health.current
	for i in 3:
		player.call("_shoot")
		await _wait(0.3)
	_check("shield blocks bullets from the front", shield.health.current == shp, "%d -> %d" % [shp, shield.health.current])
	await _shot("m4_a_05_shield_block")
	_place(shield.global_position.x + 40.0, 0.0)
	player.facing = -1
	await get_tree().physics_frame
	player.call("_shoot")
	await _wait(0.25)
	_check("shot from behind gets through", shield.health.current < shp, "%d -> %d" % [shp, shield.health.current])
	shield.health.take_damage(9)
	# Grenadier on the ledge: lobs a grenade that explodes near the player.
	var gren: Node = arena.get_node("Enemies/Grenadier")
	_place(gren.global_position.x - 90.0, 0.0)
	_check("grenadier throws a grenade", await _wait_for(func() -> bool: return _count_scene(arena, "res://enemies/raiders/grenade.tscn") > 0, 4.0))
	await _wait(0.6)
	await _shot("m4_a_06_grenade")
	_check("grenade explodes", await _wait_for(func() -> bool: return _count_scene(arena, "res://enemies/raiders/explosion.tscn") > 0, 2.5))
	# Attention: an enemy watching the player too long loses interest; a hit brings it back.
	gren.set("_focus", 0.0)
	gren.set("_focus_limit", 1.0)
	_check("enemy loses interest after watching the player a while", await _wait_for(func() -> bool: return gren.is_bored(), 2.5))
	var thrown: int = _count_scene(arena, "res://enemies/raiders/grenade.tscn")
	await _wait(1.0)
	_check("...and stops attacking meanwhile", _count_scene(arena, "res://enemies/raiders/grenade.tscn") <= thrown)
	var swing: Node = player.get_node("MeleePivot/MeleeHitbox")
	swing.damage = 1
	gren.call("_on_hit", swing)
	_check("a hit brings its attention back", not gren.is_bored())


func _level_05() -> void:
	var level: Node = await _open("res://levels/level_05/level_05.tscn")
	_check("level 5 opens", _scene_name() == "Level05", _scene_name())
	var player: Node = _tough_player()
	await _shot("m4_l5_01_start")
	# Conveyor carries the player.
	var belt: Node2D = level.get_node("Terrain/Belt1")
	_place(belt.global_position.x + 12.0, -1.0)
	var x0: float = player.global_position.x
	await _wait(0.6)
	_check("conveyor carries the player", player.global_position.x > x0 + 8.0, "%.0f -> %.0f" % [x0, player.global_position.x])
	# Press: warns, then slams and hurts whoever is under it.
	var press: Node2D = level.get_node("Hazards/Press2")
	_check("press warns before it slams", await _wait_for(func() -> bool: return press.is_warning(), 6.0))
	_place(press.global_position.x + 16.0, -1.0)
	player.set_physics_process(false)  # hold still under the press
	await _shot("m4_l5_02_press_warn")
	var hp0: int = player.health.current
	var hurt: bool = await _wait_for(func() -> bool: return player.health.current < hp0, 1.5)
	player.set_physics_process(true)
	_check("press hurts the player under it", hurt, "%d -> %d" % [hp0, player.health.current])
	_place(60.0 * T, 0.0)
	await _wait(0.5)
	await _shot("m4_l5_03_raiders")
	# Reactor alarm: picking up the orders floods the hall.
	var flood: Node = level.get_node("Hazards/ReactorFlood")
	var level0: float = flood.level
	_place(106.0 * T, 0.0)
	await _wait(0.3)
	_check("Kiln orders collected", GameState.has_intel(&"doc_l05_orders"))
	_check("reactor alarm triggers", level.get_node("ReactorAlarm").triggered)
	await _wait(2.0)
	_check("the reactor hall floods", flood.level > level0 + 15.0, "%.0f -> %.0f" % [level0, flood.level])
	await _shot("m4_l5_04_alarm")
	_place(130.0 * T, -80.0)
	await _wait(0.4)
	await _shot("m4_l5_05_high_ground")


func _level_06() -> void:
	var level: Node = await _open("res://levels/level_06/level_06.tscn")
	_check("level 6 opens", _scene_name() == "Level06", _scene_name())
	var player: Node = _tough_player()
	await _shot("m4_l6_01_start")
	var tide: Node = level.get_node("Hazards/TideA")
	var t0: float = tide.level
	var moved: bool = await _wait_for(func() -> bool: return absf(tide.level - t0) > 12.0, 8.0)
	_check("the tide rises and falls", moved, "%.0f -> %.0f" % [t0, tide.level])
	_place(30.0 * T, -48.0)
	await _wait(0.3)
	await _shot("m4_l6_02_tide")
	# Leviathan Crane: wakes, slams, gets stuck; dies; gates open.
	var boss: Node = level.get_node("Enemies/Leviathan")
	var started: Array[bool] = [false]
	EventBus.boss_started.connect(func(_id: StringName, _k: String, _m: int) -> void: started[0] = true, CONNECT_ONE_SHOT)
	_place(110.0 * T, -48.0)
	_check("Leviathan wakes when the player enters", await _wait_for(func() -> bool: return started[0], 2.0))
	_check("entry gate closes", level.get_node("Gates/EntryGate").closed)
	await _wait(1.5)
	await _shot("m4_l6_03_leviathan")
	var stuck: bool = await _wait_for(func() -> bool: return boss.mode == 4, 14.0)
	_check("Leviathan slams and is stuck for a moment", stuck)
	await _shot("m4_l6_04_slam")
	var spat: bool = await _wait_for(func() -> bool: return _count_scene(level, "res://enemies/spitter/acid_spit.tscn") > 0, 14.0)
	_check("Leviathan spits acid", spat)
	boss.health.take_damage(boss.health.current - 1)
	boss.call("_on_hit", player.get_node("MeleePivot/MeleeHitbox"))
	await _wait(0.6)
	_check("Leviathan dies", not is_instance_valid(boss))
	_check("exit opens after the Leviathan", not level.get_node("Gates/ExitRubble").closed)
	await _shot("m4_l6_05_after_boss")


func _level_07() -> void:
	var level: Node = await _open("res://levels/level_07/level_07.tscn")
	_check("level 7 opens", _scene_name() == "Level07", _scene_name())
	_tough_player()
	await _shot("m4_l7_01_start")
	var door: Node = level.get_node("Gates/Door1")
	_check("device door starts locked", door.closed)
	GameState.devices = 0
	_place(door.global_position.x - 8.0, 0.0)
	await _wait(0.3)
	await _key("interact")
	await _wait(0.2)
	_check("door stays locked without devices", door.closed)
	GameState.devices = 3
	await _key("interact")
	await _wait(0.7)
	_check("door opens for devices", not door.closed)
	_check("door costs its devices", GameState.devices == 2, str(GameState.devices))
	_check("opened door is remembered", GameState.opened_doors.has(&"level_07/Door1"))
	await _shot("m4_l7_02_door")
	_place(28.0 * T, 0.0)
	await _wait(0.8)
	await _shot("m4_l7_03_grenadier")
	_place(76.0 * T, -114.0)
	await _wait(0.3)
	_check("relay plans collected", GameState.has_intel(&"doc_l07_plans"))
	await _shot("m4_l7_04_records")


func _level_08() -> void:
	GameState.owned_weapons.assign([&"pistol"])
	var level: Node = await _open("res://levels/level_08/level_08.tscn")
	_check("level 8 opens", _scene_name() == "Level08", _scene_name())
	_tough_player()
	_place(11.0 * T, 0.0)
	await _wait(0.4)
	_check("shotgun found at the outpost", GameState.has_weapon(&"shotgun"))
	await _shot("m4_l8_01_shotgun")
	_place(40.0 * T, 0.0)
	await _wait(0.6)
	await _shot("m4_l8_02_yard")
	var boss: Node = level.get_node("Enemies/Captain")
	_place(116.0 * T, 0.0)
	_check("Kiln Captain wakes", await _wait_for(func() -> bool: return boss.mode != 0, 2.0))
	var flamed: bool = await _wait_for(func() -> bool: return boss.mode == 3, 10.0)
	_check("Captain uses the flamethrower", flamed)
	await _shot("m4_l8_03_flame")
	var shielded: bool = await _wait_for(func() -> bool: return boss.mode == 4, 10.0)
	_check("Captain raises his shield", shielded)
	await _shot("m4_l8_04_shield")
	var drones0: int = _count_scene(level, "res://enemies/raiders/scout_drone.tscn")
	boss.health.take_damage(int(boss.health.max_health * 0.4))
	_check("Captain calls drones at two thirds health", await _wait_for(func() -> bool:
		return _count_scene(level, "res://enemies/raiders/scout_drone.tscn") > drones0, 3.0))
	await _shot("m4_l8_05_drones")
	boss.mode = 1
	boss.health.take_damage(boss.health.current - 1)
	boss.call("_on_hit", _player().get_node("MeleePivot/MeleeHitbox"))
	await _wait(0.6)
	_check("Captain dies", not is_instance_valid(boss))
	_check("exit opens after the Captain", not level.get_node("Gates/ExitGate").closed)


func _act2_story() -> void:
	GameState.add_intel(&"doc_l04_map")
	_check("both map fragments file the world map", GameState.has_intel(&"doc_world_map"))
	for d in [&"doc_l05_orders", &"doc_l05_shift", &"doc_l06_radio", &"doc_l06_letter", &"doc_l07_plans",
			&"doc_l07_memo", &"doc_l08_plan", &"doc_l08_prisoner"]:
		var doc: Resource = GameState.get_document(d)
		_check("document %s has text" % d, doc != null and tr(doc.body_key) != doc.body_key)


func _haven_act2() -> void:
	GameState.cleared_levels.assign([&"level_01", &"level_02", &"level_03", &"level_04"])
	var haven: Node = await _open("res://levels/haven/haven.tscn")
	var props: Node = haven.get_node("Buildings/RadioProps")
	_check("radio room shows a bench of parts in Act 2", props.stage() == 2, str(props.stage()))
	_place(570.0, 0.0)
	await _wait(0.4)
	await _shot("m4_h_01_radio_act2")
	GameState.cleared_levels.append_array([&"level_05", &"level_06", &"level_07", &"level_08"])
	haven = await _open("res://levels/haven/haven.tscn")
	props = haven.get_node("Buildings/RadioProps")
	_check("radio room has a transmitter in Act 3", props.stage() == 3, str(props.stage()))
	_place(570.0, 0.0)
	await _wait(0.4)
	await _shot("m4_h_02_radio_act3")
	# Archive with every document: the window fits the screen; list and detail scroll.
	for d: Resource in GameState.data.documents:
		GameState.add_intel(d.id)
	GameState.unlocked_levels.assign(GameState.cleared_levels)
	haven.call("_on_interact", &"archive")
	var panel: Control = haven.get_node("UI/ArchivePanel")
	await _wait(0.3)
	var frame: Control = panel.get_child(1)
	var view: Vector2 = panel.get_viewport_rect().size
	_check("archive window fits on screen", frame.get_global_rect().end.y <= view.y + 0.5,
		"bottom=%.0f screen=%.0f" % [frame.get_global_rect().end.y, view.y])
	await _shot("m4_h_03_archive")
	_hold("ui_right", true)
	await _wait(0.5)
	_hold("ui_right", false)
	_check("D scrolls the archive detail", panel.detail_scroll.scroll_vertical > 0, str(panel.detail_scroll.scroll_vertical))
	await _shot("m4_h_04_archive_scrolled")
	var last: Button = panel.list_box.get_child(panel.list_box.get_child_count() - 1)
	last.grab_focus()
	await _wait(0.3)
	_check("the list scrolls to the selected document", panel.list_scroll.scroll_vertical > 0, str(panel.list_scroll.scroll_vertical))
	await _shot("m4_h_05_archive_list_end")
	panel.close()


func _level_09() -> void:
	GameState.owned_weapons.assign([&"pistol", &"shotgun"])
	var level: Node = await _open("res://levels/level_09/level_09.tscn")
	_check("level 9 opens", _scene_name() == "Level09", _scene_name())
	var player: Node = _tough_player()
	var storm: Node = level.get_node("Storm")
	await _wait(0.5)
	_check("shelter keeps the radiation off", player.radiation.value < 0.5, "rad=%.1f" % player.radiation.value)
	_place(8.0 * T, 0.0)
	await _wait(0.3)
	_check("rifle found in the Dead Zone", GameState.has_weapon(&"rifle"))
	_check("rifle does 3 damage a shot", player.weapons.weapon.damage == 3, str(player.weapons.weapon.damage))
	await _shot("m4_l9_01_shelter")
	_place(26.0 * T, 0.0)
	player.radiation.cure()
	await _wait(1.0)
	_check("radiation rises outside the shelters", player.radiation.value > 3.0 and player.radiation.value < 8.0,
		"rad=%.1f after 1 s" % player.radiation.value)
	var s0: int = storm.strikes
	_check("lightning strikes near the player", await _wait_for(func() -> bool: return storm.strikes > s0, 9.0))
	await _shot("m4_l9_02_lightning")
	_check("a gust of wind blows", await _wait_for(func() -> bool: return storm.is_gusting(), 14.0))
	var gx: float = player.global_position.x
	await _wait(0.8)
	_check("the gust pushes the player", absf(player.global_position.x - gx) > 15.0, "%.0f -> %.0f" % [gx, player.global_position.x])
	await _shot("m4_l9_03_gust")
	_place(100.0 * T, -34.0)
	await _wait(0.3)
	_check("last broadcast collected", GameState.has_intel(&"doc_l09_broadcast"))
	_place(140.0 * T, 0.0)
	await _wait(0.5)
	await _shot("m4_l9_04_camp")


func _level_10_and_ending() -> void:
	var level: Node = await _open("res://levels/level_10/level_10.tscn")
	_check("level 10 opens", _scene_name() == "Level10", _scene_name())
	var player: Node = _tough_player()
	await _shot("m4_l10_01_base")
	var rotten: Node2D = level.get_node("Terrain/Rotten6")
	_place(rotten.global_position.x + 30.0, rotten.global_position.y - 1.0)
	_check("rotten girder gives way", await _wait_for(func() -> bool: return rotten.get("_down") == true, 1.5))
	_place(20.0 * T, -36.0 * T - 3.0)
	await _wait(0.5)
	await _shot("m4_l10_02_climb")
	# The Warlord: roar, duel; phase 2 leaps and wrecks the upper girders; phase 3 guards the transmitter.
	var boss: Node = level.get_node("Enemies/Warlord")
	var transmitter: Node = level.get_node("Transmitter")
	_check("transmitter is dead while the Warlord lives", not transmitter.awake)
	_place(10.0 * T, -56.0 * T - 3.0)
	_check("Warlord wakes with a roar", await _wait_for(func() -> bool: return boss.mode == 10, 2.0))
	_check("...then fights", await _wait_for(func() -> bool: return boss.mode != 10 and boss.mode != 0, 3.0))
	await _shot("m4_l10_03_warlord")
	boss.health.take_damage(int(boss.health.max_health * 0.4))
	_check("phase 2 at two thirds health", boss.phase == 2, str(boss.phase))
	var leapt: bool = await _wait_for(func() -> bool: return boss.mode == 9, 12.0)
	_check("Warlord leaps and lands", leapt)
	await _wait(0.2)
	var wrecked: bool = false
	for n in get_tree().get_nodes_in_group("crumbles"):
		if n.get("_timer") >= 0.0 or n.get("_down"):
			wrecked = true
	_check("his landing wrecks the upper girders", wrecked)
	await _shot("m4_l10_04_landing")
	boss.health.take_damage(boss.health.current - int(boss.health.max_health * 0.3))
	_check("phase 3 below a third", boss.phase == 3, str(boss.phase))
	_check("he falls back to the transmitter", await _wait_for(func() -> bool:
		return absf(boss.global_position.x - 31.0 * T) < 10.0, 8.0),
		"x=%.0f post=%.0f mode=%d y=%.0f" % [boss.global_position.x, 31.0 * T, boss.mode, boss.global_position.y])
	_check("and throws grenades from there", await _wait_for(func() -> bool:
		return _count_scene(level, "res://enemies/raiders/grenade.tscn") > 0, 8.0))
	await _shot("m4_l10_05_guard")
	boss.mode = 1
	boss.health.take_damage(boss.health.current - 1)
	boss.call("_on_hit", player.get_node("MeleePivot/MeleeHitbox"))
	await _wait(0.6)
	_check("Warlord dies", not is_instance_valid(boss))
	_check("the transmitter wakes", transmitter.awake)
	# Key the transmitter: the game is complete and the ending plays.
	_place(transmitter.global_position.x - 6.0, transmitter.global_position.y)
	await _wait(0.3)
	await _key("interact")
	await _wait(0.3)
	_check("keying the transmitter completes the game", GameState.game_completed and GameState.is_cleared(&"level_10"))
	_check("Northlight's reply is filed", GameState.has_intel(&"doc_l10_reply"))
	await _shot("m4_l10_06_transmit")
	_check("the ending plays", await _wait_for(func() -> bool: return _scene_name() == "Ending", 5.0), _scene_name())
	await _wait(2.5)
	await _shot("m4_e_01_northlight")
	var ending: Node = get_tree().current_scene
	var credits_shot: bool = false
	for i in 14:
		if ending.is_done():
			break
		if not credits_shot and ending.get("_stage") == "credits":
			await _wait(1.5)
			await _shot("m4_e_02_credits")
			credits_shot = true
		await _key("interact")
		await _wait(0.7)
	_check("credits finish", ending.is_done())
	await _key("interact")
	_check("E returns to the title", await _wait_for(func() -> bool: return _scene_name() == "Title", 3.0), _scene_name())
	await _wait(1.2)  # let the title's fade finish first
	var haven: Node = await _open("res://levels/haven/haven.tscn")
	_check("Haven's transmitter shows the message got through", haven.get_node("Buildings/RadioProps").stage() == 4)
	await _shot("m4_e_03_haven_after")


func _count_bullets(root: Node) -> int:
	return _count_scene(root, "res://player/bullet.tscn")


## Counts nodes anywhere under `root` instanced from the scene at `path`.
func _count_scene(root: Node, path: String) -> int:
	var n: int = 1 if root.scene_file_path == path else 0
	for c in root.get_children():
		n += _count_scene(c, path)
	return n


## Finds a pickup of `kind` anywhere under `root`.
func _find_drop(root: Node, kind: String) -> Node2D:
	for c in root.get_children():
		if c is Area2D and c.get("kind") == kind and c.scene_file_path == "res://levels/objects/pickup.tscn":
			return c
		var deeper: Node2D = _find_drop(c, kind)
		if deeper:
			return deeper
	return null
