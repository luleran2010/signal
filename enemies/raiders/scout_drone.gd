extends "res://enemies/enemy.gd"
## Kiln scout drone: flies (no gravity), hovers above the player and shines a red marker beam on
## them. The beam slowly irradiates the player, and while it sees the player it marks them for
## riflemen nearby (they see further and aim faster). Fragile; shoot it down first. Always drops devices.

const BEAM := Color(0.82, 0.27, 0.18, 0.35)
const BEAM_DOT := Color(0.94, 0.33, 0.2, 0.9)


func _init() -> void:
	hit_sound = &"raider_shield_block"
	death_sound = &"explosion"

@export_group("Flight")
@export var fly_speed: float = 60.0
@export var hover_height: float = 64.0
## Keeps this far to the side of the player while hovering.
@export var hover_offset: float = 36.0
@export var patrol_range: float = 48.0
@export var bob_amount: float = 2.0
@export var fall_speed: float = 220.0

@export_group("Marking")
@export var mark_radius: float = 280.0
@export var mark_time: float = 1.0
## Radiation per second added to the player while the beam is on them.
@export var beam_radiation_per_second: float = 5.0

var _home: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _spotting: bool = false
var _beam_sound: AudioStreamPlayer2D


func _ready() -> void:
	super()
	_home = global_position
	_time = randf() * TAU
	AudioManager.attach_loop(self, &"drone_hover_loop", -8.0)
	_beam_sound = AudioManager.attach_loop(self, &"drone_beam_loop", -6.0, false)


func _physics_process(delta: float) -> void:
	_time += delta
	_update_attention(delta)
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	_spotting = player != null and _can_see(player)
	if _spotting != _beam_sound.playing:
		if _spotting:
			_beam_sound.play()
		else:
			_beam_sound.stop()
	var target: Vector2
	if _spotting:
		var side: float = signf(global_position.x - player.global_position.x)
		if side == 0.0:
			side = 1.0
		target = player.global_position + Vector2(side * hover_offset, -hover_height)
		direction = 1 if player.global_position.x > global_position.x else -1
		_mark_riflemen()
		if player.has_method("add_radiation"):
			player.add_radiation(beam_radiation_per_second * delta)
	else:
		if absf(global_position.x - _home.x) >= patrol_range:
			direction = 1 if global_position.x < _home.x else -1
		target = Vector2(global_position.x + direction * 16.0, _home.y)
	target.y += sin(_time * 3.0) * bob_amount
	var to: Vector2 = target - global_position
	velocity = to.limit_length(fly_speed) if to.length() > 2.0 else Vector2.ZERO
	if _stagger > 0.0:
		_stagger -= delta
		velocity *= 0.3
	move_and_slide()
	visual.scale.x = direction
	queue_redraw()


func _mark_riflemen() -> void:
	for r in get_tree().get_nodes_in_group("riflemen"):
		if r is Node2D and (r as Node2D).global_position.distance_to(global_position) <= mark_radius:
			r.mark(mark_time)


func _on_hit(hitbox: Area2D) -> void:
	_refocus()
	health.take_damage(hitbox.get("damage"))
	_stagger = 0.15
	visual.modulate = Color(3, 3, 3)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.12)


func _draw() -> void:
	if not _spotting:
		return
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to: Vector2 = player.global_position + Vector2(0.0, -14.0) - global_position
	draw_line(Vector2(3.0 * direction, 1.0), to, BEAM, 1.0)
	draw_rect(Rect2(to.round() - Vector2(1, 1), Vector2(3, 3)), BEAM_DOT)
