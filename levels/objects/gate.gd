@tool
extends StaticBody2D
## A barrier that a script opens or closes: a rusty shutter that rattles down, or a rubble pile
## that collapses. Used to lock boss arenas. Sized in 16 px tiles from its top-left corner.

const TILE: int = 16
const INK := Color("0e0e12")
const STEEL := [Color("1e2630"), Color("2f3d4a"), Color("4a5d6b"), Color("7a8f9a")]
const STONE := [Color("2c2a2f"), Color("3f3c3e"), Color("57524f"), Color("736c65"), Color("958d82")]
const RUST := Color("8a4f2c")

@export var size_tiles: Vector2i = Vector2i(1, 4):
	set(value):
		size_tiles = value
		_rebuild()
@export_enum("shutter", "rubble") var look: String = "shutter":
	set(value):
		look = value
		queue_redraw()
@export var closed: bool = true:
	set(value):
		closed = value
		if _shape:
			_shape.set_deferred("disabled", not closed)  # safe during physics callbacks
		if Engine.is_editor_hint():
			_gone = 0.0 if closed else 1.0
		queue_redraw()
@export var move_time: float = 0.5

## 0 = fully shown, 1 = fully gone (animates while opening or closing).
var _gone: float = 0.0
var _shape: CollisionShape2D


func _ready() -> void:
	_gone = 0.0 if closed else 1.0
	_rebuild()


func open() -> void:
	if not closed:
		return
	closed = false
	_door_sound(0.0)
	var t := create_tween()
	t.tween_method(_set_gone, 0.0, 1.0, move_time)


func close() -> void:
	if closed:
		return
	closed = true
	_door_sound(0.2)
	var t := create_tween()
	t.tween_method(_set_gone, 1.0, 0.0, move_time * 0.5)


func _door_sound(pitch: float) -> void:
	if not Engine.is_editor_hint():
		AudioManager.play_at(&"door_open", global_position + Vector2(size_tiles * TILE) * 0.5, 0.0, pitch)


func _set_gone(value: float) -> void:
	_gone = value
	queue_redraw()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape)
	var px := Vector2(size_tiles * TILE)
	var rect := RectangleShape2D.new()
	rect.size = px
	_shape.shape = rect
	_shape.position = px * 0.5
	_shape.disabled = not closed
	collision_layer = 1
	collision_mask = 0
	queue_redraw()


func _draw() -> void:
	var px := Vector2(size_tiles * TILE)
	if _gone >= 1.0:
		return
	if look == "rubble":
		_draw_rubble(px)
	else:
		_draw_shutter(px)


## Slats roll up into the top as it opens.
func _draw_shutter(px: Vector2) -> void:
	var h: float = roundf(px.y * (1.0 - _gone))
	draw_rect(Rect2(0.0, 0.0, px.x, h), STEEL[1])
	var y: float = 0.0
	var i: int = 0
	while y < h:
		draw_rect(Rect2(1.0, y, px.x - 2.0, 1.0), STEEL[3] if i % 2 == 0 else STEEL[2])
		draw_rect(Rect2(1.0, y + 3.0, px.x - 2.0, 1.0), STEEL[0])
		if i % 3 == 1:
			draw_rect(Rect2(3.0 + float(i % 5), y + 1.0, 2.0, 2.0), RUST)
		y += 4.0
		i += 1
	draw_rect(Rect2(0.0, h - 2.0, px.x, 2.0), INK)
	draw_rect(Rect2(0.0, 0.0, 1.0, h), INK)
	draw_rect(Rect2(px.x - 1.0, 0.0, 1.0, h), INK)


## Stacked stones that sink and spread as it collapses.
func _draw_rubble(px: Vector2) -> void:
	var sink: float = roundf(px.y * _gone)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var rows: int = int(px.y / 6.0)
	for r in rows:
		var y: float = px.y - 6.0 * (r + 1) + sink
		if y >= px.y:
			continue
		var x: float = -2.0 + float(rng.randi_range(0, 3))
		while x < px.x:
			var w: float = float(rng.randi_range(5, 10))
			var c: Color = STONE[rng.randi_range(0, STONE.size() - 1)]
			var rh: float = minf(6.0, px.y - y)
			draw_rect(Rect2(x, y, w - 1.0, rh - 1.0), c)
			draw_rect(Rect2(x, y, w - 1.0, 1.0), c.lightened(0.15))
			x += w
