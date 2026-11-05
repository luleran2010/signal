extends Node
## Persistent progress: banked resources, upgrades, intel, unlocked levels,
## and the player's carried health, radiation and ammo between runs.
## Other autoloads are fetched by path (not global name) so this script parses on its own.

const DATA_PATH := "res://data/game_data.tres"
const SAVE_VERSION: int = 3

var data: Resource

var food: int = 0
var devices: int = 0
var cure_doses: int = 0
var ammo: int = 0
## -1 means full health.
var player_hp: int = -1
var player_rad: float = 0.0
var collected_intel: Array[StringName] = []
var unlocked_levels: Array[StringName] = []
var cleared_levels: Array[StringName] = []
## Upgrade id (String) -> bought tier (int).
var upgrades: Dictionary = {}
## Guns found so far (weapon ids) and the one in hand.
var owned_weapons: Array[StringName] = []
var current_weapon: StringName = &""
## Set when the relay transmission has been sent (the game's ending was reached).
var game_completed: bool = false
## Device doors opened so far ("level_id/DoorName"), so a door stays open on replays.
var opened_doors: Array[StringName] = []
var current_level: StringName = &""


func _init() -> void:
	data = load(DATA_PATH)
	new_game()


func new_game() -> void:
	food = 0
	devices = 0
	cure_doses = data.start_cures
	ammo = data.start_ammo
	player_hp = -1
	player_rad = 0.0
	collected_intel.clear()
	unlocked_levels.assign([&"level_01"])
	cleared_levels.clear()
	upgrades = {}
	owned_weapons.assign([data.weapons[0].id])
	current_weapon = data.weapons[0].id
	game_completed = false
	opened_doors.clear()
	current_level = &""


# --- Upgrades and stats -------------------------------------------------

func get_upgrade(id: StringName) -> Resource:
	for u: Resource in data.upgrades:
		if u.id == id:
			return u
	return null


func upgrade_tier(id: StringName) -> int:
	return int(upgrades.get(String(id), 0))


func upgrade_cost(id: StringName) -> int:
	var u: Resource = get_upgrade(id)
	var tier: int = upgrade_tier(id)
	return u.costs[tier] if u and tier < u.costs.size() else -1


func can_buy_upgrade(id: StringName) -> bool:
	var cost: int = upgrade_cost(id)
	return cost >= 0 and devices >= cost


func buy_upgrade(id: StringName) -> bool:
	if not can_buy_upgrade(id):
		return false
	devices -= upgrade_cost(id)
	upgrades[String(id)] = upgrade_tier(id) + 1
	_changed()
	return true


func stat_value(stat: String) -> float:
	for u: Resource in data.upgrades:
		if u.stat == stat:
			return u.values[mini(upgrade_tier(u.id), u.values.size() - 1)]
	return 0.0


func max_health() -> int:
	return int(stat_value("max_health"))


func max_ammo() -> int:
	return int(stat_value("max_ammo"))


func max_cures() -> int:
	return int(stat_value("max_cures"))


func radiation_resistance() -> float:
	return stat_value("radiation_resistance")


func melee_bonus() -> int:
	return int(stat_value("melee_bonus"))


func gun_bonus() -> int:
	return int(stat_value("gun_bonus"))


func current_hp() -> int:
	return max_health() if player_hp < 0 else mini(player_hp, max_health())


# --- Guns ---------------------------------------------------------------

func get_weapon(id: StringName) -> Resource:
	for w: Resource in data.weapons:
		if w.id == id:
			return w
	return null


func has_weapon(id: StringName) -> bool:
	return owned_weapons.has(id)


## Adds a gun found in a level and puts it in hand. Returns false if it was already owned.
func add_weapon(id: StringName) -> bool:
	if has_weapon(id) or get_weapon(id) == null:
		return false
	owned_weapons.append(id)
	current_weapon = id
	_changed()
	return true


## Owned guns in catalogue order (the order the switch key cycles through).
func owned_weapon_list() -> Array[Resource]:
	var out: Array[Resource] = []
	for w: Resource in data.weapons:
		if has_weapon(w.id):
			out.append(w)
	return out


func current_weapon_data() -> Resource:
	var w: Resource = get_weapon(current_weapon)
	return w if w and has_weapon(current_weapon) else data.weapons[0]


# --- Workshop ammo ------------------------------------------------------

func ammo_full() -> bool:
	return ammo >= max_ammo()


func can_craft_ammo() -> bool:
	return devices >= data.ammo_craft_cost and not ammo_full()


