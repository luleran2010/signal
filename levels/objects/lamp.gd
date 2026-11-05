@tool
extends Node2D
## Standing work lamp for dark levels. Lit lamps light the area around them; an unlit lamp
## can be switched on with the interact key (E). Origin is on the floor.

const LightTexture = preload("res://levels/objects/light_texture.gd")
const INTERACTABLE: PackedScene = preload("res://levels/objects/interactable.tscn")
const INK := Color("0e0e12")
const STEEL := Color("2f3d4a")
const STEEL_LIGHT := Color("4a5d6b")
const BULB_OFF := Color("3f3c3e")
const BULB_ON := Color("f0d29a")
const BULB_HOT := Color("ddd5c4")

@export var lit: bool = false:
	set(value):
		lit = value
		_update_light()
		queue_redraw()
@export var switchable: bool = true
@export var radius: int = 80
@export var energy: float = 1.0
@export var color: Color = Color("e8b96e")

var _light: PointLight2D
var _switch: Area2D


func _ready() -> void:
	_light = PointLight2D.new()
	_light.texture = LightTexture.make(radius)
	_light.position = Vector2(0.0, -22.0)
	_light.color = color
	add_child(_light)
	_update_light()
	if Engine.is_editor_hint() or lit or not switchable:
		return
	_switch = INTERACTABLE.instantiate()
	_switch.set("prompt_key", "LAMP_SWITCH")
	_switch.set("action", &"lamp")
	_switch.set("size", Vector2(24.0, 32.0))
	add_child(_switch)
	_switch.interacted.connect(func(_a: StringName) -> void: switch_on())


func switch_on() -> void:
	if lit:
		return
	lit = true
	if _switch:
		_switch.queue_free()
		_switch = null
	if _light:
		_light.energy = 0.0
		create_tween().tween_property(_light, "energy", energy, 0.25)


func _update_light() -> void:
	if _light:
		_light.enabled = lit
		_light.energy = energy


func _draw() -> void:
	# Tripod legs, pole, and a caged lamp head.
	draw_line(Vector2(0, -10), Vector2(-4, 0), INK, 1.0)
	draw_line(Vector2(0, -10), Vector2(4, 0), INK, 1.0)
	draw_rect(Rect2(-1.0, -20.0, 2.0, 11.0), STEEL)
	draw_rect(Rect2(-1.0, -20.0, 1.0, 11.0), STEEL_LIGHT)
	draw_rect(Rect2(-4.0, -26.0, 8.0, 6.0), INK)
	draw_rect(Rect2(-3.0, -25.0, 6.0, 4.0), BULB_ON if lit else BULB_OFF)
	if lit:
		draw_rect(Rect2(-1.0, -24.0, 2.0, 2.0), BULB_HOT)
	draw_rect(Rect2(-1.0, -25.0, 1.0, 4.0), INK)
	draw_rect(Rect2(1.0, -25.0, 1.0, 4.0), INK)
