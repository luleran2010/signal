extends CanvasLayer
## Pause menu (Esc / Start): resume, return to Haven (in levels), settings, quit to title.
## Leaving saves first, so nothing collected is lost.

const SettingsPanel = preload("res://ui/settings_panel.gd")

var _box: VBoxContainer
var _frame: PanelContainer
var _settings: SettingsPanel
var _settings_button: Button
var _root: Control
var _haven_button: Button


## Every translated control and its key, relabelled when the language changes.
var _keyed: Dictionary[Control, String] = {}


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.custom_minimum_size = Vector2(120.0, 0.0)
	frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
	frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(frame)
	_frame = frame
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 3)
	frame.add_child(_box)
	var title := Label.new()
	_keyed[title] = "PAUSE_TITLE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("e8b96e"))
	_box.add_child(title)
	_add_button("PAUSE_RESUME", _resume)
	_haven_button = _add_button("PAUSE_HAVEN", _return_to_haven)
	_settings_button = _add_button("PAUSE_SETTINGS", _open_settings)
	_add_button("PAUSE_TITLE_SCREEN", _quit_to_title)
	_settings = SettingsPanel.new()
	_settings.set_anchors_preset(Control.PRESET_CENTER)
	_settings.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_settings.grow_vertical = Control.GROW_DIRECTION_BOTH
	_settings.closed.connect(_on_settings_closed)
	_root.add_child(_settings)
	Settings.language_changed.connect(_relabel)
	_relabel()


func _add_button(key: String, callback: Callable) -> Button:
	var b := Button.new()
	_keyed[b] = key
	b.pressed.connect(callback)
	_box.add_child(b)
	return b


func _relabel() -> void:
	for c: Control in _keyed:
		c.set("text", tr(_keyed[c]))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _root.visible:
			_resume()
		else:
			_open()


func _open() -> void:
	_haven_button.visible = _in_level()
	_root.visible = true
	get_tree().paused = true
	AudioManager.play(&"ui_pause")
	(_box.get_child(1) as Button).grab_focus()


func _resume() -> void:
	_settings.visible = false
	_frame.visible = true
	_root.visible = false
	get_tree().paused = false


func _open_settings() -> void:
	_frame.visible = false
	_settings.open()


func _on_settings_closed() -> void:
	_frame.visible = true
	_settings_button.grab_focus()


func _in_level() -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.has_method("save_progress")


func _save_before_leaving() -> void:
	var scene: Node = get_tree().current_scene
	if scene and scene.has_method("save_progress"):
		scene.save_progress()


func _return_to_haven() -> void:
	_save_before_leaving()
	SceneLoader.go_to_haven()


func _quit_to_title() -> void:
	_save_before_leaving()
	SceneLoader.go_to_title()
