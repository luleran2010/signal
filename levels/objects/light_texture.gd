extends RefCounted
## Builds the round light textures used in dark levels. Few hard steps instead of a smooth
## gradient, so light falls off in bands that match the pixel art.

static func make(radius: int, steps: int = 4) -> GradientTexture2D:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in steps:
		offsets.append(float(i) / float(steps))
		colors.append(Color(1.0, 1.0, 1.0, 1.0 - float(i) / float(steps)))
	offsets.append(0.999)
	colors.append(Color(1.0, 1.0, 1.0, 0.0))
	g.offsets = offsets
	g.colors = colors
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = radius * 2
	tex.height = radius * 2
	return tex
