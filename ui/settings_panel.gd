extends PanelContainer
## Settings panel shared by the title screen and the pause menu: four volume rows (A/D, or a
## click on the bar), a language row and a fullscreen toggle (A/D or E), and Back. Changes apply and save at once through the
## Settings autoload. Esc or Back closes it and emits `closed`.

signal closed

const TierBar = preload("res://ui/panels/tier_bar.gd")
const COL_ACCENT := Color("e8b96e")
const COL_HINT := Color(0.45, 0.42, 0.4)
const LABELS := {
	&"master": "SETTINGS_MASTER",
	&"music": "SETTINGS_MUSIC",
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
var _language_value: Label
var _first: Button
## Every translated control and its key, so a language switch can relabel them in place.
var _keyed: Dictionary[Control, String] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	custom_minimum_size = Vector2(row_width, 0.0)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 2)
	add_child(_box)
	var title := Label.new()
	_keyed[title] = "SETTINGS_TITLE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", COL_ACCENT)
	_box.add_child(title)
	for ch: StringName in Settings.channels():
		_add_volume_row(ch)
	var lang: Button = _add_row("SETTINGS_LANGUAGE")
	_language_value = _add_value(lang)
	lang.pressed.connect(_set_language.bind(1))
	lang.gui_input.connect(_on_language_input.bind(lang))
	var fs: Button = _add_row("SETTINGS_FULLSCREEN")
	_fullscreen_value = _add_value(fs)
	fs.pressed.connect(_toggle_fullscreen)
	var back := Button.new()
	_keyed[back] = "SETTINGS_BACK"
	back.pressed.connect(close)
	_box.add_child(back)
	var hint := Label.new()
	_keyed[hint] = "SETTINGS_HINT"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", COL_HINT)
	_box.add_child(hint)
	Settings.language_changed.connect(_refresh)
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
	_keyed[b] = key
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


## A right-aligned value label (On/Off, the language name) at the right end of `row`.
func _add_value(row: Button) -> Label:
	var value := Label.new()
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_right(value, bar_width, 0.0)
	row.add_child(value)
	return value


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


func _on_language_input(event: InputEvent, row: Button) -> void:
	if event.is_action_pressed("ui_left"):
		row.accept_event()
		_set_language(-1)
	elif event.is_action_pressed("ui_right"):
		row.accept_event()
		_set_language(1)


## Steps to the next (1) or previous (-1) language; Settings emits language_changed, which relabels.
func _set_language(step: int) -> void:
	Settings.set_language(Settings.next_language(step))
	AudioManager.play(&"ui_move")


func _toggle_fullscreen() -> void:
	Settings.set_fullscreen(not Settings.fullscreen)
	_refresh()


func _refresh() -> void:
	for c: Control in _keyed:
		c.set("text", tr(_keyed[c]))
	# Each language is shown by its own name, so it can be found whatever the current language.
	_language_value.text = tr("LANGUAGE_NAME")
	for ch: StringName in _bars:
		_bars[ch].set("bought", Settings.volume(ch))
	_fullscreen_value.text = tr("SETTINGS_ON") if Settings.fullscreen else tr("SETTINGS_OFF")
