extends Node2D
## Dead Zone storm, one per level: ambient radiation everywhere outside shelters, gusts of wind that
## shove the player (dust warns which way first), and lightning that strikes near the player (a
## glowing column warns where). Rain streaks over the screen. Shelters (shelter.gd) keep it all off.

const Shelter = preload("res://levels/objects/shelter.gd")
const EXPLOSION_SCENE: PackedScene = preload("res://enemies/raiders/explosion.tscn")
const RAIN := Color(0.72, 0.85, 0.55, 0.35)
const DUST := Color(0.58, 0.55, 0.51, 0.55)
const BOLT := Color("e8ffc0")
const GLOW := Color(0.78, 0.94, 0.35, 0.35)

@export_group("Radiation")
## Radiation per second outside shelters (the bar is 100).
@export var radiation_per_second: float = 5.0

@export_group("Gusts")
@export var gust_interval: Vector2 = Vector2(7.0, 11.0)
@export var gust_warning: float = 1.2
@export var gust_time: float = 2.0
## Pixels per second the wind pushes the player.
@export var gust_speed: float = 50.0

@export_group("Lightning")
@export var lightning_interval: Vector2 = Vector2(3.5, 6.5)
@export var lightning_warning: float = 0.9
## Strikes land within this many pixels of the player.
@export var lightning_spread: float = 56.0
@export var lightning_radius: float = 12.0

var gust_dir: int = 0
var _gust_t: float = 0.0
var _gust_phase: int = 0  # 0 calm, 1 warning, 2 blowing
var _bolt_t: float = 0.0
var _bolt_at: Vector2 = Vector2.ZERO
var _bolt_warning: float = -1.0
var _flash: float = 0.0
var _time: float = 0.0
var _overlay: Control
var strikes: int = 0


func _ready() -> void:
	z_index = 5
	AudioManager.set_ambience(&"ambience_storm_loop", 2)
	_gust_t = randf_range(gust_interval.x, gust_interval.y)
	_bolt_t = randf_range(lightning_interval.x, lightning_interval.y)
	var layer := CanvasLayer.new()
	layer.layer = 4
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	layer.add_child(_overlay)
	add_child(layer)


func is_gusting() -> bool:
	return _gust_phase == 2


func _player() -> CharacterBody2D:
	return get_tree().get_first_node_in_group("player") as CharacterBody2D


func _physics_process(delta: float) -> void:
	_time += delta
	_flash = maxf(0.0, _flash - delta * 3.0)
	var player: CharacterBody2D = _player()
	var sheltered: bool = player != null and Shelter.covers(get_tree(), player)
	if player and not sheltered and player.has_method("add_radiation"):
		player.add_radiation(radiation_per_second * delta)
	_update_gust(delta, player, sheltered)
	_update_lightning(delta, player, sheltered)
	queue_redraw()
	_overlay.queue_redraw()


func _update_gust(delta: float, player: CharacterBody2D, sheltered: bool) -> void:
	_gust_t -= delta
	match _gust_phase:
		0:
			if _gust_t <= 0.0:
				_gust_phase = 1
				_gust_t = gust_warning
				gust_dir = 1 if randf() < 0.5 else -1
		1:
			if _gust_t <= 0.0:
				_gust_phase = 2
				_gust_t = gust_time
				AudioManager.play(&"melee_swing_heavy", -2.0, -0.45)
		2:
			if player and not sheltered and player.get("state") != 3:  # not while dead
				player.move_and_collide(Vector2(gust_dir * gust_speed * delta, 0.0))
			if _gust_t <= 0.0:
				_gust_phase = 0
				_gust_t = randf_range(gust_interval.x, gust_interval.y)


func _update_lightning(delta: float, player: CharacterBody2D, sheltered: bool) -> void:
	if _bolt_warning >= 0.0:
		_bolt_warning -= delta
		if _bolt_warning < 0.0:
			_strike()
		return
	_bolt_t -= delta
	if _bolt_t > 0.0 or player == null:
		return
	_bolt_t = randf_range(lightning_interval.x, lightning_interval.y)
	if sheltered:
		return
	var x: float = player.global_position.x + randf_range(-lightning_spread, lightning_spread)
	var from := Vector2(x, player.global_position.y - 200.0)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 400.0), 1 | 128))
	if hit.is_empty():
		return
	_bolt_at = hit["position"]
	_bolt_warning = lightning_warning


func _strike() -> void:
	strikes += 1
	_flash = 1.0
	var blast: Node2D = EXPLOSION_SCENE.instantiate()
	blast.set("radius", lightning_radius)
	blast.set("sound", &"thunder")
	blast.global_position = _bolt_at + Vector2(0.0, -6.0)
	get_parent().add_child(blast)


## World-space warnings: the glowing column where lightning will strike, and the bolt itself.
func _draw() -> void:
	if _bolt_warning >= 0.0:
		var p: Vector2 = to_local(_bolt_at)
		var pulse: float = 0.5 + 0.5 * sin(_time * 30.0)
		draw_rect(Rect2(p.x - 3.0, p.y - 180.0, 6.0, 180.0), Color(GLOW, GLOW.a * (0.5 + 0.5 * pulse)))
		draw_rect(Rect2(p.x - 6.0, p.y - 2.0, 12.0, 2.0), Color(GLOW, 0.8))
	if _flash > 0.6:
		var p2: Vector2 = to_local(_bolt_at)
		var x: float = p2.x
		var y: float = p2.y - 180.0
		var rng := RandomNumberGenerator.new()
		rng.seed = strikes
		while y < p2.y:
			var nx: float = x + rng.randf_range(-4.0, 4.0)
			draw_line(Vector2(x, y), Vector2(nx, y + 12.0), BOLT, 2.0)
			x = nx
			y += 12.0


## Screen-space weather: rain, dust in a gust, the lightning flash.
func _draw_overlay() -> void:
	var size: Vector2 = _overlay.size
	var wind: float = float(gust_dir) * (6.0 if _gust_phase == 2 else (2.0 if _gust_phase == 1 else 0.0))
	for i in 40:
		var x: float = fposmod(float(i) * 37.0 + _time * (40.0 + wind * 20.0), size.x)
		var y: float = fposmod(float(i) * 53.0 + _time * 220.0, size.y)
		_overlay.draw_line(Vector2(x, y), Vector2(x - 2.0 - wind, y + 6.0), RAIN, 1.0)
	if _gust_phase >= 1:
		for i in 24:
			var x2: float = fposmod(float(i) * 71.0 + _time * 160.0 * float(gust_dir), size.x)
			var y2: float = fposmod(float(i) * 29.0 + sin(_time * 3.0 + float(i)) * 6.0, size.y)
			_overlay.draw_rect(Rect2(roundf(x2), roundf(y2), 3.0 if _gust_phase == 2 else 1.0, 1.0), DUST)
	if _flash > 0.0:
		_overlay.draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 1.0, 0.75, _flash * 0.35))
