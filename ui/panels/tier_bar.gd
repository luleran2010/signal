extends Control
## A segmented bar showing upgrade tiers: one block per tier, bought tiers filled.
## Used in workshop rows (small) and the workshop detail (wide).

const COL_FILL := Color("e8b96e")
const COL_FILL_EDGE := Color("b06a35")
const COL_EMPTY := Color("2c2a2f")
const COL_FRAME := Color("0e0e12")

## Total tiers to buy and how many are bought.
var tiers: int = 2:
	set(value):
		tiers = value
		queue_redraw()
var bought: int = 0:
	set(value):
		bought = value
		queue_redraw()
var gap: float = 1.0


func _draw() -> void:
	var n: int = maxi(tiers, 1)
	var w: float = floorf((size.x - gap * float(n - 1)) / float(n))
	for i in n:
		var r := Rect2(float(i) * (w + gap), 0.0, w, size.y)
		draw_rect(r, COL_FRAME)
		var inner := r.grow(-1.0)
		if i < bought:
			draw_rect(inner, COL_FILL)
			draw_rect(Rect2(inner.position.x, inner.end.y - 1.0, inner.size.x, 1.0), COL_FILL_EDGE)
		else:
			draw_rect(inner, COL_EMPTY)
