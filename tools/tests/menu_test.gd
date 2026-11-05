extends "res://tools/tests/test_base.gd"
## Menu checks: title background, the route map (opens on the next level, colours by progress)
## and the workshop tier bars. Screenshots go to tools/tests/shots/menu_*.

const COL_GOOD := Color("7fb52a")
const COL_ACCENT := Color("e8b96e")


func _run() -> void:
	results_name = "menu_results"
	var title: Node = await _open("res://ui/title/title.tscn")
	_check("title screen has a background picture", title.get_child(0) is TextureRect and (title.get_child(0) as TextureRect).texture != null)
	await _shot("menu_01_title")
	GameState.unlocked_levels.assign([&"level_01", &"level_02", &"level_03", &"level_04"])
	GameState.cleared_levels.assign([&"level_01", &"level_02", &"level_03"])
	GameState.devices = 20
	GameState.upgrades = {"melee": 1, "health": 3}
	var haven: Node = await _open("res://levels/haven/haven.tscn")
	haven.call("_on_interact", &"map")
	var map: Control = haven.get_node("UI/MapPanel")
	await _wait(0.4)
	var focused: Control = get_viewport().gui_get_focus_owner()
	_check("route map opens on the next level to play", focused == map.list_box.get_child(3),
		focused.text if focused is Button else str(focused))
	var b0: Button = map.list_box.get_child(0)
	var b3: Button = map.list_box.get_child(3)
	_check("cleared routes are green", b0.get_theme_color("font_color") == COL_GOOD)
	_check("the next route is amber", b3.get_theme_color("font_color") == COL_ACCENT)
	_check("no star marks in the list", not b0.text.contains("*"), b0.text)
	await _shot("menu_02_route_map")
	map.close()
	await _wait(0.2)
	haven.call("_on_interact", &"workshop")
	var shop: Control = haven.get_node("UI/WorkshopPanel")
	await _wait(0.4)
	var row: Button = shop.list_box.get_child(0)
	_check("workshop rows show a tier bar", row.get_child_count() > 0 and row.get_child(row.get_child_count() - 1).get("tiers") == 2)
	_check("no # marks in the workshop", not row.text.contains("#"), row.text)
	await _shot("menu_03_workshop")
	var health_row: Button = shop.list_box.get_child(1)
	health_row.grab_focus()
	await _wait(0.3)
	await _shot("menu_04_workshop_maxed")
	shop.close()
