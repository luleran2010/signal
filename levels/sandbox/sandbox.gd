extends Node2D
## M0 check scene: confirms resolution, scaling and pixel filtering.

func _ready() -> void:
	print("Signal sandbox ready. Viewport: ", get_viewport_rect().size)
	SaveManager.save_game()
	print("Save/load test: ", SaveManager.load_game())
