extends Resource
## Catalogue of all game data plus economy and starting values. One instance: data/game_data.tres.

@export var levels: Array[Resource] = []
@export var upgrades: Array[Resource] = []
@export var documents: Array[Resource] = []
## Guns in the order the switch key cycles through them; the first is carried from the start.
@export var weapons: Array[Resource] = []

@export_group("Start")
@export var start_cures: int = 2
@export var start_ammo: int = 12
## Ammo is topped up to this amount when a run starts, so the player is never stuck without bullets.
@export var min_run_ammo: int = 12

@export_group("Workshop")
## Devices spent to hand-load one batch of ammo, and the rounds it makes.
@export var ammo_craft_cost: int = 1
@export var ammo_craft_amount: int = 6

@export_group("Clinic")
@export var treatment_cost: int = 2
@export var cure_cost: int = 3
