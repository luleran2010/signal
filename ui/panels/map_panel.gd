extends "res://ui/panels/panel_base.gd"
## The gate's route map: pick an unlocked level and head out.

signal level_chosen(level_id: StringName)

@export var map_height: float = 70.0

var _map: Control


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
		var mark: String = "  *" if GameState.is_cleared(l.id) else ""
		out.append("%d  %s%s" % [i + 1, label, mark])
	return out


func _item_enabled(index: int) -> bool:
	return GameState.is_unlocked(_levels()[index].id)


func _show_detail(index: int) -> void:
	clear_detail()
	_map = Control.new()
	_map.custom_minimum_size = Vector2(0.0, map_height)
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
	var r := Rect2(Vector2.ZERO, _map.size)
	_map.draw_rect(r, Color("1d1b1f"))
	_map.draw_rect(r, Color("4a4540"), false, 1.0)
	var haven := Vector2(0.18, 0.78) * r.size
	_map.draw_rect(Rect2(haven - Vector2(3, 3), Vector2(6, 6)), COL_ACCENT)
	var prev: Vector2 = haven
	for i in _levels().size():
		var l: Resource = _levels()[i]
		if not GameState.is_unlocked(l.id):
			break
		var p: Vector2 = (l.map_position * r.size).round()
		_map.draw_line(prev, p, Color("736c65"), 1.0)
		var c: Color = COL_GOOD if GameState.is_cleared(l.id) else COL_TEXT
		if i == selected:
			_map.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), COL_ACCENT, false, 1.0)
		_map.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), c)
		prev = p


func _activate(index: int) -> void:
	var l: Resource = _levels()[index]
	if not GameState.is_unlocked(l.id) or l.scene_path == "":
		return
	visible = false
	level_chosen.emit(l.id)
