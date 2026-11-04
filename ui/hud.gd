extends Control
## HUD: health segments, radiation bar, ammo, cure doses, resources, big messages and toasts.

const COL_HP := Color("d1452e")
const COL_HP_EMPTY := Color("2c2a2f")
const COL_RAD := Color("7fb52a")
const COL_RAD_BG := Color("1d2e12")
const COL_TEXT := Color("ddd5c4")
const COL_SHADOW := Color("0e0e12")

@export var font_size: int = 8
@export var toast_time: float = 2.5

var _stats: Dictionary = {}
var _message: String = ""
var _toasts: Array[String] = []
var _toast_timer: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.level_completed.connect(func(_id: StringName) -> void: _show_message(tr("HUD_LEVEL_CLEAR")))
	EventBus.toast.connect(_on_toast)
	await get_tree().process_frame
	var player: Node = get_tree().get_first_node_in_group("player")
	if player:
		player.stats_changed.connect(_on_stats_changed)
		_on_stats_changed(player.get_stats())


func _on_stats_changed(stats: Dictionary) -> void:
	_stats = stats
	queue_redraw()


func _on_toast(text: String) -> void:
	_toasts.append(text)
	if _toasts.size() == 1:
		_toast_timer = toast_time
	queue_redraw()


func _process(delta: float) -> void:
	if _toasts.is_empty():
		return
	_toast_timer -= delta
	if _toast_timer <= 0.0:
		_toasts.pop_front()
		_toast_timer = toast_time
		queue_redraw()


func _show_message(text: String) -> void:
	_message = text
	queue_redraw()


func _draw() -> void:
	if _stats.is_empty():
		return
	var font: Font = get_theme_default_font()
	# Health segments.
	for i in int(_stats["max_hp"]):
		var r := Rect2(6.0 + i * 9.0, 6.0, 7.0, 7.0)
		draw_rect(r, COL_HP if i < int(_stats["hp"]) else COL_HP_EMPTY)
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
	if not _toasts.is_empty():
		var t: String = _toasts[0]
		var tw: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var tr_rect := Rect2(roundf((size.x - tw) * 0.5) - 4.0, size.y - 22.0, tw + 8.0, 12.0)
		draw_rect(tr_rect, Color(0.05, 0.05, 0.07, 0.85))
		draw_rect(tr_rect, Color("e8b96e"), false, 1.0)
		_text(font, Vector2(tr_rect.position.x + 4.0, size.y - 13.0), t)
	if _message != "":
		var mw: float = font.get_string_size(_message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size * 2).x
		_text(font, Vector2((size.x - mw) * 0.5, size.y * 0.45), _message, font_size * 2)


func _text(font: Font, pos: Vector2, text: String, fsize: int = -1) -> void:
	var s: int = font_size if fsize < 0 else fsize
	draw_string(font, pos + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, COL_SHADOW)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, COL_TEXT)
