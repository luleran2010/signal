extends "res://ui/panels/panel_base.gd"
## The gate's route map: pick an unlocked level and head out. The list colours each route by
## progress (cleared green, the next one amber, locked greyed out) and opens on the next level to
## play. The map (art/ui/route_map.png) marks Haven, the routes walked so far and every open level.

signal level_chosen(level_id: StringName)

const MAP_TEXTURE: Texture2D = preload("res://art/ui/route_map.png")
const COL_ROUTE := Color("1d1b1f")
const COL_HAVEN := Color("e8b96e")
const COL_INK := Color("0e0e12")
## Haven on the map, in 0..1 of the map picture (the southern peninsula).
const HAVEN_POS := Vector2(0.465, 0.84)

var _map: Control
var _time: float = 0.0


func open() -> void:
	title_label.text = tr("MAP_TITLE")
	super()


func _levels() -> Array[Resource]:
	return GameState.data.levels


func _list_items() -> Array[String]:
	var out: Array[String] = []
	var levels: Array[Resource] = _levels()
	for i in levels.size():
		var l: Resource = levels[i]
		var label: String = tr(l.name_key) if GameState.is_unlocked(l.id) else "???"
		out.append("%d  %s" % [i + 1, label])
	return out


func _item_enabled(index: int) -> bool:
	return GameState.is_unlocked(_levels()[index].id)


## The next level to play: the first open level not yet cleared (else the last open one).
func next_level_index() -> int:
	var last_open: int = 0
	for i in _levels().size():
		var l: Resource = _levels()[i]
		if not GameState.is_unlocked(l.id):
			continue
		last_open = i
		if not GameState.is_cleared(l.id) and l.scene_path != "":
			return i
	return last_open


func _default_selection() -> int:
	return next_level_index()


func _decorate_item(button: Button, index: int) -> void:
	var l: Resource = _levels()[index]
	if not GameState.is_unlocked(l.id):
		return
	color_item(button, COL_GOOD if GameState.is_cleared(l.id) else COL_ACCENT)


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	if visible and _map and is_instance_valid(_map):
		_map.queue_redraw()  # the next level's marker pulses


func _show_detail(index: int) -> void:
	clear_detail()
	_map = Control.new()
	_map.custom_minimum_size = MAP_TEXTURE.get_size()
	_map.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_map.draw.connect(_draw_map.bind(index))
	detail_box.add_child(_map)
	if index < 0:
		return
	var l: Resource = _levels()[index]
	add_detail("%s  -  %s" % [tr(l.name_key), tr("ACT_%d" % l.act)], COL_ACCENT)
	if l.scene_path == "":
		add_detail(tr("MAP_NOT_MAPPED"), COL_DIM)
	elif GameState.is_cleared(l.id):
		add_detail(tr("MAP_CLEARED"), COL_GOOD)
		add_detail(tr("MAP_GO"), COL_DIM)
	else:
		add_detail(tr("MAP_NEW"))
		add_detail(tr("MAP_GO"), COL_DIM)


func _draw_map(selected: int) -> void:
	var msize: Vector2 = MAP_TEXTURE.get_size()
	_map.draw_texture(MAP_TEXTURE, Vector2.ZERO)
	_map.draw_rect(Rect2(Vector2.ZERO, msize), COL_INK, false, 1.0)
	var next: int = next_level_index()
	var haven: Vector2 = (HAVEN_POS * msize).round()
	# Routes walked so far: a dotted dark line from Haven through each open level.
	var prev: Vector2 = haven
	for i in _levels().size():
		var l: Resource = _levels()[i]
		if not GameState.is_unlocked(l.id):
			break
		var p: Vector2 = (l.map_position * msize).round()
		_dotted(prev, p)
		prev = p
	# Haven: a small house.
	_map.draw_rect(Rect2(haven + Vector2(-3, -2), Vector2(7, 5)), COL_INK)
	_map.draw_rect(Rect2(haven + Vector2(-2, -1), Vector2(5, 3)), COL_HAVEN)
	_map.draw_rect(Rect2(haven + Vector2(-1, -4), Vector2(3, 2)), COL_INK)
	# Level markers: green cleared, amber (pulsing) next, the selected one bracketed.
	for i in _levels().size():
		var l: Resource = _levels()[i]
		if not GameState.is_unlocked(l.id):
			continue
		var p: Vector2 = (l.map_position * msize).round()
		var c: Color = COL_GOOD if GameState.is_cleared(l.id) else COL_ACCENT
		var r: float = 2.0
		if i == next and not GameState.is_cleared(l.id):
			r = 2.0 + float(int(_time * 3.0) % 2)
		_map.draw_rect(Rect2(p - Vector2(r + 1.0, r + 1.0), Vector2(r * 2.0 + 2.0, r * 2.0 + 2.0)), COL_INK)
		_map.draw_rect(Rect2(p - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), c)
		if i == selected:
			_map.draw_rect(Rect2(p - Vector2(6, 6), Vector2(12, 12)), Color.WHITE, false, 1.0)


func _dotted(a: Vector2, b: Vector2) -> void:
	var n: int = maxi(1, int(a.distance_to(b) / 2.0))
	for k in n:
		if k % 2 == 0:
			_map.draw_rect(Rect2(a.lerp(b, float(k) / float(n)).round(), Vector2(1, 1)), COL_ROUTE)


func _activate(index: int) -> void:
	var l: Resource = _levels()[index]
	if not GameState.is_unlocked(l.id) or l.scene_path == "":
		return
	visible = false
	level_chosen.emit(l.id)
