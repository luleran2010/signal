@tool
extends "res://levels/objects/sized_area.gd"
## Set-piece trigger: the first time the player walks in, an alarm sounds. The screen pulses red,
## a warning shows, and every target with an activate() method (rising liquid, gates) starts.
## Used for the reactor alarm in the Irradiated Factory.

@export var targets: Array[NodePath] = []
@export var message_key: String = "TOAST_REACTOR_ALARM"
@export var pulse_color: Color = Color(0.82, 0.18, 0.12, 0.22)
@export var pulse_rate: float = 2.2

## Seconds the siren wails after the alarm goes off.
@export var siren_time: float = 4.0

var triggered: bool = false
var _overlay: ColorRect
var _time: float = 0.0


func _ready() -> void:
	super()
	collision_layer = 0
	collision_mask = 2
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if triggered or not body.is_in_group("player"):
		return
	triggered = true
	for p in targets:
		var t: Node = get_node_or_null(p)
		if t and t.has_method("activate"):
			t.activate()
	EventBus.toast.emit(tr(message_key))
	AudioManager.play_loop_for(&"alarm_siren", siren_time)
	var layer := CanvasLayer.new()
	layer.layer = 5
	_overlay = ColorRect.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.color = pulse_color
	layer.add_child(_overlay)
	add_child(layer)


func _process(delta: float) -> void:
	if _overlay == null:
		return
	_time += delta
	var a: float = 0.5 + 0.5 * sin(_time * TAU * pulse_rate * 0.5)
	_overlay.color = Color(pulse_color, pulse_color.a * a)
