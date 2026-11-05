@tool
extends "res://levels/objects/sized_area.gd"
## A ruined shelter in the Dead Zone: standing under its roof keeps the storm's ambient radiation,
## gusts and lightning off the player. Size = the sheltered area; the roof is drawn along the top.

const CONCRETE := [Color("2c2a2f"), Color("3f3c3e"), Color("57524f"), Color("736c65")]
const SAFE := Color(0.5, 0.71, 0.16, 0.10)
const INK := Color("0e0e12")

var _player_inside: bool = false


func _ready() -> void:
	super()
	collision_layer = 0
	collision_mask = 2
	add_to_group("shelters")
	if not Engine.is_editor_hint():
		body_entered.connect(func(b: Node2D) -> void: _set_inside(b, true))
		body_exited.connect(func(b: Node2D) -> void: _set_inside(b, false))


func _set_inside(body: Node2D, value: bool) -> void:
	if body.is_in_group("player"):
		_player_inside = value
		queue_redraw()


func has_player() -> bool:
	return _player_inside


## True if `body` is inside any shelter in the scene.
static func covers(tree: SceneTree, body: Node2D) -> bool:
	for s in tree.get_nodes_in_group("shelters"):
		if s.has_method("has_player") and s.has_player() and body.is_in_group("player"):
			return true
	return false


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SAFE if _player_inside or Engine.is_editor_hint() else Color(SAFE, 0.05))
	# Slab roof with a broken edge, and two pillars.
	draw_rect(Rect2(-4.0, -6.0, size.x + 8.0, 6.0), CONCRETE[2])
	draw_rect(Rect2(-4.0, -6.0, size.x + 8.0, 1.0), CONCRETE[3])
	draw_rect(Rect2(-4.0, -1.0, size.x + 8.0, 1.0), INK)
	for i in 5:
		draw_rect(Rect2(size.x + 4.0 - float(i) * 3.0, -7.0 - float(i % 2), 2.0, 1.0), CONCRETE[1])
	for x in [2.0, size.x - 6.0]:
		draw_rect(Rect2(x, 0.0, 4.0, size.y), CONCRETE[1])
		draw_rect(Rect2(x, 0.0, 1.0, size.y), CONCRETE[2])
