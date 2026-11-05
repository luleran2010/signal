extends CanvasLayer
## Changes scenes with a short fade to black. Unpauses the tree on every change.

const TITLE_SCENE := "res://ui/title/title.tscn"
const HAVEN_SCENE := "res://levels/haven/haven.tscn"

@export var fade_time: float = 0.25

var _rect: ColorRect
var _busy: bool = false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color(0.03, 0.03, 0.04, 0.0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


func change_to(path: String) -> void:
	if _busy:
		return
	_busy = true
	var t := create_tween()
	t.tween_property(_rect, "color:a", 1.0, fade_time)
	await t.finished
	get_tree().paused = false
	AudioManager.scene_leaving()
	var err: Error = get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("SceneLoader: could not open %s" % path)
	await get_tree().process_frame
	AudioManager.scene_entered()
	var t2 := create_tween()
	t2.tween_property(_rect, "color:a", 0.0, fade_time)
	await t2.finished
	_busy = false


func go_to_haven() -> void:
	change_to(HAVEN_SCENE)


func go_to_title() -> void:
	change_to(TITLE_SCENE)
