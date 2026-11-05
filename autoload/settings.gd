extends Node
## Player settings: a volume per channel and fullscreen. Kept in user://settings.cfg, apart from
## the save game, and applied at start-up. The settings panel changes them through the setters,
## which apply and save at once. Loaded after AudioManager, which makes the audio buses.

## Volume steps per channel (0 = muted, `steps` = full).
@export var steps: int = 10
## Step 1 is this many dB below full; the steps in between are evenly spaced in dB.
@export var range_db: float = 30.0
## Window size when leaving fullscreen (matches the project's window override).
@export var window_size: Vector2i = Vector2i(1280, 720)

## Which audio buses each volume channel drives.
const CHANNEL_BUSES := {
	&"master": [&"Master"],
	&"effects": [&"SFX", &"UI"],
	&"ambience": [&"Ambience"],
}
const MUTED_DB := -80.0

## Tests point this at a separate file so they never touch the player's settings.
var settings_path: String = "user://settings.cfg"
var volumes: Dictionary[StringName, int] = {}
var fullscreen: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_audio()
	if fullscreen:
		_apply_window()


func channels() -> Array[StringName]:
	var out: Array[StringName] = []
	for ch: StringName in CHANNEL_BUSES:
		out.append(ch)
	return out


func volume(channel: StringName) -> int:
	return volumes.get(channel, steps)


func set_volume(channel: StringName, step: int) -> void:
	volumes[channel] = clampi(step, 0, steps)
	apply_audio()
	save_settings()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply_window()
	save_settings()


## Loudness of a volume step in dB (step 0 is muted separately).
func step_db(step: int) -> float:
	if step <= 0:
		return MUTED_DB
	return -range_db + range_db * float(step - 1) / float(maxi(steps - 1, 1))


func load_settings() -> void:
	volumes.clear()
	for ch: StringName in CHANNEL_BUSES:
		volumes[ch] = steps
	fullscreen = false
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) != OK:
		return
	for ch: StringName in CHANNEL_BUSES:
		volumes[ch] = clampi(int(cfg.get_value("audio", String(ch), steps)), 0, steps)
	fullscreen = bool(cfg.get_value("display", "fullscreen", false))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for ch: StringName in volumes:
		cfg.set_value("audio", String(ch), volumes[ch])
	cfg.set_value("display", "fullscreen", fullscreen)
	if cfg.save(settings_path) != OK:
		push_error("Settings: could not write %s" % settings_path)


func apply_audio() -> void:
	for ch: StringName in CHANNEL_BUSES:
		var step: int = volume(ch)
		for bus: StringName in CHANNEL_BUSES[ch]:
			var i: int = AudioServer.get_bus_index(bus)
			if i == -1:
				continue
			AudioServer.set_bus_mute(i, step == 0)
			AudioServer.set_bus_volume_db(i, step_db(step))


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(window_size)
	var screen: int = DisplayServer.window_get_current_screen()
	var origin: Vector2i = DisplayServer.screen_get_position(screen)
	var free_space := Vector2(DisplayServer.screen_get_size(screen) - window_size)
	DisplayServer.window_set_position(origin + Vector2i(free_space * 0.5))
