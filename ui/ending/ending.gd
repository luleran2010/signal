extends Control
## Ending: Northlight at dusk fades in, the first exchange over the radio and the epilogue appear
## line by line, then the credits roll. E skips the current line; at the end E returns to the title
## (Continue then wakes the player in Haven, with the transmitter lit).

const PICTURE: Texture2D = preload("res://art/backgrounds/pic_northlight.png")
const COL_TEXT := Color("ddd5c4")
const COL_RADIO := Color("c8f05a")
const COL_DIM := Color("958d82")

@export var line_keys: Array[String] = ["ENDING_1", "ENDING_2", "ENDING_3", "ENDING_4", "ENDING_5", "ENDING_6", "ENDING_7"]
## The first lines are the radio exchange (drawn in signal green).
@export var radio_lines: int = 3
@export var line_time: float = 3.6
@export var fade_time: float = 0.6
@export var credits_speed: float = 14.0

var _pic: TextureRect
var _shade: ColorRect
var _line: Label
var _credits: Label
var _hint: Label
var _stage: String = "lines"
var _index: int = -1
var _timer: float = 0.0
var _line_tween: Tween


func _ready() -> void:
	MusicManager.play_scene_track(&"music_ending")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	_pic = TextureRect.new()
	_pic.texture = PICTURE
	_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_pic.modulate.a = 0.0
	add_child(_pic)
	_shade = ColorRect.new()
	_shade.color = Color(0.0, 0.0, 0.0, 0.6)
	_shade.anchor_left = 0.0
	_shade.anchor_right = 1.0
	_shade.anchor_top = 1.0
	_shade.anchor_bottom = 1.0
	_shade.offset_top = -40.0
	add_child(_shade)
	_line = Label.new()
	_line.anchor_left = 0.0
	_line.anchor_right = 1.0
	_line.anchor_top = 1.0
	_line.anchor_bottom = 1.0
	_line.offset_left = 12.0
	_line.offset_right = -12.0
	_line.offset_top = -36.0
	_line.offset_bottom = -6.0
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.modulate.a = 0.0
	add_child(_line)
	_credits = Label.new()
	_credits.text = tr("ENDING_CREDITS")
	_credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_credits.add_theme_color_override("font_color", COL_TEXT)
	_credits.visible = false
	add_child(_credits)
	_hint = Label.new()
	_hint.text = tr("ENDING_HINT")
	_hint.add_theme_color_override("font_color", COL_DIM)
	_hint.anchor_left = 1.0
	_hint.anchor_right = 1.0
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = -80.0
	_hint.offset_top = -12.0
	_hint.visible = false
	add_child(_hint)
	create_tween().tween_property(_pic, "modulate:a", 1.0, 1.5)
	_timer = 1.5


func _process(delta: float) -> void:
	_timer -= delta
	match _stage:
		"lines":
			if _timer <= 0.0:
				_next_line()
		"credits":
			_credits.position.y -= credits_speed * delta
			if _credits.position.y + _credits.size.y < size.y * 0.5:
				_stage = "done"
				_hint.visible = true


func _next_line() -> void:
	_index += 1
	if _index >= line_keys.size():
		_start_credits()
		return
	_line.text = tr(line_keys[_index])
	_line.add_theme_color_override("font_color", COL_RADIO if _index < radio_lines else COL_TEXT)
	_line.modulate.a = 0.0
	if _line_tween:
		_line_tween.kill()
	_line_tween = create_tween()
	_line_tween.tween_property(_line, "modulate:a", 1.0, fade_time)
	_line_tween.tween_interval(maxf(line_time - fade_time * 2.0, 0.1))
	_line_tween.tween_property(_line, "modulate:a", 0.0, fade_time)
	_timer = line_time


func _start_credits() -> void:
	_stage = "credits"
	_line.visible = false
	_shade.visible = false
	create_tween().tween_property(_pic, "modulate:a", 0.25, 2.0)
	_credits.visible = true
	_credits.size.x = size.x
	_credits.position = Vector2(0.0, size.y)


func is_done() -> bool:
	return _stage == "done"


func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		return
	match _stage:
		"lines":
			_timer = 0.0
		"credits":
			_credits.position.y = size.y * 0.5 - _credits.size.y
		"done":
			SceneLoader.go_to_title()
