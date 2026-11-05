@tool
extends "res://levels/objects/pickup.gd"
## A gun lying in a level (shotgun, rifle). Touching it adds the gun and puts it in hand.
## On a replay, once the gun is owned, it is a box of ammo instead.

const GUN_DARK := Color("1e2630")
const GUN_MID := Color("4a5d6b")
const GUN_LIGHT := Color("7a8f9a")
const WOOD := Color("8a4f2c")
const WOOD_DARK := Color("66392a")

@export var weapon_id: StringName = &"shotgun":
	set(value):
		weapon_id = value
		queue_redraw()


func _ready() -> void:
	super()
	if not Engine.is_editor_hint() and GameState.has_weapon(weapon_id):
		kind = "ammo"
		amount = 6


func _on_body_entered(body: Node2D) -> void:
	if kind == "ammo":
		super(body)
	elif body.has_method("collect") and body.collect("weapon:" + String(weapon_id), 1):
		queue_free()


func _draw() -> void:
	if kind == "ammo" and not Engine.is_editor_hint():
		super()
		return
	var y: float = roundf(sin(_time * 4.0) * bob_height)
	# A faint glint ring so the gun reads as a pickup.
	draw_rect(Rect2(-9.0, -5.0 + y, 18.0, 9.0), Color(0.91, 0.73, 0.43, 0.18))
	if weapon_id == &"rifle":
		draw_rect(Rect2(-8.0, -1.0 + y, 16.0, 2.0), GUN_MID)
		draw_rect(Rect2(-8.0, -1.0 + y, 16.0, 1.0), GUN_LIGHT)
		draw_rect(Rect2(-2.0, -3.0 + y, 5.0, 2.0), GUN_DARK)  # scope
		draw_rect(Rect2(-8.0, 0.0 + y, 5.0, 3.0), WOOD)
		draw_rect(Rect2(-8.0, 2.0 + y, 4.0, 1.0), WOOD_DARK)
		draw_rect(Rect2(0.0, 1.0 + y, 1.0, 2.0), GUN_DARK)
	else:
		draw_rect(Rect2(-6.0, -2.0 + y, 12.0, 3.0), GUN_MID)
		draw_rect(Rect2(-6.0, -2.0 + y, 12.0, 1.0), GUN_LIGHT)
		draw_rect(Rect2(-7.0, -1.0 + y, 4.0, 4.0), WOOD)
		draw_rect(Rect2(-7.0, 2.0 + y, 3.0, 1.0), WOOD_DARK)
		draw_rect(Rect2(1.0, 1.0 + y, 3.0, 1.0), WOOD)  # pump
