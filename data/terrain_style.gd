extends Resource
## Textures a terrain block draws with. One style per biome (data/terrain/).

## Repeating texture for the body of solid blocks.
@export var fill: Texture2D
## Strip drawn along the top face of solid blocks (repeats horizontally).
@export var top: Texture2D
## Repeating texture for one-way platforms.
@export var platform: Texture2D
## Pixels of the platform texture shown (thin boards).
@export var platform_height: float = 6.0
## Dark edge drawn down the sides of solid blocks so they read against the background.
@export var edge_color: Color = Color("0e0e12")
