extends Control
## Grey-box HUD: health segments, radiation bar, ammo, cure doses, resources, messages.

const COL_HP := Color("d1452e")
const COL_HP_EMPTY := Color("2c2a2f")
const COL_HP_LOST := Color("4a1416")
const COL_RAD := Color("7fb52a")
const COL_RAD_BG := Color("1d2e12")
const COL_TEXT := Color("ddd5c4")
const COL_SHADOW := Color("0e0e12")

@export var font_size: int = 8

var _stats: Dictionary = {}
var _message: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.level_completed.connect(func(_id: StringName) -> void: _show_message(tr("HUD_LEVEL_CLEAR")))
	await get_tree().process_frame
	var player: Node = get_tree().get_first_node_in_group("player")
	if player:
		player.stats_changed.connect(_on_stats_changed)
		_on_stats_changed(player.get_stats())


func _on_stats_changed(stats: Dictionary) -> void:
	_stats = stats
	queue_redraw()


func _show_message(text: String) -> void:
	_message = text
	queue_redraw()


func _draw() -> void:
	if _stats.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	# Health: filled, empty, and segments lost to radiation.
	for i in int(_stats["base_max_hp"]):
		var r := Rect2(6.0 + i * 9.0, 6.0, 7.0, 7.0)
		var c: Color = COL_HP_EMPTY
		if i >= int(_stats["max_hp"]):
			c = COL_HP_LOST
		elif i < int(_stats["hp"]):
			c = COL_HP
		draw_rect(r, c)
	# Radiation meter.
	var bar := Rect2(6.0, 16.0, 43.0, 3.0)
	draw_rect(bar, COL_RAD_BG)
	var fill: float = float(_stats["rad"]) / float(_stats["rad_max"])
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * fill, bar.size.y)), COL_RAD)
	# Counters.
	_text(font, Vector2(6.0, 30.0), "%s %d" % [tr("HUD_AMMO"), _stats["ammo"]])
	_text(font, Vector2(6.0, 40.0), "%s %d" % [tr("HUD_CURE"), _stats["cures"]])
	var res: String = "%s %d   %s %d" % [tr("HUD_FOOD"), _stats["food"], tr("HUD_DEVICES"), _stats["devices"]]
	var w: float = font.get_string_size(res, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(font, Vector2(size.x - w - 6.0, 12.0), res)
	if _message != "":
		var mw: float = font.get_string_size(_message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size * 2).x
		_text(font, Vector2((size.x - mw) * 0.5, size.y * 0.45), _message, font_size * 2)


func _text(font: Font, pos: Vector2, text: String, fsize: int = -1) -> void:
	var s: int = font_size if fsize < 0 else fsize
	draw_string(font, pos + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, COL_SHADOW)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, COL_TEXT)
