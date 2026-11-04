extends Control
## Title screen: continue a saved game, start a new one, or quit.

const COL_ACCENT := Color("e8b96e")

var _box: VBoxContainer
var _new_button: Button
var _confirm_new: bool = false


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("121115")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var horizon := ColorRect.new()
	horizon.color = Color("2a2220")
	horizon.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	horizon.offset_top = -50.0
	add_child(horizon)
	var title := Label.new()
	title.text = tr("GAME_TITLE")
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", COL_ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_top = 28.0
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(title)
	_box = VBoxContainer.new()
	_box.set_anchors_preset(Control.PRESET_CENTER)
	_box.custom_minimum_size = Vector2(110.0, 0.0)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_box.offset_top = 20.0
	_box.offset_bottom = 20.0
	_box.add_theme_constant_override("separation", 3)
	add_child(_box)
	if SaveManager.has_save():
		_add_button(tr("TITLE_CONTINUE"), _continue)
	_new_button = _add_button(tr("TITLE_NEW"), _new_game)
	_add_button(tr("TITLE_QUIT"), func() -> void: get_tree().quit())
	(_box.get_child(0) as Button).grab_focus.call_deferred()


func _add_button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(callback)
	_box.add_child(b)
	return b


func _continue() -> void:
	SaveManager.load_game()
	SceneLoader.go_to_haven()


func _new_game() -> void:
	if SaveManager.has_save() and not _confirm_new:
		_confirm_new = true
		_new_button.text = tr("TITLE_NEW_CONFIRM")
		return
	GameState.new_game()
	SaveManager.save_game()
	SceneLoader.go_to_haven()
