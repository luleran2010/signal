extends PanelContainer
## Settings panel shared by the title screen and the pause menu: three volume rows (A/D, or a
## click on the bar), a fullscreen toggle and Back. Changes apply and save at once through the
## Settings autoload. Esc or Back closes it and emits `closed`.

signal closed

const TierBar = preload("res://ui/panels/tier_bar.gd")
const COL_ACCENT := Color("e8b96e")
const COL_HINT := Color(0.45, 0.42, 0.4)
const LABELS := {
	&"master": "SETTINGS_MASTER",
	&"effects": "SETTINGS_EFFECTS",
	&"ambience": "SETTINGS_AMBIENCE",
}

@export var row_width: float = 150.0
## Volume bar: one 4 px block per step with 1 px gaps (10 steps -> 49 px).
@export var bar_width: float = 49.0
## Gap between a row's right edge and its bar or value, and above/below the bar.
@export var inset: float = 4.0
@export var bar_inset_y: float = 3.0

var _box: VBoxContainer
var _bars: Dictionary[StringName, Control] = {}
var _fullscreen_value: Label
var _first: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	custom_minimum_size = Vector2(row_width, 0.0)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 3)
	add_child(_box)
	var title := Label.new()
	title.text = tr("SETTINGS_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", COL_ACCENT)
	_box.add_child(title)
	for ch: StringName in Settings.channels():
		_add_volume_row(ch)
	var fs: Button = _add_row("SETTINGS_FULLSCREEN")
	_fullscreen_value = Label.new()
	_fullscreen_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fullscreen_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fullscreen_value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_right(_fullscreen_value, bar_width, 0.0)
	fs.add_child(_fullscreen_value)
	fs.pressed.connect(_toggle_fullscreen)
	var back := Button.new()
	back.text = tr("SETTINGS_BACK")
	back.pressed.connect(close)
	_box.add_child(back)
	var hint := Label.new()
	hint.text = tr("SETTINGS_HINT")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", COL_HINT)
	_box.add_child(hint)
	_refresh()


func open() -> void:
	_refresh()
	visible = true
	_first.grab_focus()


func close() -> void:
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		AudioManager.play(&"ui_back")
		close()


func _add_row(key: String) -> Button:
	var b := Button.new()
	b.text = tr(key)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_box.add_child(b)
	if _first == null:
		_first = b
	return b


func _add_volume_row(ch: StringName) -> void:
	var row: Button = _add_row(LABELS[ch])
	var bar: Control = TierBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.set("tiers", Settings.steps)
	_place_right(bar, bar_width, bar_inset_y)
	row.add_child(bar)
	_bars[ch] = bar
	row.gui_input.connect(_on_volume_input.bind(ch, row, bar))


## Anchors `c` to the right end of its row, `width` wide, `inset_y` in from top and bottom.
func _place_right(c: Control, width: float, inset_y: float) -> void:
	c.anchor_left = 1.0
	c.anchor_right = 1.0
	c.anchor_top = 0.0
	c.anchor_bottom = 1.0
	c.offset_left = -width - inset
	c.offset_right = -inset
	c.offset_top = inset_y
	c.offset_bottom = -inset_y


func _on_volume_input(event: InputEvent, ch: StringName, row: Button, bar: Control) -> void:
	var current: int = Settings.volume(ch)
	if event.is_action_pressed("ui_left", true):
		row.accept_event()
		_set_volume(ch, current - 1)
	elif event.is_action_pressed("ui_right", true):
		row.accept_event()
		_set_volume(ch, current + 1)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		var x: float = mb.position.x - bar.position.x
		if x < 0.0:
			return
		row.accept_event()
		row.grab_focus()
		var target: int = clampi(ceili(x / bar.size.x * float(Settings.steps)), 1, Settings.steps)
		if target == 1 and current == 1:
			target = 0  # clicking the first block again mutes
		_set_volume(ch, target)


func _set_volume(ch: StringName, step: int) -> void:
	var clamped: int = clampi(step, 0, Settings.steps)
	if clamped == Settings.volume(ch):
		return
	Settings.set_volume(ch, clamped)
	AudioManager.play(&"ui_move")
	_refresh()


func _toggle_fullscreen() -> void:
	Settings.set_fullscreen(not Settings.fullscreen)
	_refresh()


func _refresh() -> void:
	for ch: StringName in _bars:
		_bars[ch].set("bought", Settings.volume(ch))
	_fullscreen_value.text = tr("SETTINGS_ON") if Settings.fullscreen else tr("SETTINGS_OFF")
