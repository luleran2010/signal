@tool
extends "res://levels/objects/sized_area.gd"
## Boss arena trigger. When the player walks in, the entry gate closes behind them, the arena
## lamps switch on and the boss wakes. When the boss dies, every gate opens.
## Burrow markers (Marker2D children named Burrow*) are passed to the boss as its burrow mouths.

@export var boss_path: NodePath
@export var gate_paths: Array[NodePath] = []
## Lamps (lamp.tscn) switched on when the fight starts.
@export var lamp_paths: Array[NodePath] = []

var _started: bool = false


func _ready() -> void:
	super()
	collision_layer = 0
	collision_mask = 2
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		EventBus.boss_defeated.connect(_on_boss_defeated)


func _on_body_entered(body: Node2D) -> void:
	if _started or not body.is_in_group("player"):
		return
	var boss: Node = get_node_or_null(boss_path)
	if boss == null:
		return
	_started = true
	for p in gate_paths:
		var gate: Node = get_node_or_null(p)
		if gate and not gate.get("closed"):
			gate.close()
	for p in lamp_paths:
		var lamp: Node = get_node_or_null(p)
		if lamp:
			lamp.switch_on()
	var holes: Array[Vector2] = []
	for c in get_children():
		if c is Marker2D:
			holes.append(c.global_position)
	boss.activate(holes)


func _on_boss_defeated(_id: StringName) -> void:
	for p in gate_paths:
		var gate: Node = get_node_or_null(p)
		if gate:
			gate.open()
