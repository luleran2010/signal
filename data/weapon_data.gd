extends Resource
## A gun the player can carry. All guns share one ammo pool; `ammo_per_shot` sets the cost.
## One instance per gun in data/weapons/.

@export var id: StringName = &""
@export var name_key: String = ""
@export var damage: int = 1
@export var knockback: float = 120.0
## Bullets per shot, fanned evenly across `spread_degrees`.
@export var pellets: int = 1
@export var spread_degrees: float = 0.0
@export var ammo_per_shot: int = 1
@export var cooldown: float = 0.25
@export var bullet_speed: float = 320.0
@export var bullet_lifetime: float = 0.8
## Bullet look: length in pixels and colour.
@export var bullet_length: int = 6
@export var bullet_color: Color = Color(0.91, 0.73, 0.43)
