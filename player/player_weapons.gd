extends Node
## Player weapons: 3-hit melee combo and guns (pistol, shotgun, rifle; data/weapons/). All guns share
## one ammo pool. The switch key cycles through the guns found so far. Lives on the Player as "Weapons".

signal ammo_changed(ammo: int)
## A melee swing started (the sprite plays its swing).
signal meleed
## A bullet was fired in `aim` direction.
signal shot(aim: Vector2)
## The gun in hand changed (weapon data resource).
signal weapon_changed(weapon: Resource)
## Tried to shoot without enough ammo (the empty click).
signal dry_fired

const BULLET_SCENE: PackedScene = preload("res://player/bullet.tscn")

@export_group("Melee")
@export var melee_damage: Array[int] = [1, 1, 2]
@export var melee_knockback: Array[float] = [60.0, 60.0, 180.0]
@export var melee_active_time: float = 0.1
@export var melee_cooldown: float = 0.14
@export var combo_window: float = 0.4

@export_group("Gun")
@export var max_ammo: int = 30
## Seconds between empty clicks while the trigger is held with no ammo.
@export var dry_fire_interval: float = 0.35

var ammo: int = 0
## Extra damage on every melee hit from the workshop weapon tier.
var melee_bonus: int = 0
## Extra damage on every bullet from the workshop gun upgrade.
var gun_bonus: int = 0
## The gun in hand (a WeaponData resource from data/weapons/).
var weapon: Resource

var _combo_index: int = 0
var _combo_timer: float = 0.0
var _melee_timer: float = 0.0
var _melee_cd: float = 0.0
var _shoot_cd: float = 0.0
var _dry_cd: float = 0.0

@onready var melee_hitbox = $"../MeleePivot/MeleeHitbox"
@onready var melee_shape: CollisionShape2D = $"../MeleePivot/MeleeHitbox/CollisionShape2D"
@onready var swing: AnimatedSprite2D = $"../MeleePivot/Swing"
@onready var muzzle: Marker2D = $"../MeleePivot/Muzzle"
@onready var muzzle_run_shoot_down: Marker2D = $"../MeleePivot/MuzzleRunShootDown"
@onready var muzzle_run_shoot_up: Marker2D = $"../MeleePivot/MuzzleRunShootUp"
@onready var muzzle_shoot_down: Marker2D = $"../MeleePivot/MuzzleShootDown"
@onready var muzzle_shoot_up: Marker2D = $"../MeleePivot/MuzzleShootUp"


func _ready() -> void:
	swing.animation_finished.connect(func() -> void: swing.visible = false)


func _physics_process(delta: float) -> void:
	_combo_timer -= delta
	_melee_cd -= delta
	_shoot_cd -= delta
	_dry_cd -= delta
	if _melee_timer > 0.0:
		_melee_timer -= delta
		if _melee_timer <= 0.0:
			melee_shape.set_deferred("disabled", true)
	if _combo_timer <= 0.0:
		_combo_index = 0
	if get_parent().get("combat_enabled") and Input.is_action_just_pressed("switch_weapon"):
		cycle_weapon()


func melee() -> void:
	if _melee_cd > 0.0:
		return
	melee_hitbox.reset_hits()
	melee_hitbox.damage = melee_damage[_combo_index] + melee_bonus
	melee_hitbox.knockback = melee_knockback[_combo_index]
	melee_shape.set_deferred("disabled", false)
	# Swing smear for this combo hit (swing_1..swing_3); hides itself when it finishes.
	swing.visible = true
	swing.play(StringName("swing_%d" % (mini(_combo_index, 2) + 1)))
	swing.frame = 0
	_melee_timer = melee_active_time
	_melee_cd = melee_active_time + melee_cooldown
	_combo_index = (_combo_index + 1) % melee_damage.size()
	_combo_timer = combo_window
	meleed.emit()


## Fires the gun in hand in `aim` direction from the muzzle marker that matches the gun in that pose
## (forward, diagonal up/down, straight up/down; markers set up by Leran in player.tscn).
## Multi-pellet guns fan their bullets evenly around `aim`.
func shoot(aim: Vector2, spawn_parent: Node) -> void:
	var w: Resource = weapon if weapon else GameState.current_weapon_data()
	if _shoot_cd > 0.0:
		return
	if ammo < w.ammo_per_shot:
		if _dry_cd <= 0.0:
			_dry_cd = dry_fire_interval
			dry_fired.emit()
		return
	var origin: Vector2 = _muzzle_for(aim).global_position
	for i in w.pellets:
		var t: float = 0.0 if w.pellets <= 1 else float(i) / float(w.pellets - 1) - 0.5
		var bullet: Node2D = BULLET_SCENE.instantiate()
		bullet.set("direction", aim.rotated(deg_to_rad(w.spread_degrees * t)))
		bullet.set("damage", w.damage + gun_bonus)
		bullet.set("knockback", w.knockback)
		bullet.set("speed", w.bullet_speed)
		bullet.set("lifetime", w.bullet_lifetime)
		bullet.set("length", w.bullet_length)
		bullet.set("color", w.bullet_color)
		bullet.position = origin
		spawn_parent.add_child(bullet)
	ammo -= w.ammo_per_shot
	_shoot_cd = w.cooldown
	ammo_changed.emit(ammo)
	shot.emit(aim)


func _muzzle_for(aim: Vector2) -> Marker2D:
	if aim.x != 0.0:
		if aim.y < 0.0:
			return muzzle_run_shoot_up
		if aim.y > 0.0:
			return muzzle_run_shoot_down
		return muzzle
	return muzzle_shoot_up if aim.y < 0.0 else muzzle_shoot_down


## Puts a gun in hand (must be owned; GameState remembers the choice).
func set_weapon(w: Resource) -> void:
	weapon = w
	GameState.current_weapon = w.id
	weapon_changed.emit(w)


## Switches to the next gun the player owns.
func cycle_weapon() -> void:
	var owned: Array[Resource] = GameState.owned_weapon_list()
	if owned.size() <= 1:
		return
	var i: int = owned.find(weapon)
	set_weapon(owned[(i + 1) % owned.size()])
	AudioManager.play(&"gun_switch")
	EventBus.toast.emit(tr(weapon.name_key))


## Applies workshop upgrades and the carried ammo count.
func configure(new_max_ammo: int, new_ammo: int, new_melee_bonus: int, new_gun_bonus: int = 0) -> void:
	max_ammo = new_max_ammo
	ammo = clampi(new_ammo, 0, max_ammo)
	melee_bonus = new_melee_bonus
	gun_bonus = new_gun_bonus
	weapon = GameState.current_weapon_data()
	weapon_changed.emit(weapon)
	ammo_changed.emit(ammo)


func add_ammo(amount: int) -> void:
	ammo = mini(max_ammo, ammo + amount)
	ammo_changed.emit(ammo)


## Cancels an active swing (used on death).
func cancel() -> void:
	_melee_timer = 0.0
	melee_shape.set_deferred("disabled", true)
	swing.visible = false
