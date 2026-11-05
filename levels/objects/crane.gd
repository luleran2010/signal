@tool
extends Node2D
## Dock crane (scenery, not solid): a lattice tower with a jib reaching out over the arena.
## Position = foot of the tower. The jib runs `jib_length` pixels to the left at `height`.

const STEEL := [Color("1e2630"), Color("2f3d4a"), Color("4a5d6b")]
const RUST := Color("8a4f2c")
const RUST_DARK := Color("66392a")
const WARN := Color("d1452e")

@export var height: float = 176.0:
	set(value):
		height = value
		queue_redraw()
@export var jib_length: float = 448.0:
	set(value):
		jib_length = value
		queue_redraw()
@export var tower_width: float = 24.0


func _draw() -> void:
	var w: float = tower_width
	# Tower legs and cross bracing.
	draw_rect(Rect2(-w * 0.5, -height, 3.0, height), STEEL[1])
	draw_rect(Rect2(w * 0.5 - 3.0, -height, 3.0, height), STEEL[1])
	var y: float = -16.0
	var flip: bool = false
	while y > -height:
		var a := Vector2(-w * 0.5 + 2.0, y)
		var b := Vector2(w * 0.5 - 2.0, y - 16.0)
		if flip:
			var t: float = a.x
			a.x = b.x
			b.x = t
		draw_line(a, b, RUST_DARK, 1.0)
		draw_rect(Rect2(-w * 0.5, y, w, 2.0), RUST)
		y -= 16.0
		flip = not flip
	# Cab at the top.
	draw_rect(Rect2(-w * 0.5 - 4.0, -height - 14.0, w + 8.0, 14.0), RUST)
	draw_rect(Rect2(-w * 0.5 - 4.0, -height - 14.0, w + 8.0, 2.0), Color("b06a35"))
	draw_rect(Rect2(-w * 0.5, -height - 10.0, 8.0, 5.0), STEEL[0])
	# Jib: two chords with a zigzag between, reaching left.
	var top: float = -height - 6.0
	draw_rect(Rect2(-jib_length, top - 1.0, jib_length, 2.0), STEEL[2])
	draw_rect(Rect2(-jib_length, top + 9.0, jib_length, 2.0), STEEL[1])
	var x: float = 0.0
	var up: bool = true
	while x > -jib_length:
		draw_line(Vector2(x, top + (0.0 if up else 10.0)), Vector2(x - 12.0, top + (10.0 if up else 0.0)), STEEL[1], 1.0)
		x -= 12.0
		up = not up
	# Counterweight and a warning light at the tip.
	draw_rect(Rect2(w * 0.5, top - 2.0, 18.0, 12.0), STEEL[0])
	draw_rect(Rect2(-jib_length, top - 4.0, 3.0, 3.0), WARN)
