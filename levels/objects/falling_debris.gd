@tool
extends Node2D
## Falling debris: chunks of concrete drop from this point, one at a time, while the player is
## within `active_range` horizontally. Each drop is announced by a trickle of dust and a shadow
## on the ground below. Place it at the ceiling or high in the air above the path.

const ROCK_SCENE: PackedScene = preload("res://levels/objects/debris_rock.tscn")
const DUST := Color("958d82")
const DUST_DARK := Color("57524f")
const SHADOW := Color(0.05, 0.05, 0.07, 0.55)

@export var interval: Vector2 = Vector2(1.6, 2.6)
@export var warn_time: float = 0.7
@export var active_range: float = 140.0
## Random sideways spread of each drop, in pixels.
@export var spread: float = 8.0

var _timer: float = 1.0
var _warning: float = 0.0
var _drop_x: float = 0.0
var _floor_y: float = -1.0
var _time: float = 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	if _warning > 0.0:
		_warning -= delta
		queue_redraw()
		if _warning <= 0.0:
			_drop()
		return
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null or absf(player.global_position.x - global_position.x) > active_range:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = randf_range(interval.x, interval.y)
		_warning = warn_time
		_drop_x = roundf(randf_range(-spread, spread))
		_floor_y = _find_floor()


func _find_floor() -> float:
	var from: Vector2 = global_position + Vector2(_drop_x, 4.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 400.0), 1 | 128)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return hit["position"].y - global_position.y if not hit.is_empty() else -1.0


func _drop() -> void:
	var rock: Node2D = ROCK_SCENE.instantiate()
	rock.position = position + Vector2(_drop_x, 0.0)
	get_parent().add_child(rock)
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-4.0, -2.0, 8.0, 4.0), Color(0.82, 0.27, 0.18, 0.8))
		return
	if _warning <= 0.0:
		return
	for i in 4:
		var fall: float = fmod(_time * 70.0 + i * 13.0, 48.0)
		draw_rect(Rect2(_drop_x + float(i % 3 - 1), roundf(fall), 1.0, 1.0), DUST if i % 2 == 0 else DUST_DARK)
	if _floor_y > 0.0:
		var grow: float = 1.0 - clampf(_warning / warn_time, 0.0, 1.0)
		var w: float = roundf(4.0 + 8.0 * grow)
		draw_rect(Rect2(_drop_x - roundf(w * 0.5), _floor_y - 1.0, w, 1.0), SHADOW)
