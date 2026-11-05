extends "res://components/hitbox.gd"
## Grenade blast: hurts the player once if inside the radius during the first frames,
## then shows an expanding flash and smoke ring and removes itself.

const COLORS := [Color("f0d29a"), Color("e8b96e"), Color("d1452e"), Color("57524f")]

@export var radius: float = 22.0
## Seconds the blast can hurt (the flash lasts longer).
@export var active_time: float = 0.12
@export var show_time: float = 0.45
## Sound from audio/sfx/ (lightning strikes set "thunder").
@export var sound: StringName = &"explosion"

var _age: float = 0.0
var _shape: CollisionShape2D


func _ready() -> void:
	super()
	max_hits = 1
	AudioManager.play_at(sound, global_position)
	_shape = CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	_shape.shape = circle
	add_child(_shape)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= active_time and not _shape.disabled:
		_shape.set_deferred("disabled", true)
	if _age >= show_time:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_age / show_time, 0.0, 1.0)
	var r: float = roundf(radius * (0.5 + 0.6 * t))
	var col: Color = COLORS[mini(int(t * COLORS.size()), COLORS.size() - 1)]
	if t < 0.35:
		draw_circle(Vector2.ZERO, r, col)
		draw_circle(Vector2.ZERO, roundf(r * 0.5), COLORS[0])
	else:
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 20, col, 2.0)
		for i in 6:
			var a: float = TAU * float(i) / 6.0 + t
			draw_rect(Rect2((Vector2(cos(a), sin(a)) * r * 0.8).round(), Vector2(2, 2)), COLORS[3])
