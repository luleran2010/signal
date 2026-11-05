extends "res://ui/panels/panel_base.gd"
## Workshop: spend devices on tiered upgrades from data/upgrades/, or hand-load ammo (last row).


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
	out.append(tr("WORKSHOP_AMMO") % GameState.data.ammo_craft_cost)
	return out


func _is_ammo_row(index: int) -> bool:
	return index == _upgrades().size()


func _show_detail(index: int) -> void:
	clear_detail()
	add_detail(tr("WORKSHOP_STOCK") % GameState.devices, COL_ACCENT)
	if index < 0:
		return
	if _is_ammo_row(index):
		_show_ammo_detail()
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


func _show_ammo_detail() -> void:
	var d: Resource = GameState.data
	add_detail(tr("WORKSHOP_AMMO_NAME"))
	add_detail(tr("WORKSHOP_AMMO_DESC") % d.ammo_craft_amount, COL_DIM)
	add_detail(tr("WORKSHOP_AMMO_STOCK") % [GameState.ammo, GameState.max_ammo()])
	if GameState.ammo_full():
		add_detail(tr("WORKSHOP_AMMO_FULL"), COL_GOOD)
	else:
		add_detail(tr("WORKSHOP_COST") % d.ammo_craft_cost, COL_TEXT if GameState.devices >= d.ammo_craft_cost else COL_BAD)


func _activate(index: int) -> void:
	if _is_ammo_row(index):
		if GameState.craft_ammo():
			EventBus.toast.emit(tr("TOAST_AMMO_MADE") % GameState.data.ammo_craft_amount)
			SaveManager.save_game()
		return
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
		"gun_bonus":
			return "+%d" % int(value)
		_:
			return str(int(value))
