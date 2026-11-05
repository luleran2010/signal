extends "res://enemies/enemy.gd"
## Glow hound: when it spots the player on the same level it stops, glows, then charges in a
## straight line. After the charge it stands panting for a moment, which is the time to hit it.

enum Mode { HUNT, WINDUP, CHARGE, RECOVER }

const LightTexture = preload("res://levels/objects/light_texture.gd")

@export_group("Charge")
## Starts the wind-up when the player is this close horizontally (and within detect_height).
@export var charge_range: float = 120.0
@export var windup_time: float = 0.6
@export var charge_speed: float = 210.0
@export var charge_time: float = 0.75
@export var recover_time: float = 0.9
@export var charge_knockback: float = 220.0
## Glow colour during the wind-up (also lights up dark levels a little).
@export var glow_color: Color = Color("c8f05a")

var mode: Mode = Mode.HUNT
var _timer: float = 0.0
var _base_knockback: float = 0.0

@onready var contact = $ContactHitbox
@onready var glow: PointLight2D = get_node_or_null("Glow") as PointLight2D


func _ready() -> void:
	super()
	_base_knockback = contact.knockback
	if glow:
		glow.texture = LightTexture.make(36, 3)
		glow.color = glow_color
		glow.enabled = false


func _move(delta: float) -> void:
	_timer -= delta
	match mode:
		Mode.HUNT:
			super(delta)
			var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
			if player and _can_charge(player) and is_on_floor():
				_set_mode(Mode.WINDUP, windup_time)
				direction = 1 if player.global_position.x > global_position.x else -1
		Mode.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _timer <= 0.0:
				_set_mode(Mode.CHARGE, charge_time)
		Mode.CHARGE:
			_update_rays()
			var blocked: bool = wall_ray.is_colliding() or (is_on_floor() and not ledge_ray.is_colliding())
			velocity.x = 0.0 if blocked else direction * charge_speed
			if blocked or _timer <= 0.0:
				_set_mode(Mode.RECOVER, recover_time)
		Mode.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			if _timer <= 0.0:
				_set_mode(Mode.HUNT, 0.0)


func _can_charge(player: Node2D) -> bool:
	var d: Vector2 = player.global_position - global_position
	return not is_bored() and absf(d.x) <= charge_range and absf(d.y) <= detect_height


func _set_mode(m: Mode, time: float) -> void:
	mode = m
	_timer = time
	contact.knockback = charge_knockback if m == Mode.CHARGE else _base_knockback
	if m == Mode.WINDUP:
		AudioManager.play_at(&"glow_hound_growl", global_position)
	if glow:
		glow.enabled = m == Mode.WINDUP or m == Mode.CHARGE


## A hit during the wind-up or charge doesn't stop it; a hit while panting staggers as usual.
func _on_hit(hitbox: Area2D) -> void:
	if mode == Mode.WINDUP or mode == Mode.CHARGE:
		_refocus()
		health.take_damage(hitbox.get("damage"))
		visual.modulate = Color(3, 3, 3)
		create_tween().tween_property(visual, "modulate", Color.WHITE, 0.12)
		return
	super(hitbox)


func _animate() -> void:
	if sprite == null:
		return
	var anim: StringName = &"run"
	match mode:
		Mode.WINDUP:
			anim = &"glow"
		Mode.CHARGE:
			anim = &"charge"
		Mode.RECOVER:
			anim = &"pant"
	if sprite.animation != anim:
		sprite.play(anim)
	if anim == &"run":
		super()
	else:
		sprite.speed_scale = 1.0
	# Pulse brighter through the wind-up so the charge is readable.
	if mode == Mode.WINDUP:
		var pulse: float = 1.0 + 0.8 * (1.0 - clampf(_timer / windup_time, 0.0, 1.0))
		sprite.modulate = Color(pulse, pulse, pulse * 0.8)
	else:
		sprite.modulate = Color.WHITE
