extends AnimatedSprite2D
## Player sprite: picks the animation from the player's state, movement and weapon use.
## Lives on Player/Visual/Sprite; Visual is flipped by the player for facing.

## How long the shooting pose holds after a shot (seconds).
@export var shoot_pose_time: float = 0.3
## How long the melee swing animation owns the sprite (seconds).
@export var melee_pose_time: float = 0.18
## Horizontal speed above which the player counts as running.
@export var run_threshold: float = 10.0

var _melee_timer: float = 0.0
var _shoot_timer: float = 0.0
var _aim: Vector2 = Vector2.RIGHT

# The Player root is untyped on purpose (its state enum lives on the script, no class_name).
@onready var player = owner


func _ready() -> void:
	var weapons = player.get_node("Weapons")
	weapons.meleed.connect(_on_meleed)
	weapons.shot.connect(_on_shot)
	play(&"idle")


func _process(delta: float) -> void:
	_melee_timer -= delta
	_shoot_timer -= delta
	var anim: StringName = _pick()
	if animation != anim:
		play(anim)


func _pick() -> StringName:
	match player.state:
		player.State.DEAD:
			return &"dead"
		player.State.DODGE:
			return &"roll"
		player.State.HURT:
			return &"hurt"
	if _melee_timer > 0.0:
		return &"melee"
	var on_floor: bool = player.is_on_floor()
	var moving: bool = absf(player.velocity.x) > run_threshold
	if _shoot_timer > 0.0:
		if _aim.x == 0.0:
			if _aim.y > 0.0:
				return &"shoot_down" if on_floor else &"air_shoot_down"
			return &"shoot_up"
		if _aim.y > 0.0:  # diagonally down
			if not on_floor:
				return &"air_shoot_ddiag"
			return &"run_shoot_down" if moving else &"shoot_ddiag"
		if not on_floor:
			return &"air_shoot"
		if moving:
			return &"run_shoot_up" if _aim.y < 0.0 else &"run_shoot"
		return &"shoot"
	if not on_floor:
		return &"jump" if player.velocity.y < 0.0 else &"fall"
	return &"run" if moving else &"idle"


func _on_meleed() -> void:
	_melee_timer = melee_pose_time
	_shoot_timer = 0.0
	play(&"melee")
	frame = 0


func _on_shot(aim: Vector2) -> void:
	_aim = aim
	_shoot_timer = shoot_pose_time
