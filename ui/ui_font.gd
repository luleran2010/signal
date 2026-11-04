extends RefCounted
## Shared font lookup for nodes that draw text themselves (not Controls).

static func get_font() -> Font:
	var theme: Theme = ThemeDB.get_project_theme()
	if theme and theme.default_font:
		return theme.default_font
	return ThemeDB.fallback_font
