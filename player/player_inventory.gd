extends Node
## Player inventory: pickups, cure doses, and moving health/radiation/ammo
## between the player and GameState. Lives on the Player as the "Inventory" node.

@export var cure_heal: int = 1
## At or above this share of the radiation bar, a cure only clears radiation;
## below it, a cure clears radiation and heals.
@export_range(0.0, 1.0) var cure_radiation_threshold: float = 0.5

# Sibling components, untyped on purpose (no class_name, see GUIDELINES.md).
@onready var health = $"../Health"
@onready var radiation = $"../Radiation"
@onready var weapons = $"../Weapons"

var _applying: bool = false


## Loads upgrades and the carried state from GameState onto the player's components.
func apply_game_state() -> void:
	_applying = true
	health.set_max(GameState.max_health(), GameState.current_hp())
	radiation.resistance = GameState.radiation_resistance()
	radiation.set_value(GameState.player_rad)
	weapons.configure(GameState.max_ammo(), GameState.ammo, GameState.melee_bonus(), GameState.gun_bonus())
	_applying = false


## Writes the player's current health, radiation and ammo back to GameState.
func sync_to_game_state() -> void:
	if _applying:
		return
	GameState.player_hp = health.current if health.current < health.max_health else -1
	GameState.player_rad = radiation.value
	GameState.ammo = weapons.ammo


## Returns false when the item can't be carried (full), so the pickup stays in the level.
func collect(kind: String, amount: int) -> bool:
	match kind:
		"ammo":
			if weapons.ammo >= weapons.max_ammo:
				return false
			weapons.add_ammo(amount)
		"cure":
			if GameState.cure_doses >= GameState.max_cures():
				EventBus.toast.emit(tr("TOAST_CURES_FULL"))
				return false
			GameState.cure_doses = mini(GameState.cure_doses + amount, GameState.max_cures())
		"food":
			GameState.food += amount
		"devices":
			GameState.devices += amount
		_:
			if kind.begins_with("weapon:"):
				var id := StringName(kind.substr(7))
				if not GameState.add_weapon(id):
					return false
				weapons.set_weapon(GameState.get_weapon(id))
				EventBus.toast.emit(tr("TOAST_WEAPON_FOUND") % tr(GameState.get_weapon(id).name_key))
	EventBus.pickup_collected.emit(StringName(kind), amount)
	return true


## Field cure: at high radiation it only clears the meter; below the threshold it also heals.
## Returns true if a dose was used.
func use_cure() -> bool:
	if GameState.cure_doses <= 0:
		return false
	if radiation.value >= radiation.bar_size * cure_radiation_threshold:
		radiation.cure()
	elif health.current < health.max_health or radiation.needs_cure():
		radiation.cure()
		health.heal(cure_heal)
	else:
		return false  # nothing to cure: keep the dose
	GameState.cure_doses -= 1
	AudioManager.play(&"radiation_cure")
	return true
