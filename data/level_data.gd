extends Resource
## One level on the world map.

@export var id: StringName = &""
@export var name_key: String = ""
@export var act: int = 1
@export_file("*.tscn") var scene_path: String = ""
## Position on the map panel, in pixels of the map area (0..1 of its size).
@export var map_position: Vector2 = Vector2.ZERO
