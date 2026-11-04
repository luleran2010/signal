extends Resource
## One intel document. Text is stored as translation keys; an optional picture.

@export var id: StringName = &""
@export var level_id: StringName = &""
## Story intel advances the plot; hidden intel is optional lore off the main path.
@export var is_story: bool = true
@export var title_key: String = ""
@export var body_key: String = ""
@export var image: Texture2D
