extends "res://tools/tests/test_base.gd"
## Settings menu checks: opens from the title and the pause menu, A/D change a volume, the bus
## follows, the value is saved and read back, Esc returns to the menu that opened it, and the
## Language row switches the menus to Chinese and back.
## Uses its own settings file; the player's settings are reloaded at the end.

const TEST_SETTINGS := "user://test_settings.cfg"


func _run() -> void:
	results_name = "settings_results"
	var real_path: String = Settings.settings_path
	Settings.settings_path = TEST_SETTINGS
	_remove_test_file()
	Settings.load_settings()
	Settings.apply_audio()
	Settings.set_language("en")

	var title: Node = await _open("res://ui/title/title.tscn")
	var settings_button: Button = title.get("_settings_button")
	_check("title has a Settings button", settings_button != null and settings_button.text == tr("TITLE_SETTINGS"))
	settings_button.pressed.emit()
	await _wait(0.2)
	var panel: Control = title.get("_settings")
	_check("settings panel opens from the title", panel.visible and not (title.get("_menu") as Control).visible)
	await _shot("settings_01_title")
	var panel_rect: Rect2 = panel.get_global_rect()
	var title_label: Label = title.get_child(1)
	var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	_check("panel fits on screen", screen.encloses(panel_rect), str(panel_rect))
	_check("panel clear of the game title", panel_rect.position.y >= title_label.get_global_rect().end.y,
		"panel top %.0f, title bottom %.0f" % [panel_rect.position.y, title_label.get_global_rect().end.y])
	var focused: Control = get_viewport().gui_get_focus_owner()
	_check("first row (Volume) has focus", focused is Button and (focused as Button).text == tr("SETTINGS_MASTER"))
	await _key("ui_left")
	await _key("ui_left")
	await _wait(0.1)
	_check("A lowers the master volume two steps", Settings.volume(&"master") == Settings.steps - 2, str(Settings.volume(&"master")))
	var master: int = AudioServer.get_bus_index(&"Master")
	_check("master bus follows", is_equal_approx(AudioServer.get_bus_volume_db(master), Settings.step_db(Settings.steps - 2)),
		"%.2f dB" % AudioServer.get_bus_volume_db(master))
	await _key("ui_down")  # Music
	await _key("ui_down")  # Effects
	for i in Settings.steps:
		await _key("ui_left")
	await _wait(0.1)
	var sfx: int = AudioServer.get_bus_index(&"SFX")
	_check("effects can be muted", Settings.volume(&"effects") == 0 and AudioServer.is_bus_mute(sfx))
	await _shot("settings_02_changed")
	Settings.load_settings()
	_check("settings saved and read back", Settings.volume(&"master") == Settings.steps - 2 and Settings.volume(&"effects") == 0)
	Settings.set_volume(&"effects", Settings.steps)
	_check("unmuting clears the mute", not AudioServer.is_bus_mute(sfx))
	await _key("ui_cancel")
	await _wait(0.2)
	_check("Esc closes settings back to the title menu", not panel.visible and (title.get("_menu") as Control).visible)
	_check("focus returns to Settings", get_viewport().gui_get_focus_owner() == settings_button)

	settings_button.pressed.emit()
	await _wait(0.2)
	for i in Settings.channels().size():
		await _key("ui_down")
	var lang_row: Control = get_viewport().gui_get_focus_owner()
	_check("Language row follows the volume rows", lang_row is Button and (lang_row as Button).text == tr("SETTINGS_LANGUAGE"))
	await _key("ui_right")
	await _wait(0.1)
	_check("D switches the language to Chinese", Settings.language == "zh" and TranslationServer.get_locale() == "zh")
	_check("settings panel relabels", (lang_row as Button).text == "语言", (lang_row as Button).text)
	_check("title menu relabels", settings_button.text == "设置", settings_button.text)
	await _shot("settings_04_chinese")
	Settings.load_settings()
	_check("language saved and read back", Settings.language == "zh")
	await _key("ui_left")
	await _wait(0.1)
	_check("A switches back to English", Settings.language == "en" and settings_button.text == "Settings")
	await _key("ui_cancel")
	await _wait(0.2)

	await _open("res://levels/level_01/level_01.tscn")
	var pause: Node = get_tree().root.find_child("PauseMenu", true, false)
	await _key("pause")
	await _wait(0.2)
	_check("game pauses", get_tree().paused)
	var pause_settings: Button = pause.get("_settings_button")
	pause_settings.grab_focus()
	pause_settings.pressed.emit()
	await _wait(0.2)
	var ppanel: Control = pause.get("_settings")
	_check("settings opens from the pause menu", ppanel.visible and not (pause.get("_frame") as Control).visible)
	await _shot("settings_03_pause")
	await _key("ui_cancel")
	await _wait(0.2)
	_check("Esc in settings returns to the pause menu (still paused)",
		not ppanel.visible and (pause.get("_frame") as Control).visible and get_tree().paused)
	await _key("pause")
	await _wait(0.2)
	_check("Esc again resumes", not get_tree().paused)

	_remove_test_file()
	Settings.settings_path = real_path
	Settings.load_settings()
	Settings.apply_audio()


func _remove_test_file() -> void:
	if FileAccess.file_exists(TEST_SETTINGS):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))