## Spends devices on a batch of ammo (capped at the carry limit).
func craft_ammo() -> bool:
	if not can_craft_ammo():
		return false
	devices -= data.ammo_craft_cost
	ammo = mini(max_ammo(), ammo + data.ammo_craft_amount)
	_changed()
	return true


# --- Clinic -------------------------------------------------------------

func needs_treatment() -> bool:
	return current_hp() < max_health() or player_rad > 0.0


func buy_treatment() -> bool:
	if food < data.treatment_cost or not needs_treatment():
		return false
	food -= data.treatment_cost
	player_hp = -1
	player_rad = 0.0
	_changed()
	return true


func buy_cure() -> bool:
	if food < data.cure_cost or cure_doses >= max_cures():
		return false
	food -= data.cure_cost
	cure_doses += 1
	_changed()
	return true


# --- Intel and levels ---------------------------------------------------

func get_document(id: StringName) -> Resource:
	for d: Resource in data.documents:
		if d.id == id:
			return d
	return null


func has_intel(id: StringName) -> bool:
	return collected_intel.has(id)


func add_intel(id: StringName) -> bool:
	if has_intel(id) or get_document(id) == null:
		return false
	collected_intel.append(id)
	get_node("/root/EventBus").intel_found.emit(id)
	# The two map fragments together make the world map (filed in the archive automatically).
	if has_intel(&"doc_l04_map") and has_intel(&"doc_l07_plans"):
		add_intel(&"doc_world_map")
	_changed()
	return true


func collected_documents() -> Array[Resource]:
	var out: Array[Resource] = []
	for d: Resource in data.documents:
		if has_intel(d.id):
			out.append(d)
	return out


func level_documents(level_id: StringName) -> Array[Resource]:
	var out: Array[Resource] = []
	for d: Resource in data.documents:
		if d.level_id == level_id:
			out.append(d)
	return out


func get_level(id: StringName) -> Resource:
	for l: Resource in data.levels:
		if l.id == id:
			return l
	return null


func is_unlocked(id: StringName) -> bool:
	return unlocked_levels.has(id)


func is_cleared(id: StringName) -> bool:
	return cleared_levels.has(id)


## Called when leaving Haven for a level.
func start_level(id: StringName) -> void:
	current_level = id
	ammo = mini(maxi(ammo, data.min_run_ammo), max_ammo())


func complete_level(id: StringName, next_id: StringName) -> void:
	if not cleared_levels.has(id):
		cleared_levels.append(id)
	if next_id != &"" and not unlocked_levels.has(next_id):
		unlocked_levels.append(next_id)
	_changed()


## For objects that change GameState directly (device doors) so the HUD and panels refresh.
func progress_changed_notify() -> void:
	_changed()


func _changed() -> void:
	get_node("/root/EventBus").progress_changed.emit()


# --- Save data ----------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"food": food, "devices": devices, "cure_doses": cure_doses, "ammo": ammo,
		"player_hp": player_hp, "player_rad": player_rad,
		"collected_intel": _to_strings(collected_intel),
		"unlocked_levels": _to_strings(unlocked_levels),
		"cleared_levels": _to_strings(cleared_levels),
		"upgrades": upgrades,
		"owned_weapons": _to_strings(owned_weapons),
		"current_weapon": String(current_weapon),
		"game_completed": game_completed,
		"opened_doors": _to_strings(opened_doors),
	}


func from_dict(d: Dictionary) -> void:
	new_game()
	food = int(d.get("food", 0))
	devices = int(d.get("devices", 0))
	cure_doses = int(d.get("cure_doses", data.start_cures))
	ammo = int(d.get("ammo", data.start_ammo))
	player_hp = int(d.get("player_hp", -1))
	player_rad = float(d.get("player_rad", 0.0))
	collected_intel = _to_names(d.get("collected_intel", []))
	unlocked_levels = _to_names(d.get("unlocked_levels", ["level_01"]))
	cleared_levels = _to_names(d.get("cleared_levels", []))
	upgrades = {}
	var saved: Variant = d.get("upgrades", {})
	if saved is Dictionary:
		for k: Variant in saved:
			upgrades[String(k)] = int(saved[k])
	var guns: Array[StringName] = _to_names(d.get("owned_weapons", []))
	for g in guns:
		if get_weapon(g) and not owned_weapons.has(g):
			owned_weapons.append(g)
	var held := StringName(str(d.get("current_weapon", "")))
	if has_weapon(held):
		current_weapon = held
	game_completed = bool(d.get("game_completed", false))
	opened_doors = _to_names(d.get("opened_doors", []))


func _to_strings(names: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for n in names:
		out.append(String(n))
	return out


func _to_names(values: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	if values is Array:
		for v: Variant in values:
			out.append(StringName(str(v)))
	return out
