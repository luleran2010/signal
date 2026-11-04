extends Node
## Loads player-facing text from localization/strings.json into the TranslationServer.
## Format: { "KEY": { "en": "...", "zh": "..." } }. Add a language by adding a column.

const STRINGS_PATH := "res://localization/strings.json"


func _ready() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(STRINGS_PATH))
	if not data is Dictionary:
		push_error("Localization: could not read %s" % STRINGS_PATH)
		return
	var by_locale: Dictionary = {}
	for key: String in data:
		var entry: Dictionary = data[key]
		for locale: String in entry:
			if not by_locale.has(locale):
				var t := Translation.new()
				t.locale = locale
				by_locale[locale] = t
			(by_locale[locale] as Translation).add_message(key, entry[locale])
	for t: Translation in by_locale.values():
		TranslationServer.add_translation(t)
