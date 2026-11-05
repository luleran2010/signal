extends CanvasLayer
## Screen-space parallax background. Each layer is a repeating 180 px tall strip that scrolls
## at a fraction of the camera's movement. Layers are drawn back to front.

@export var layers: Array[Texture2D] = []
## Horizontal scroll factor per layer (0 = fixed to the screen, 1 = moves with the world).
@export var scroll_x: Array[float] = [0.05, 0.2, 0.4]
## Vertical scroll factor per layer, so climbing shows a little more sky.
@export var scroll_y: Array[float] = [0.02, 0.08, 0.15]
## Camera y at which the layers sit at their default height (camera resting on the ground).
@export var base_camera_y: float = -26.0
## Per layer: how far above the screen bottom it ends, so skylines meet the ground line
## instead of hiding behind it. The sky stays full-screen.
@export var bottom_offset: Array[float] = [0.0, 56.0, 56.0]
## Multiplies every layer (dark levels darken their backdrop, which CanvasModulate can't reach).
@export var tint: Color = Color.WHITE

var _sprites: Array[Sprite2D] = []
## Solid fill under each lifted layer, so nothing behind it shows when the camera rises.
var _fills: Array[ColorRect] = []


func _ready() -> void:
	layer = -10
	for i in layers.size():
		var s := Sprite2D.new()
		s.texture = layers[i]
		s.centered = false
		s.region_enabled = true
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var fill := ColorRect.new()
		fill.color = _base_color(layers[i])
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fill.modulate = tint
		s.modulate = tint
		add_child(fill)
		add_child(s)
		_sprites.append(s)
		_fills.append(fill)


func _process(_delta: float) -> void:
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam == null:
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var center: Vector2 = cam.get_screen_center_position()
	var left: float = center.x - view.x * 0.5
	for i in _sprites.size():
		var fx: float = scroll_x[i] if i < scroll_x.size() else 0.0
		var fy: float = scroll_y[i] if i < scroll_y.size() else 0.0
		var lift: float = bottom_offset[i] if i < bottom_offset.size() else 0.0
		var s: Sprite2D = _sprites[i]
		s.region_rect = Rect2(roundf(left * fx), 0.0, view.x, float(s.texture.get_height()))
		s.position = Vector2(0.0, roundf((base_camera_y - center.y) * fy) + view.y - lift - float(s.texture.get_height()))
		var bottom: float = s.position.y + float(s.texture.get_height())
		_fills[i].visible = lift > 0.0
		_fills[i].position = Vector2(0.0, bottom - 1.0)
		_fills[i].size = Vector2(view.x, maxf(view.y - bottom + 1.0, 0.0))


## Most common opaque colour on the bottom row of a layer: what the ground beneath it looks like.
func _base_color(tex: Texture2D) -> Color:
	var img: Image = tex.get_image()
	var counts: Dictionary = {}
	var y: int = img.get_height() - 1
	for x in img.get_width():
		var c: Color = img.get_pixel(x, y)
		if c.a > 0.5:
			counts[c] = int(counts.get(c, 0)) + 1
	var best: Color = Color(0, 0, 0, 0)
	var best_n: int = 0
	for c: Color in counts:
		if counts[c] > best_n:
			best = c
			best_n = counts[c]
	return best
