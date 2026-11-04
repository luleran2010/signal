@tool
extends Area2D
## Collectible: food, devices, ammo or cure dose. Bobs gently; collected on touch.
## Drawn with its item icon (art/sprites/item_*.png); falls back to a coloured square.

const ICONS: Dictionary = {
	"food": preload("res://art/sprites/item_food.png"),
	"devices": preload("res://art/sprites/item_devices.png"),
	"ammo": preload("res://art/sprites/item_ammo.png"),
	"cure": preload("res://art/sprites/item_cure.png"),
}
const COLORS: Dictionary = {
	"food": Color("d18e4a"),
	"devices": Color("7a8f9a"),
	"ammo": Color("e8b96e"),
	"cure": Color("c8f05a"),
}

@export_enum("food", "devices", "ammo", "cure") var kind: String = "food":
	set(value):
		kind = value
		queue_redraw()
@export var amount: int = 1
@export var bob_height: float = 2.0

var _time: float = 0.0


func _ready() -> void:
	collision_layer = 32
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 7.0
	shape.shape = circle
	add_child(shape)
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		if kind == "ammo" and amount == 1:
			amount = 6


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var y: float = roundf(sin(_time * 4.0) * bob_height)
	var icon: Texture2D = ICONS.get(kind)
	if icon:
		draw_texture(icon, Vector2(-icon.get_width() * 0.5, -icon.get_height() * 0.5 + y).round())
		return
	var c: Color = COLORS.get(kind, Color.WHITE)
	draw_rect(Rect2(-4.0, -4.0 + y, 8.0, 8.0), c.darkened(0.4))
	draw_rect(Rect2(-3.0, -3.0 + y, 6.0, 6.0), c)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("collect") and body.collect(kind, amount):
		queue_free()
