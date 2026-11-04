@tool
extends Area2D
## An intel document lying in a level. Collected on touch; never respawns once collected.

@export var document_id: StringName = &"":
	set(value):
		document_id = value
		queue_redraw()
@export var bob_height: float = 1.5

var _time: float = 0.0
var _is_story: bool = true


func _ready() -> void:
	collision_layer = 32
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12.0, 14.0)
	shape.shape = rect
	add_child(shape)
	if Engine.is_editor_hint():
		return
	var doc: Resource = GameState.get_document(document_id)
	if doc == null:
		push_warning("IntelPickup: unknown document %s" % document_id)
		queue_free()
		return
	if GameState.has_intel(document_id):
		queue_free()
		return
	_is_story = doc.is_story
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var y: float = roundf(sin(_time * 3.0) * bob_height)
	var paper: Color = Color("ddd5c4") if _is_story else Color("b9b0a1")
	var mark: Color = Color("e8b96e") if _is_story else Color("7fb52a")
	# Glow ring so intel reads at a glance.
	draw_rect(Rect2(-6.0, -7.0 + y, 12.0, 14.0), Color(mark, 0.25))
	draw_rect(Rect2(-4.0, -5.0 + y, 8.0, 10.0), paper)
	for i in 3:
		draw_rect(Rect2(-3.0, -3.0 + i * 2.0 + y, 6.0 if i < 2 else 4.0, 1.0), Color("736c65"))
	draw_rect(Rect2(2.0, -5.0 + y, 2.0, 2.0), mark)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	var doc: Resource = GameState.get_document(document_id)
	if GameState.add_intel(document_id):
		EventBus.toast.emit(tr("TOAST_INTEL_FOUND") % tr(doc.title_key))
	queue_free()
