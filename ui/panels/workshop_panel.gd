extends "res://ui/panels/panel_base.gd"
## Workshop: spend devices on tiered upgrades from data/upgrades/, or hand-load ammo (last row).
## Each upgrade row and its detail show the tiers as a segmented bar (tier_bar.gd).

const TierBar = preload("res://ui/panels/tier_bar.gd")


func open() -> void:
	title_label.text = tr("WORKSHOP_TITLE")
	super()


func _upgrades() -> Array[Resource]:
	return GameState.data.upgrades


func _list_items() -> Array[String]:
	var out: Array[String] = []
	for u: Resource in _upgrades():
		out.append(tr(u.name_key))
	out.append(tr("WORKSHOP_AMMO") % GameState.data.ammo_craft_cost)
	return out


## Upgrade rows get a small tier bar at their right edge.
func _decorate_item(button: Button, index: int) -> void:
	if _is_ammo_row(index):
		return
	var u: Resource = _upgrades()[index]
	var bar := _make_bar(u)
	bar.anchor_left = 1.0
	bar.anchor_right = 1.0
	bar.anchor_top = 0.5
	bar.anchor_bottom = 0.5
	bar.offset_left = -4.0 - 7.0 * float(u.costs.size())
	bar.offset_right = -4.0
	bar.offset_top = -2.0
	bar.offset_bottom = 3.0
	button.add_child(bar)


func _make_bar(u: Resource) -> Control:
	var bar: Control = TierBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.set("tiers", u.costs.size())
	bar.set("bought", GameState.upgrade_tier(u.id))
	return bar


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
	var big := _make_bar(u)
	big.custom_minimum_size = Vector2(22.0 * float(u.costs.size()), 7.0)
	big.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	detail_box.add_child(big)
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
			AudioManager.play(&"workshop_craft")
			EventBus.toast.emit(tr("TOAST_AMMO_MADE") % GameState.data.ammo_craft_amount)
			SaveManager.save_game()
		return
	var u: Resource = _upgrades()[index]
	if GameState.buy_upgrade(u.id):
		AudioManager.play(&"workshop_craft")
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
