extends "res://ui/panels/panel_base.gd"
## Archive: lists collected intel; E opens a document in a scrolling reader.

@export var scroll_speed: float = 60.0

var _reader: PanelContainer
var _reader_text: RichTextLabel
var _reader_image: TextureRect


func _ready() -> void:
	super()
	_reader = PanelContainer.new()
	_reader.set_anchors_preset(Control.PRESET_FULL_RECT)
	_reader.offset_left = 8.0
	_reader.offset_top = 8.0
	_reader.offset_right = -8.0
	_reader.offset_bottom = -8.0
	_reader.visible = false
	add_child(_reader)
	var box := VBoxContainer.new()
	_reader.add_child(box)
	_reader_image = TextureRect.new()
	_reader_image.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	box.add_child(_reader_image)
	_reader_text = RichTextLabel.new()
	_reader_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_reader_text.scroll_active = true
	_reader_text.bbcode_enabled = true
	_reader_text.focus_mode = Control.FOCUS_NONE
	box.add_child(_reader_text)
	var hint := Label.new()
	hint.text = tr("UI_HINT_READER")
	hint.add_theme_color_override("font_color", COL_DIM)
	box.add_child(hint)


func open() -> void:
	title_label.text = tr("ARCHIVE_TITLE")
	_reader.visible = false
	super()


func _docs() -> Array[Resource]:
	return GameState.collected_documents()


func _list_items() -> Array[String]:
	var out: Array[String] = []
	for d: Resource in _docs():
		out.append(tr(d.title_key))
	return out


func _show_detail(index: int) -> void:
	clear_detail()
	if index < 0:
		add_detail(tr("ARCHIVE_EMPTY"), COL_DIM)
	else:
		var d: Resource = _docs()[index]
		var level: Resource = GameState.get_level(d.level_id)
		add_detail(tr("ARCHIVE_STORY") if d.is_story else tr("ARCHIVE_HIDDEN"), COL_ACCENT if d.is_story else COL_GOOD)
		if level:
			add_detail(tr("ARCHIVE_FOUND_IN") % tr(level.name_key), COL_DIM)
		add_detail(tr("ARCHIVE_OPEN"), COL_DIM)
	# Per-level progress, so missed hidden intel is visible.
	for l: Resource in GameState.data.levels:
		var all: Array[Resource] = GameState.level_documents(l.id)
		if all.is_empty() or not GameState.is_unlocked(l.id):
			continue
		var found: int = 0
		for d: Resource in all:
			if GameState.has_intel(d.id):
				found += 1
		add_detail(tr("ARCHIVE_PROGRESS") % [tr(l.name_key), found, all.size()], COL_DIM)


func _activate(index: int) -> void:
	var d: Resource = _docs()[index]
	_reader_image.texture = d.image
	_reader_image.visible = d.image != null
	_reader_text.text = "[color=#e8b96e]%s[/color]\n\n%s" % [tr(d.title_key), tr(d.body_key)]
	_reader_text.scroll_to_line(0)
	_reader.visible = true


func _process(delta: float) -> void:
	super(delta)
	if not (visible and _reader.visible):
		return
	var dir: float = Input.get_axis("ui_up", "ui_down")
	if dir != 0.0:
		var bar: VScrollBar = _reader_text.get_v_scroll_bar()
		bar.value += dir * scroll_speed * delta


func _input(event: InputEvent) -> void:
	if visible and _reader.visible and (event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down")):
		get_viewport().set_input_as_handled()  # keep list focus still while reading
		return
	super(event)


func _on_cancel() -> void:
	if _reader.visible:
		_reader.visible = false
		refresh()
	else:
		close()
