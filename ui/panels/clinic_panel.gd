extends "res://ui/panels/panel_base.gd"
## Clinic: spend food on treatment (full health, radiation cleared) or cure doses.


func open() -> void:
	title_label.text = tr("CLINIC_TITLE")
	super()


func _list_items() -> Array[String]:
	var d: Resource = GameState.data
	return [
		tr("CLINIC_TREATMENT") % d.treatment_cost,
		tr("CLINIC_CURE") % d.cure_cost,
	]


func _show_detail(index: int) -> void:
	clear_detail()
	add_detail(tr("CLINIC_STOCK") % [GameState.food, GameState.cure_doses, GameState.max_cures()], COL_ACCENT)
	add_detail(tr("CLINIC_STATE") % [GameState.current_hp(), GameState.max_health(), roundi(GameState.player_rad)])
	if index == 0:
		add_detail(tr("CLINIC_TREATMENT_DESC"))
		if not GameState.needs_treatment():
			add_detail(tr("CLINIC_NOT_NEEDED"), COL_DIM)
		elif GameState.food < GameState.data.treatment_cost:
			add_detail(tr("UI_NOT_ENOUGH_FOOD"), COL_BAD)
	elif index == 1:
		add_detail(tr("CLINIC_CURE_DESC"))
		if GameState.cure_doses >= GameState.max_cures():
			add_detail(tr("CLINIC_CURES_FULL"), COL_DIM)
		elif GameState.food < GameState.data.cure_cost:
			add_detail(tr("UI_NOT_ENOUGH_FOOD"), COL_BAD)


func _activate(index: int) -> void:
	var ok: bool = GameState.buy_treatment() if index == 0 else GameState.buy_cure()
	if ok:
		AudioManager.play(&"radiation_cure")
		EventBus.toast.emit(tr("TOAST_TREATED") if index == 0 else tr("TOAST_CURE_BOUGHT"))
		SaveManager.save_game()
