@tool
extends "res://levels/objects/block.gd"
## A platform that gives way: shakes for a moment after the player lands on it, falls away,
## and comes back after a while. Used for collapsing overpasses and rotten floors.

@export var crumble_delay: float = 1.0
@export var respawn_time: float = 3.0
@export var fall_distance: float = 40.0
## Off: only collapse() brings it down (the Warlord's landings), not the player standing on it.
@export var player_triggered: bool = true

var _timer: float = -1.0
var _down: bool = false
var _home: Vector2 = Vector2.ZERO
var _sensor: Area2D


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	add_to_group("crumbles")
	_sensor = Area2D.new()
	_sensor.collision_layer = 0
	_sensor.collision_mask = 2
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(size_tiles.x * TILE - 2.0, 4.0)
	s.shape = r
	s.position = Vector2(size_tiles.x * TILE * 0.5, -2.0)
	_sensor.add_child(s)
	add_child(_sensor)
	_sensor.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if player_triggered and body.is_in_group("player"):
		collapse()


## Starts the shake; the platform falls after crumble_delay and comes back after respawn_time.
func collapse() -> void:
	if not _down and _timer < 0.0:
		_timer = crumble_delay
		_home = position
		AudioManager.play_at(&"platform_crack", _center())


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _timer < 0.0:
		return
	_timer -= delta
	if not _down:
		position.x = _home.x + (1.0 if int(_timer * 40.0) % 2 == 0 else 0.0)  # shake
		if _timer <= 0.0:
			_fall()


func _center() -> Vector2:
	return global_position + Vector2(size_tiles.x * TILE * 0.5, 0.0)


func _fall() -> void:
	_down = true
	AudioManager.play_at(&"platform_collapse", _center())
	var home: Vector2 = _home
	position = home
	_shape.set_deferred("disabled", true)
	var t := create_tween()
	t.tween_property(self, "position:y", home.y + fall_distance, 0.4).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.4)
	t.tween_interval(respawn_time)
	t.tween_callback(func() -> void:
		position = home
		_shape.set_deferred("disabled", false)
		_down = false
		_timer = -1.0)
	t.tween_property(self, "modulate:a", 1.0, 0.3)
