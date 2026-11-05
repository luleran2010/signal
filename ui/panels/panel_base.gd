extends Control
## Base for Haven panels: a framed window with a title, a list of buttons on the left,
## a detail area on the right and a key hint. Subclasses fill the list and detail.
## Up/down picks, E/Enter uses, Esc closes. Both the list and the detail area scroll when their
## content is taller than the screen: the list follows the selection, A/D (or the mouse wheel)
## scroll the detail.

signal closed

const COL_TEXT := Color("ddd5c4")
const COL_DIM := Color("958d82")
const COL_ACCENT := Color("e8b96e")
const COL_BAD := Color("d1452e")
const COL_GOOD := Color("7fb52a")

## Ignore activations for a moment after opening, so the key that opened the panel doesn't use it.
@export var input_grace: float = 0.15
@export var list_width: float = 112.0
## Pixels per second the detail area scrolls while A or D is held.
@export var detail_scroll_speed: float = 90.0
## Small illustration shown at the top of the detail area (art/ui/vignette_*.png).
@export var vignette: Texture2D

var title_label: Label
var list_box: VBoxContainer
var detail_box: VBoxContainer
var list_scroll: ScrollContainer
var detail_scroll: ScrollContainer
var hint_label: Label
var _grace: float = 0.0
var _selected: int = 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 8.0
	frame.offset_top = 8.0
	frame.offset_right = -8.0
	frame.offset_bottom = -8.0
	add_child(frame)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	frame.add_child(root)
	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 16)
	title_label.add_theme_color_override("font_color", COL_ACCENT)
	root.add_child(title_label)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	root.add_child(body)
	# Both columns scroll, so a long list or a long detail never pushes the window off screen.
	list_scroll = ScrollContainer.new()
	list_scroll.custom_minimum_size.x = list_width
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.follow_focus = true
	body.add_child(list_scroll)
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 2)
	list_scroll.add_child(list_box)
	detail_scroll = ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(detail_scroll)
	detail_box = VBoxContainer.new()
	detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_box.add_theme_constant_override("separation", 3)
	detail_scroll.add_child(detail_box)
	hint_label = Label.new()
	hint_label.add_theme_color_override("font_color", COL_DIM)
	hint_label.text = tr("UI_HINT_PANEL")
	root.add_child(hint_label)
	EventBus.progress_changed.connect(func() -> void:
		if visible:
			refresh())


func open() -> void:
	visible = true
	_grace = input_grace
	_selected = _default_selection()
	refresh()


func close() -> void:
	visible = false
	closed.emit()


func _process(delta: float) -> void:
	_grace -= delta
	if visible:
		var dir: float = Input.get_axis("ui_left", "ui_right")
		if dir != 0.0:
			detail_scroll.scroll_vertical += roundi(dir * detail_scroll_speed * delta)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		AudioManager.play(&"ui_back")
		_on_cancel()
	elif event.is_action("ui_left") or event.is_action("ui_right"):
		get_viewport().set_input_as_handled()  # A/D scroll the detail (handled in _process), not the focus


## Esc: close by default; subclasses with sub-views override.
func _on_cancel() -> void:
	close()


## Rebuilds the list (keeping the selection) and the detail view.
func refresh() -> void:
	for c in list_box.get_children():
		list_box.remove_child(c)
		c.queue_free()
	var items: Array[String] = _list_items()
	for i in items.size():
		var b := Button.new()
		b.text = items[i]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_ALL
		b.disabled = not _item_enabled(i)
		b.focus_entered.connect(_on_focus.bind(i))
		b.pressed.connect(_on_pressed.bind(i))
		list_box.add_child(b)
		_decorate_item(b, i)
	if items.is_empty():
		_show_detail(-1)
		return
	_selected = clampi(_selected, 0, items.size() - 1)
	(list_box.get_child(_selected) as Button).grab_focus.call_deferred()
	_show_detail(_selected)


func _on_focus(index: int) -> void:
	_selected = index
	_show_detail(index)


func _on_pressed(index: int) -> void:
	if _grace > 0.0:
		return
	_activate(index)


func clear_detail() -> void:
	detail_scroll.scroll_vertical = 0
	for c in detail_box.get_children():
		detail_box.remove_child(c)
		c.queue_free()
	if vignette:
		var pic := TextureRect.new()
		pic.texture = vignette
		pic.stretch_mode = TextureRect.STRETCH_KEEP
		detail_box.add_child(pic)


## Adds a wrapped label to the detail area and returns it.
func add_detail(text: String, color: Color = COL_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", color)
	detail_box.add_child(l)
	return l


# --- Overridden by subclasses -------------------------------------------

func _list_items() -> Array[String]:
	return []


func _item_enabled(_index: int) -> bool:
	return true


## Row selected when the panel opens.
func _default_selection() -> int:
	return 0


## Styles a list row after it is created (text colour, a drawn bar...).
func _decorate_item(_button: Button, _index: int) -> void:
	pass


## Gives a row's text one colour in every state (normal, focused, hovered, pressed).
func color_item(button: Button, color: Color) -> void:
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, color)


func _show_detail(_index: int) -> void:
	clear_detail()


func _activate(_index: int) -> void:
	pass
