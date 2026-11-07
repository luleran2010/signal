extends "res://tools/tests/test_base.gd"
## Music checks: every track loads and loops, each scene starts its own track (title, Haven,
## each act's levels, the ending), bosses swap in their track and hand back afterwards, dying
## fades the music out, and the Music volume channel drives the Music bus.

const TRACKS: Array[StringName] = [
	&"music_title", &"music_haven", &"music_act1", &"music_act2", &"music_act3",
	&"music_boss_beast", &"music_boss_leviathan", &"music_boss_captain", &"music_boss_kiln", &"music_ending",
]


func _run() -> void:
	results_name = "music_results"
	for t: StringName in TRACKS:
		var s: AudioStream = MusicManager._stream(t)
		_check("%s loads and loops" % t, s is AudioStreamOggVorbis and (s as AudioStreamOggVorbis).loop,
			"%.1f s" % (s.get_length() if s else 0.0))
	_check("Music bus exists", AudioServer.get_bus_index(&"Music") != -1)
	_check("settings has a music channel", Settings.channels().has(&"music"))

	await _open("res://ui/title/title.tscn")
	_check("title plays the title theme", MusicManager.current() == &"music_title")
	await _open("res://levels/haven/haven.tscn")
	_check("Haven plays the Haven theme", MusicManager.current() == &"music_haven")
	await _wait(2.0)
	var p: AudioStreamPlayer = MusicManager.get("_player")
	_check("music is audible after the fade-in", p.playing and p.volume_db > -10.0, "%.1f dB" % p.volume_db)
	for pair: Array in [[&"level_01", &"music_act1"], [&"level_05", &"music_act2"], [&"level_09", &"music_act3"]]:
		await _open("res://levels/%s/%s.tscn" % [pair[0], pair[0]])
		_check("%s plays %s" % pair, MusicManager.current() == pair[1], String(MusicManager.current()))

	EventBus.boss_started.emit(&"kiln_warlord", "", 10)
	_check("Warlord fight plays the Kiln boss track", MusicManager.current() == &"music_boss_kiln")
	EventBus.boss_started.emit(&"leviathan", "", 10)
	_check("Leviathan fight plays its own track", MusicManager.current() == &"music_boss_leviathan")
	EventBus.boss_started.emit(&"kiln_captain", "", 10)
	_check("Kiln Captain fight plays its own track", MusicManager.current() == &"music_boss_captain")
	EventBus.boss_started.emit(&"brood_mother", "", 10)
	_check("Brood Mother fight plays the beast boss track", MusicManager.current() == &"music_boss_beast")
	EventBus.boss_defeated.emit(&"brood_mother")
	_check("music stops when the boss falls", MusicManager.current() == &"")
	await _wait(MusicManager.after_boss_delay + 0.3)
	_check("level track returns after the boss", MusicManager.current() == &"music_act3")
	EventBus.player_died.emit()
	_check("dying fades the music out", MusicManager.current() == &"")

	await _open("res://ui/ending/ending.tscn")
	_check("ending plays the ending theme", MusicManager.current() == &"music_ending")

	var bus: int = AudioServer.get_bus_index(&"Music")
	var before: int = Settings.volume(&"music")
	Settings.volumes[&"music"] = 3
	Settings.apply_audio()
	_check("music volume drives the Music bus", is_equal_approx(AudioServer.get_bus_volume_db(bus), Settings.step_db(3)))
	Settings.volumes[&"music"] = before
	Settings.apply_audio()
