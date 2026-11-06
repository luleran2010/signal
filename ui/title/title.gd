extends Control
## Title screen: continue a saved game, start a new one, change settings, or quit.

const COL_ACCENT := Color("e8b96e")
const COL_INK := Color("0e0e12")
const BACKGROUND: Texture2D = preload("res://art/backgrounds/pic_title.png")
const SettingsPanel = preload("res://ui/settings_panel.gd")

var _box: VBoxContainer
var _new_button: Button
var _menu: PanelContainer
var _settings: SettingsPanel
var _settings_button: Button
var _confirm_new: bool = false


## Every translated control and its key, relabelled when the language changes.
var _keyed: Dictionary[Control, String] = {}


func _ready() -> void:
	MusicManager.play_scene_track(&"music_title")
	# Background: the scavenger on the road at dusk, the relay tower far off (art/backgrounds/pic_title.png).
	var bg := TextureRect.new()
	bg.texture = BACKGROUND
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	add_child(bg)
	var title := Label.new()
	_keyed[title] = "GAME_TITLE"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", COL_ACCENT)
	title.add_theme_color_override("font_outline_color", COL_INK)
	title.add_theme_constant_override("outline_size", 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_top = 14.0
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(title)
	# Menu in a dark panel on the left, clear of the scavenger and the sun.
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.offset_left = 14.0
	panel.offset_right = 132.0
	panel.offset_top = -16.0
	panel.offset_bottom = -16.0
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN  # fits the buttons, grows upward from the bottom
	add_child(panel)
	_menu = panel
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 3)
	panel.add_child(_box)
	if SaveManager.has_save():
		_add_button("TITLE_CONTINUE", _continue)
	_new_button = _add_button("TITLE_NEW", _new_game)
	_settings_button = _add_button("TITLE_SETTINGS", _open_settings)
	_add_button("TITLE_QUIT", func() -> void: get_tree().quit())
	# Settings sit low and centred, under the game title.
	_settings = SettingsPanel.new()
	_settings.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_settings.offset_top = -4.0
	_settings.offset_bottom = -4.0
	_settings.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_settings.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_settings.closed.connect(_on_settings_closed)
	add_child(_settings)
	Settings.language_changed.connect(_relabel)
	_relabel()
	(_box.get_child(0) as Button).grab_focus.call_deferred()


func _add_button(key: String, callback: Callable) -> Button:
	var b := Button.new()
	_keyed[b] = key
	b.pressed.connect(callback)
	_box.add_child(b)
	return b


func _continue() -> void:
	SaveManager.load_game()
	SceneLoader.go_to_haven()


func _new_game() -> void:
	if SaveManager.has_save() and not _confirm_new:
		_confirm_new = true
		_keyed[_new_button] = "TITLE_NEW_CONFIRM"
		_relabel()
		return
	GameState.new_game()
	SaveManager.save_game()
	SceneLoader.go_to_haven()


func _relabel() -> void:
	for c: Control in _keyed:
		c.set("text", tr(_keyed[c]))


func _open_settings() -> void:
	_menu.visible = false
	_settings.open()


func _on_settings_closed() -> void:
	_menu.visible = true
	_settings_button.grab_focus()
