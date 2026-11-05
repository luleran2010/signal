extends Node
## Player sounds: footsteps, jump, landing, dodge, melee swings and hits, gunshots, empty click,
## getting hurt (the weapon switch click is in player_weapons.gd), and the Geiger counter while radiation is rising.
## Watches the Player and its components; lives on the Player as the "Audio" node.

## Seconds between footsteps at full running speed.
@export var step_interval: float = 0.27
## Slower than this (px/s) on the ground makes no footsteps.
@export var step_min_speed: float = 30.0
## Landing faster than this (px/s, downwards) plays the landing thump.
@export var land_min_speed: float = 120.0
## The Geiger counter keeps ticking this long (seconds) after radiation last rose.
@export var geiger_hold: float = 0.4
@export var geiger_volume_db: float = -6.0

# Player.State values (player.gd's enum: NORMAL, DODGE, HURT, DEAD, LOCKED).
const STATE_NORMAL := 0
const STATE_DODGE := 1
const STATE_DEAD := 3

var _was_on_floor: bool = true
var _prev_vy: float = 0.0
var _prev_state: int = 0
var _step_timer: float = 0.0
var _prev_rad: float = 0.0
var _rad_rising: float = 0.0
var _geiger: AudioStreamPlayer

# The Player and its components, untyped on purpose (no class_name, see GUIDELINES.md).
@onready var player = get_parent()
@onready var weapons = $"../Weapons"
@onready var health = $"../Health"
@onready var radiation = $"../Radiation"
@onready var melee_hitbox = $"../MeleePivot/MeleeHitbox"


func _ready() -> void:
	weapons.meleed.connect(_on_meleed)
	weapons.shot.connect(_on_shot)
	weapons.dry_fired.connect(func() -> void: AudioManager.play(&"gun_empty"))
	health.damaged.connect(func(_amount: int) -> void:
		if health.is_alive():
			AudioManager.play(&"player_hurt"))
	melee_hitbox.landed.connect(func() -> void: AudioManager.play(&"melee_hit"))
	_prev_rad = radiation.value
	radiation.changed.connect(_on_radiation_changed)
	radiation.overflowed.connect(func(_times: int) -> void: _rad_rising = geiger_hold)
	_geiger = AudioStreamPlayer.new()
	_geiger.stream = AudioManager.looping_stream(&"radiation_geiger_loop")
	_geiger.bus = AudioManager.BUS_SFX
	_geiger.volume_db = -60.0
	add_child(_geiger)


func _physics_process(delta: float) -> void:
	var on_floor: bool = player.is_on_floor()
	var vy: float = player.velocity.y
	var state: int = player.state
	# Jump: the vertical speed snaps up to the jump velocity.
	if vy <= player.jump_velocity + 1.0 and _prev_vy > player.jump_velocity + 1.0:
		AudioManager.play(&"player_jump")
	if on_floor and not _was_on_floor and _prev_vy >= land_min_speed:
		AudioManager.play(&"player_land")
		_step_timer = step_interval
	if state == STATE_DODGE and _prev_state != STATE_DODGE:
		AudioManager.play(&"melee_swing", -2.0, 0.25)
	_footsteps(delta, on_floor, state)
	_update_geiger(delta)
	_was_on_floor = on_floor
	_prev_vy = vy
	_prev_state = state


func _footsteps(delta: float, on_floor: bool, state: int) -> void:
	var speed: float = absf(player.velocity.x)
	if not on_floor or speed < step_min_speed or state != STATE_NORMAL:
		_step_timer = minf(_step_timer, step_interval * 0.5)
		return
	_step_timer -= delta * (speed / player.run_speed)
	if _step_timer <= 0.0:
		_step_timer = step_interval
		AudioManager.play(&"player_footstep")


func _on_meleed() -> void:
	# The third hit of the combo is the heavy one (the combo index has already moved on to 0).
	var heavy: bool = weapons._combo_index == 0
	AudioManager.play(&"melee_swing_heavy" if heavy else &"melee_swing")


func _on_shot(_aim: Vector2) -> void:
	var w: Resource = weapons.weapon
	AudioManager.play(StringName("gun_%s_shot" % (w.id if w else &"pistol")))


func _on_radiation_changed(value: float) -> void:
	if value > _prev_rad:
		_rad_rising = geiger_hold
	_prev_rad = value


func _update_geiger(delta: float) -> void:
	_rad_rising -= delta
	var want: bool = _rad_rising > 0.0 and player.state != STATE_DEAD
	if want and not _geiger.playing:
		_geiger.volume_db = geiger_volume_db
		_geiger.play()
	elif not want and _geiger.playing:
		_geiger.stop()
