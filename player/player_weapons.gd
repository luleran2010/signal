extends Node
## Player weapons: 3-hit melee combo and pistol. Lives on the Player as the "Weapons" node.

signal ammo_changed(ammo: int)
## A melee swing started (the sprite plays its swing).
signal meleed
## A bullet was fired in `aim` direction.
signal shot(aim: Vector2)

const BULLET_SCENE: PackedScene = preload("res://player/bullet.tscn")

@export_group("Melee")
@export var melee_damage: Array[int] = [1, 1, 2]
@export var melee_knockback: Array[float] = [60.0, 60.0, 180.0]
@export var melee_active_time: float = 0.1
@export var melee_cooldown: float = 0.14
@export var combo_window: float = 0.4

@export_group("Gun")
@export var shoot_cooldown: float = 0.25
@export var max_ammo: int = 30

var ammo: int = 0
## Extra damage on every melee hit from the workshop weapon tier.
var melee_bonus: int = 0

var _combo_index: int = 0
var _combo_timer: float = 0.0
var _melee_timer: float = 0.0
var _melee_cd: float = 0.0
var _shoot_cd: float = 0.0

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
	if _melee_timer > 0.0:
		_melee_timer -= delta
		if _melee_timer <= 0.0:
			melee_shape.set_deferred("disabled", true)
	if _combo_timer <= 0.0:
		_combo_index = 0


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


## Fires one bullet in `aim` direction from the muzzle marker that matches the gun in that pose
## (forward, diagonal up/down, straight up/down; markers set up by Leran in player.tscn).
func shoot(aim: Vector2, spawn_parent: Node) -> void:
	if _shoot_cd > 0.0 or ammo <= 0:
		return
	var bullet: Node2D = BULLET_SCENE.instantiate()
	bullet.set("direction", aim)
	if aim.x != 0.0:
		if aim.y < 0.0:
			bullet.position = muzzle_run_shoot_up.global_position
		elif aim.y > 0.0:
			bullet.position = muzzle_run_shoot_down.global_position
		else:
			bullet.position = muzzle.global_position
	else:
		if aim.y < 0.0:
			bullet.position = muzzle_shoot_up.global_position
		else:
			bullet.position = muzzle_shoot_down.global_position
	spawn_parent.add_child(bullet)
	ammo -= 1
	_shoot_cd = shoot_cooldown
	ammo_changed.emit(ammo)
	shot.emit(aim)


## Applies workshop upgrades and the carried ammo count.
func configure(new_max_ammo: int, new_ammo: int, new_melee_bonus: int) -> void:
	max_ammo = new_max_ammo
	ammo = clampi(new_ammo, 0, max_ammo)
	melee_bonus = new_melee_bonus
	ammo_changed.emit(ammo)


func add_ammo(amount: int) -> void:
	ammo = mini(max_ammo, ammo + amount)
	ammo_changed.emit(ammo)


## Cancels an active swing (used on death).
func cancel() -> void:
	_melee_timer = 0.0
	melee_shape.set_deferred("disabled", true)
	swing.visible = false
