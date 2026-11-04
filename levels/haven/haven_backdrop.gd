@tool
extends Node2D
## Grey-box drawing of the Haven street: sky, ruins behind the wall, building fronts.
## Placeholder until the Haven art pass; building rectangles are exported so they can be moved.

@export var width: float = 640.0
## Each entry: Rect2 of a building front (x, top y, w, h) with its floor at y = 0.
@export var buildings: Array[Rect2] = []:
	set(value):
		buildings = value
		queue_redraw()
@export var building_colors: Array[Color] = []:
	set(value):
		building_colors = value
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-64.0, -260.0, width + 128.0, 260.0), Color("2a2629"))
	draw_rect(Rect2(-64.0, -120.0, width + 128.0, 120.0), Color("3b302b"))
	# Distant ruins.
	var x: float = -40.0
	var i: int = 0
	while x < width + 40.0:
		var h: float = 30.0 + float((i * 37) % 50)
		draw_rect(Rect2(x, -h - 60.0, 26.0 + float((i * 13) % 20), h), Color("2e2a2b"))
		x += 34.0 + float((i * 7) % 16)
		i += 1
	# Haven's inner wall.
	draw_rect(Rect2(-64.0, -64.0, width + 128.0, 64.0), Color("4a4540"))
	for bx in range(-64, int(width) + 64, 32):
		draw_rect(Rect2(float(bx), -64.0, 30.0, 2.0), Color("57524f"))
	# Building fronts with a door in the middle.
	for b in buildings.size():
		var r: Rect2 = buildings[b]
		var c: Color = building_colors[b] if b < building_colors.size() else Color("5c5450")
		draw_rect(r, c)
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3.0), c.darkened(0.35))
		var door := Rect2(r.get_center().x - 7.0, -26.0, 14.0, 26.0)
		draw_rect(door, Color("1d1b1f"))
		draw_rect(Rect2(door.position.x + 2.0, -24.0, 10.0, 22.0), Color("2c2a2f"))
		draw_rect(Rect2(r.position.x + 6.0, r.position.y + 10.0, 10.0, 8.0), Color("e8b96e", 0.6))
		draw_rect(Rect2(r.end.x - 16.0, r.position.y + 10.0, 10.0, 8.0), Color("e8b96e", 0.6))
	# West gate.
	draw_rect(Rect2(8.0, -72.0, 48.0, 72.0), Color("57524f"))
	draw_rect(Rect2(14.0, -60.0, 36.0, 60.0), Color("2c2a2f"))
	for gx in range(16, 50, 6):
		draw_rect(Rect2(float(gx), -60.0, 2.0, 60.0), Color("736c65"))
