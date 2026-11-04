extends "res://ui/panels/panel_base.gd"
## Workshop: spend devices on tiered upgrades from data/upgrades/.


func open() -> void:
	title_label.text = tr("WORKSHOP_TITLE")
	super()


func _upgrades() -> Array[Resource]:
	return GameState.data.upgrades


func _list_items() -> Array[String]:
	var out: Array[String] = []
	for u: Resource in _upgrades():
		var tier: int = GameState.upgrade_tier(u.id)
		var pips: String = "#".repeat(tier) + "-".repeat(u.costs.size() - tier)
		out.append("%s  %s" % [tr(u.name_key), pips])
	return out


func _show_detail(index: int) -> void:
	clear_detail()
	add_detail(tr("WORKSHOP_STOCK") % GameState.devices, COL_ACCENT)
	if index < 0:
		return
	var u: Resource = _upgrades()[index]
	var tier: int = GameState.upgrade_tier(u.id)
	add_detail(tr(u.name_key))
	add_detail(tr(u.desc_key), COL_DIM)
	var now: String = _format(u, u.values[tier])
	if tier >= u.costs.size():
		add_detail(tr("WORKSHOP_NOW") % now)
		add_detail(tr("WORKSHOP_MAXED"), COL_GOOD)
		return
	add_detail(tr("WORKSHOP_NEXT") % [now, _format(u, u.values[tier + 1])])
	var cost: int = u.costs[tier]
	add_detail(tr("WORKSHOP_COST") % cost, COL_TEXT if GameState.devices >= cost else COL_BAD)


func _activate(index: int) -> void:
	var u: Resource = _upgrades()[index]
	if GameState.buy_upgrade(u.id):
		EventBus.toast.emit(tr("TOAST_UPGRADED") % tr(u.name_key))
		SaveManager.save_game()


func _format(u: Resource, value: float) -> String:
	match u.stat:
		"radiation_resistance":
			return "%d%%" % roundi(value * 100.0)
		"melee_bonus":
			return tr("MELEE_TIER_%d" % int(value))
		_:
			return str(int(value))
