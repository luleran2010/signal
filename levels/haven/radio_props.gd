extends Node2D
## Props outside Haven's radio room that grow with the story: nothing in Act 1, a workbench of
## salvaged parts in Act 2 (after level 4), a working transmitter with a mast and blinking lights
## in Act 3 (after level 8), and a steady green light once the relay message has been sent.

const WOOD := Color("66392a")
const WOOD_LIGHT := Color("8a4f2c")
const STEEL := [Color("1e2630"), Color("2f3d4a"), Color("4a5d6b"), Color("7a8f9a")]
const COPPER := Color("d18e4a")
const LIT := Color("c8f05a")
const RED := Color("d1452e")
const AMBER := Color("e8b96e")

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	if stage() >= 3:
		queue_redraw()


## 1 = empty, 2 = bench of parts, 3 = transmitter, 4 = transmitter after the message got through.
func stage() -> int:
	if GameState.game_completed:
		return 4
	if GameState.is_cleared(&"level_08"):
		return 3
	if GameState.is_cleared(&"level_04"):
		return 2
	return 1


func _draw() -> void:
	match stage():
		2:
			_draw_bench()
		3, 4:
			_draw_transmitter()


func _draw_bench() -> void:
	# Trestle table with a coil, a gutted radio and loose boards.
	draw_rect(Rect2(0.0, -10.0, 22.0, 2.0), WOOD_LIGHT)
	draw_rect(Rect2(0.0, -8.0, 22.0, 1.0), WOOD)
	draw_rect(Rect2(2.0, -7.0, 2.0, 7.0), WOOD)
	draw_rect(Rect2(18.0, -7.0, 2.0, 7.0), WOOD)
	draw_rect(Rect2(3.0, -15.0, 7.0, 5.0), STEEL[1])
	draw_rect(Rect2(3.0, -15.0, 7.0, 1.0), STEEL[2])
	draw_rect(Rect2(5.0, -13.0, 2.0, 2.0), STEEL[0])
	for i in 3:
		draw_rect(Rect2(12.0 + float(i) * 2.0, -13.0, 1.0, 3.0), COPPER)
	draw_rect(Rect2(17.0, -12.0, 4.0, 2.0), Color("2f6b1c"))  # a circuit board
	draw_rect(Rect2(24.0, -4.0, 6.0, 4.0), STEEL[1])  # crate of parts
	draw_rect(Rect2(24.0, -4.0, 6.0, 1.0), STEEL[3])


func _draw_transmitter() -> void:
	# Mast up the wall with a dish, a cable down to a cabinet of dials and lights.
	draw_rect(Rect2(-4.0, -120.0, 2.0, 120.0), STEEL[2])
	var y: float = -116.0
	while y < -4.0:
		draw_rect(Rect2(-6.0, y, 6.0, 1.0), STEEL[1])
		y += 10.0
	draw_rect(Rect2(-10.0, -126.0, 10.0, 3.0), STEEL[3])
	draw_rect(Rect2(-9.0, -129.0, 8.0, 3.0), STEEL[2])
	var tip_on: bool = stage() == 4 or int(_time * 2.0) % 2 == 0
	draw_rect(Rect2(-4.0, -132.0, 2.0, 2.0), (LIT if stage() == 4 else RED) if tip_on else STEEL[0])
	draw_line(Vector2(-2.0, -6.0), Vector2(4.0, -6.0), Color("1d1b1f"), 1.0)
	draw_rect(Rect2(4.0, -20.0, 16.0, 20.0), STEEL[1])
	draw_rect(Rect2(4.0, -20.0, 16.0, 1.0), STEEL[3])
	draw_rect(Rect2(6.0, -17.0, 5.0, 4.0), STEEL[0])
	draw_rect(Rect2(8.0, -16.0, 1.0, 2.0), AMBER)  # needle
	for i in 3:
		var on: bool = stage() == 4 or int(_time * 3.0 + float(i)) % 3 != 0
		draw_rect(Rect2(13.0 + float(i) * 2.0, -16.0, 1.0, 1.0), LIT if on else STEEL[0])
	draw_rect(Rect2(6.0, -10.0, 12.0, 1.0), STEEL[2])
	draw_rect(Rect2(6.0, -7.0, 12.0, 1.0), STEEL[2])
