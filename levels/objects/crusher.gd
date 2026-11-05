@tool
extends Node2D
## Factory press: a heavy head hangs from a frame and slams down on a timer. A warning lamp
## flashes and the head shudders before each slam. The head hurts only while falling and at the
## bottom; it is not solid, so it can never trap the player. Position = top of the frame.

const STEEL := [Color("1e2630"), Color("2f3d4a"), Color("4a5d6b"), Color("7a8f9a")]
const HAZARD := Color("d18e4a")
const INK := Color("0e0e12")
const LAMP_OFF := Color("4a1416")
const LAMP_ON := Color("d1452e")

@export var width: float = 32.0:
	set(value):
		width = value
		queue_redraw()
## Distance the head travels down (to the floor).
@export var drop: float = 64.0:
	set(value):
		drop = value
		queue_redraw()
@export var head_height: float = 14.0
@export var interval: float = 2.6
@export var warn_time: float = 0.7
@export var slam_time: float = 0.12
@export var hold_time: float = 0.35
@export var rise_time: float = 0.8
## Start partway through the cycle (seconds), so presses in a row slam in turn.
@export var offset: float = 0.0
@export var damage: int = 1
@export var knockback: float = 220.0

var _t: float = 0.0
var _y: float = 0.0
var _hitbox: Area2D
var _hit_shape: CollisionShape2D
var _slammed: bool = false


func _ready() -> void:
	queue_redraw()
	if Engine.is_editor_hint():
		return
	_t = offset
	_hitbox = Area2D.new()
	_hitbox.set_script(preload("res://components/hitbox.gd"))
	_hitbox.set("damage", damage)
	_hitbox.set("knockback", knockback)
	_hitbox.collision_layer = 16
	_hitbox.collision_mask = 0
	_hit_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width - 4.0, head_height)
	_hit_shape.shape = rect
	_hit_shape.disabled = true
	_hitbox.add_child(_hit_shape)
	add_child(_hitbox)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t = fmod(_t + delta, interval + warn_time + slam_time + hold_time + rise_time)
	var dangerous: bool = false
	if _t < interval:
		_y = 0.0
	elif _t < interval + warn_time:
		_y = 0.0
	elif _t < interval + warn_time + slam_time:
		_y = drop * (_t - interval - warn_time) / slam_time
		dangerous = true
	elif _t < interval + warn_time + slam_time + hold_time:
		_y = drop
		dangerous = true
	else:
		_y = drop * (1.0 - (_t - interval - warn_time - slam_time - hold_time) / rise_time)
	_hit_shape.position = Vector2(width * 0.5, 6.0 + _y - head_height * 0.5)
	var down: bool = _t >= interval + warn_time + slam_time
	if down and not _slammed:
		AudioManager.play_at(&"crusher_slam", global_position + Vector2(width * 0.5, drop))
	_slammed = down
	if _hit_shape.disabled == dangerous:
		_hit_shape.set_deferred("disabled", not dangerous)
		if dangerous:
			_hitbox.call("reset_hits")
	queue_redraw()


func is_warning() -> bool:
	return _t >= interval and _t < interval + warn_time


func _draw() -> void:
	var warn: bool = not Engine.is_editor_hint() and is_warning()
	var shake: float = (1.0 if int(_t * 30.0) % 2 == 0 else -1.0) if warn else 0.0
	# Frame beam and piston.
	draw_rect(Rect2(-4.0, -6.0, width + 8.0, 6.0), STEEL[1])
	draw_rect(Rect2(-4.0, -6.0, width + 8.0, 1.0), STEEL[3])
	draw_rect(Rect2(width * 0.5 - 2.0, 0.0, 4.0, _y + 6.0 - head_height), STEEL[2])
	draw_rect(Rect2(width * 0.5 - 2.0, 0.0, 1.0, _y + 6.0 - head_height), STEEL[3])
	# Warning lamp on the frame.
	draw_rect(Rect2(width + 1.0, -9.0, 3.0, 3.0), LAMP_ON if warn and int(_t * 12.0) % 2 == 0 else LAMP_OFF)
	# Head.
	var top: float = 6.0 + _y - head_height
	var r := Rect2(shake, top, width, head_height)
	draw_rect(r, STEEL[1])
	draw_rect(Rect2(r.position, Vector2(width, 2.0)), STEEL[2])
	var s: float = 0.0
	while s < width:
		draw_rect(Rect2(shake + s, top + head_height - 3.0, 3.0, 3.0), HAZARD)
		s += 6.0
	draw_rect(r, INK, false, 1.0)
	# Guide marks on the floor where it lands.
	if not Engine.is_editor_hint():
		draw_rect(Rect2(0.0, drop + 5.0, width, 1.0), Color(0.82, 0.55, 0.29, 0.6))
