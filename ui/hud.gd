extends Control
## HUD: health segments, radiation bar, ammo, cure doses, resources, big messages and toasts.

const COL_HP := Color("d1452e")
const COL_HP_EMPTY := Color("2c2a2f")
const COL_RAD := Color("7fb52a")
const COL_RAD_BG := Color("1d2e12")
const COL_TEXT := Color("ddd5c4")
const COL_SHADOW := Color("0e0e12")
const COL_RAD_HOT := Color("c8f05a")
const HEART_FULL: Texture2D = preload("res://art/ui/ui_heart_full.png")
const HEART_EMPTY: Texture2D = preload("res://art/ui/ui_heart_empty.png")
const RAD_ICON: Texture2D = preload("res://art/ui/ui_rad.png")
const ICON_AMMO: Texture2D = preload("res://art/sprites/item_ammo.png")
const ICON_CURE: Texture2D = preload("res://art/sprites/item_cure.png")
const ICON_FOOD: Texture2D = preload("res://art/sprites/item_food.png")
const ICON_DEVICES: Texture2D = preload("res://art/sprites/item_devices.png")

@export var font_size: int = 8
@export var toast_time: float = 2.5
## Radiation share at which the bar starts to flash.
@export_range(0.0, 1.0) var rad_warning: float = 0.75

var _stats: Dictionary = {}
var _message: String = ""
var _toasts: Array[String] = []
var _toast_timer: float = 0.0
var _time: float = 0.0
var _boss_name: String = ""
var _boss_hp: int = 0
var _boss_max: int = 0
## Name of the gun in hand; shown only once the player owns more than one.
var _weapon_name: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.level_completed.connect(func(_id: StringName) -> void: _show_message(tr("HUD_LEVEL_CLEAR")))
	EventBus.toast.connect(_on_toast)
	EventBus.boss_started.connect(_on_boss_started)
	EventBus.boss_health_changed.connect(func(_id: StringName, c: int, m: int) -> void:
		_boss_hp = c
		_boss_max = m
		queue_redraw())
	EventBus.boss_defeated.connect(func(id: StringName) -> void:
		_boss_name = ""
		var key: String = "HUD_BOSS_DOWN_" + String(id).to_upper()
		_show_message(tr(key) if tr(key) != key else tr("HUD_BOSS_DOWN")))
	await get_tree().process_frame
	var player: Node = get_tree().get_first_node_in_group("player")
	if player:
		player.stats_changed.connect(_on_stats_changed)
		_on_stats_changed(player.get_stats())
		player.weapons.weapon_changed.connect(_on_weapon_changed)
		# Devices spent in a level (device doors) change GameState directly.
		EventBus.progress_changed.connect(func() -> void: _on_stats_changed(player.get_stats()))
		if player.weapons.weapon:
			_on_weapon_changed(player.weapons.weapon)


func _on_stats_changed(stats: Dictionary) -> void:
	_stats = stats
	queue_redraw()


func _on_weapon_changed(w: Resource) -> void:
	_weapon_name = tr(w.name_key) if GameState.owned_weapons.size() > 1 else ""
	queue_redraw()


func _on_boss_started(_id: StringName, name_key: String, max_health: int) -> void:
	_boss_name = tr(name_key)
	_boss_hp = max_health
	_boss_max = max_health
	queue_redraw()


func _on_toast(text: String) -> void:
	_toasts.append(text)
	if _toasts.size() == 1:
		_toast_timer = toast_time
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _is_rad_warning():
		queue_redraw()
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
	# Health hearts.
	for i in int(_stats["max_hp"]):
		draw_texture(HEART_FULL if i < int(_stats["hp"]) else HEART_EMPTY, Vector2(6.0 + i * 8.0, 6.0))
	# Radiation: hazard icon and a framed bar that flashes when nearly full.
	draw_texture(RAD_ICON, Vector2(6.0, 14.0))
	var frame := Rect2(15.0, 15.0, 42.0, 5.0)
	draw_rect(frame, COL_SHADOW)
	var inner := frame.grow(-1.0)
	draw_rect(inner, COL_RAD_BG)
	var fill: float = clampf(float(_stats["rad"]) / float(_stats["rad_max"]), 0.0, 1.0)
	var hot: bool = _is_rad_warning() and int(_time * 6.0) % 2 == 0
	draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * fill), inner.size.y)), COL_RAD_HOT if hot else COL_RAD)
	# Carried counters with item icons.
	_icon_count(font, ICON_AMMO, Vector2(4.0, 23.0), int(_stats["ammo"]))
	if _weapon_name != "":
		var ax: float = 21.0 + font.get_string_size(str(_stats["ammo"]), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		_text(font, Vector2(ax + 4.0, 33.0), _weapon_name)
	_icon_count(font, ICON_CURE, Vector2(4.0, 37.0), int(_stats["cures"]))
	# Banked resources, top right.
	var dev_text: String = str(_stats["devices"])
	var food_text: String = str(_stats["food"])
	var dw: float = font.get_string_size(dev_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var fw: float = font.get_string_size(food_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var x: float = size.x - 4.0 - dw - 15.0
	_icon_count(font, ICON_DEVICES, Vector2(x, 3.0), int(_stats["devices"]))
	x -= fw + 15.0 + 6.0
	_icon_count(font, ICON_FOOD, Vector2(x, 3.0), int(_stats["food"]))
	if _boss_name != "":
		_draw_boss_bar(font)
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


## Boss name and health, top centre.
func _draw_boss_bar(font: Font) -> void:
	var w: float = 120.0
	var x: float = roundf((size.x - w) * 0.5)
	var nw: float = font.get_string_size(_boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(font, Vector2(roundf((size.x - nw) * 0.5), 11.0), _boss_name)
	var frame := Rect2(x, 14.0, w, 5.0)
	draw_rect(frame, COL_SHADOW)
	var inner := frame.grow(-1.0)
	draw_rect(inner, COL_HP_EMPTY)
	var fill: float = clampf(float(_boss_hp) / maxf(float(_boss_max), 1.0), 0.0, 1.0)
	draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * fill), inner.size.y)), COL_HP)


func _icon_count(font: Font, icon: Texture2D, pos: Vector2, value: int) -> void:
	draw_texture(icon, pos)
	_text(font, pos + Vector2(15.0, 10.0), str(value))


func _is_rad_warning() -> bool:
	return not _stats.is_empty() and float(_stats["rad"]) >= float(_stats["rad_max"]) * rad_warning


func _text(font: Font, pos: Vector2, text: String, fsize: int = -1) -> void:
	var s: int = font_size if fsize < 0 else fsize
	draw_string(font, pos + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, COL_SHADOW)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, COL_TEXT)
