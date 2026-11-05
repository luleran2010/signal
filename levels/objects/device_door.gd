@tool
extends "res://levels/objects/gate.gd"
## A locked bunker door in the Military Archive: devices are the key. Standing at it shows a
## prompt with the cost; pressing E spends the devices and opens it. Opened doors are remembered
## (GameState.opened_doors), so they stay open on replays.

const INTERACTABLE_SCENE: PackedScene = preload("res://levels/objects/interactable.tscn")
const LOCK := Color("d1452e")
const LOCK_OPEN := Color("7fb52a")

@export var cost: int = 1

var _use: Area2D


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	if GameState.opened_doors.has(_door_id()):
		closed = false
		_gone = 1.0
		return
	_use = INTERACTABLE_SCENE.instantiate()
	_use.set("prompt_key", "DOOR_PROMPT")
	_use.set("prompt_value", cost)
	_use.set("size", Vector2(float(size_tiles.x * TILE) + 24.0, float(size_tiles.y * TILE)))
	_use.position = Vector2(float(size_tiles.x * TILE) * 0.5, float(size_tiles.y * TILE))
	_use.interacted.connect(_on_use)
	add_child(_use)


func _door_id() -> StringName:
	return StringName("%s/%s" % [GameState.current_level, name])


func _on_use(_action: StringName) -> void:
	if not closed:
		return
	if GameState.devices < cost:
		EventBus.toast.emit(tr("TOAST_DOOR_LOCKED") % cost)
		return
	GameState.devices -= cost
	GameState.opened_doors.append(_door_id())
	GameState.progress_changed_notify()
	open()
	_use.set("enabled", false)
	EventBus.toast.emit(tr("TOAST_DOOR_OPEN"))


func _draw() -> void:
	super()
	if _gone >= 1.0:
		return
	# A lock panel at handle height.
	var px := Vector2(size_tiles * TILE)
	var y: float = roundf(px.y * 0.55 - px.y * _gone)
	draw_rect(Rect2(px.x * 0.5 - 3.0, y, 6.0, 5.0), Color("1e2630"))
	draw_rect(Rect2(px.x * 0.5 - 1.0, y + 1.0, 2.0, 2.0), LOCK if closed else LOCK_OPEN)
