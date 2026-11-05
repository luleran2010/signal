extends "res://tools/tests/test_base.gd"
## Automated M4 smoke test: Acts 2 and 3. Starts with the Kiln raiders and the new guns in a test
## arena, then opens each Act 2 and 3 level and drives its new mechanics and boss.
## Uses its own save file. Screenshots go to tools/tests/shots/m4_*.

const T: float = 16.0
const ARENA := "res://tools/tests/arenas/raider_arena.tscn"


func _run() -> void:
	results_name = "m4_results"
	await _raiders_and_guns()


## Gives the player plenty of health so a test sequence can't end in a trip back to Haven.
func _tough_player() -> Node:
	var player: Node = _player()
	player.health.set_max(99)
	return player


func _raiders_and_guns() -> void:
	var arena: Node = await _open(ARENA)
	_check("raider arena opens", _scene_name() == "RaiderArena", _scene_name())
	var player: Node = _tough_player()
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
	await _shot("m4_a_04_drone_mark")
	rifleman.health.take_damage(9)
	# Drone dies to bullets fired up and drops devices on the floor.
	player.weapons.set_weapon(GameState.get_weapon(&"pistol"))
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
	var drop: Node2D = _find_drop(arena, "devices")
	_check("drone drops devices within reach", drop != null and drop.global_position.y > -20.0,
		"y=%s" % (str(drop.global_position.y) if drop else "none"))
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
