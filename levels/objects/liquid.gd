@tool
extends "res://levels/objects/radiation_zone.gd"
## Contaminated liquid whose surface moves: the bottom stays put and the top rises or falls.
## "tide" swings between low and high on a timer (the Flooded Docks); "surge" sits low until
## activate() is called (an alarm), then rises to high and stays (the reactor flood).
## Heights are pixels above the bottom edge; `size.x` is the width.

@export_enum("tide", "surge") var mode: String = "tide"
## "water": murky dock water; "sludge": glowing reactor sludge. Both drawn in code (the tiled sludge
## texture is for small pools; stretched over a big area it stops reading as liquid).
@export_enum("water", "sludge") var look: String = "water":
	set(value):
		look = value
		queue_redraw()
@export var low_height: float = 16.0
@export var high_height: float = 64.0
## Tide: seconds for a full low -> high -> low cycle, and the share of it spent resting at each end.
@export var period: float = 12.0
@export_range(0.0, 0.8) var rest_share: float = 0.4
## Surge: pixels per second while rising.
@export var rise_speed: float = 14.0
## Tide: start partway through the cycle (0..1), so neighbouring pools don't move in step.
@export_range(0.0, 1.0) var phase: float = 0.0

var level: float = 0.0
var _bottom: float = 0.0
var _clock: float = 0.0
var _active: bool = false
var _shown: int = -1


func _ready() -> void:
	super()
	_bottom = position.y + size.y
	level = low_height
	_clock = phase * period
	if not Engine.is_editor_hint() and look == "water":
		AudioManager.set_ambience(&"ambience_docks_loop", 1)
	_apply()


func activate() -> void:
	_active = true


func is_high() -> bool:
	return level >= high_height - 0.5


func _physics_process(delta: float) -> void:
	if not Engine.is_editor_hint():
		_clock += delta
		if mode == "tide":
			level = lerpf(low_height, high_height, _tide(fmod(_clock, period) / period))
		elif _active:
			level = move_toward(level, high_height, rise_speed * delta)
		_apply()
	super(delta)


## 0..1 over one cycle: rest low, rise, rest high, fall (eased), with `rest_share` split between rests.
func _tide(t: float) -> float:
	var move: float = (1.0 - rest_share) * 0.5
	var rest: float = rest_share * 0.5
	if t < rest:
		return 0.0
	if t < rest + move:
		return smoothstep(0.0, 1.0, (t - rest) / move)
	if t < 2.0 * rest + move:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, (t - 2.0 * rest - move) / move)


func _apply() -> void:
	var h: int = maxi(1, roundi(level))
	if h == _shown:
		return
	_shown = h
	position.y = _bottom - float(h)
	size = Vector2(size.x, float(h))


const LOOKS: Dictionary = {
	"water": [Color(0.12, 0.15, 0.19, 0.88), Color(0.18, 0.24, 0.29, 0.88), Color("7a8f9a"), Color("7fb52a")],
	"sludge": [Color(0.11, 0.18, 0.07, 0.92), Color(0.25, 0.42, 0.11, 0.92), Color("c8f05a"), Color("c8f05a")],
}


func _draw() -> void:
	var c: Array = LOOKS[look]
	draw_rect(Rect2(Vector2.ZERO, size), c[0])
	# Slow horizontal bands under the surface.
	var y: float = 4.0
	var i: int = 0
	while y < size.y:
		var drift: float = fmod(_time * (6.0 + float(i % 3) * 3.0) + float(i) * 37.0, 48.0)
		var x: float = -48.0 + drift
		while x < size.x:
			draw_rect(Rect2(maxf(x, 0.0), y, minf(20.0, size.x - maxf(x, 0.0)), 1.0), c[1])
			x += 48.0
		y += 6.0
		i += 1
	# Surface: a bright line with drifting highlights and rising bubbles.
	draw_rect(Rect2(0.0, 0.0, size.x, 1.0), c[1])
	var ripple: int = int(_time * ripple_speed * 4.0)
	for px in range(0, int(size.x)):
		if (px + ripple) % 9 == 0 or (px * 3 - ripple) % 13 == 0:
			draw_rect(Rect2(float(px), 0.0, 1.0, 1.0), c[2])
	for k in 4:
		var bx: float = fmod(23.0 + float(k) * 91.0 + _time * 7.0, maxf(size.x - 2.0, 1.0))
		var by: float = size.y - fmod(_time * (8.0 + float(k)) + float(k) * 11.0, size.y)
		draw_rect(Rect2(roundf(bx), roundf(by), 1.0, 1.0), c[3])
