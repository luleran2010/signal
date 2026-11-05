@tool
extends StaticBody2D
## Factory conveyor belt sized in 16 px tiles: carries anything standing on it (player and
## enemies) at `belt_speed` pixels per second (negative = to the left). Rollers turn to match.

const TILE: int = 16
const FRAME := Color("2f3d4a")
const FRAME_DARK := Color("1e2630")
const BELT := Color("2c2a2f")
const BELT_MARK := Color("57524f")
const HAZARD := Color("d18e4a")
const INK := Color("0e0e12")

@export var size_tiles: Vector2i = Vector2i(6, 1):
	set(value):
		size_tiles = value
		_rebuild()
@export var belt_speed: float = 40.0:
	set(value):
		belt_speed = value
		constant_linear_velocity = Vector2(belt_speed, 0.0)

var _shape: CollisionShape2D
var _offset: float = 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	constant_linear_velocity = Vector2(belt_speed, 0.0)
	_rebuild()
	if not Engine.is_editor_hint():
		var hum: AudioStreamPlayer2D = AudioManager.attach_loop(self, &"conveyor_loop", -10.0)
		hum.position = Vector2(size_tiles.x * TILE * 0.5, 0.0)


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
	queue_redraw()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_offset = fmod(_offset + belt_speed * delta, 8.0)
	queue_redraw()


func _draw() -> void:
	var px := Vector2(size_tiles * TILE)
	draw_rect(Rect2(Vector2.ZERO, px), FRAME_DARK)
	draw_rect(Rect2(0.0, 0.0, px.x, 4.0), BELT)
	# Belt markings slide along with the belt.
	var x: float = fposmod(_offset, 8.0) - 8.0
	while x < px.x:
		if x >= 0.0:
			draw_rect(Rect2(x, 1.0, 3.0, 2.0), BELT_MARK)
		x += 8.0
	draw_rect(Rect2(0.0, 4.0, px.x, 1.0), INK)
	# Rollers under the belt.
	var r: float = 4.0
	while r < px.x:
		draw_rect(Rect2(r - 2.0, 6.0, 4.0, 4.0), FRAME)
		var spoke: int = int(absf(_offset)) % 2
		draw_rect(Rect2(r - 1.0 + spoke, 7.0, 1.0, 2.0), BELT_MARK)
		r += 8.0
	# Hazard stripes along the bottom edge.
	var s: float = 0.0
	while s < px.x:
		draw_rect(Rect2(s, px.y - 3.0, 4.0, 3.0), HAZARD)
		s += 8.0
	draw_rect(Rect2(0.0, 0.0, 1.0, px.y), INK)
	draw_rect(Rect2(px.x - 1.0, 0.0, 1.0, px.y), INK)
