extends Node
## Plays the background music (audio/music/<name>.ogg, made by tools/music/process_music.py).
## - play(name): crossfades to that track (looping); asking for the track already playing does nothing.
## - stop(): fades the music out.
## Scenes pick their own track (title, Haven, each act, the ending). Boss fights swap in a boss
## track from the EventBus and hand back to the scene's track once the boss falls; dying fades out.

const MUSIC_DIR := "res://audio/music/"
const BUS_MUSIC := &"Music"

## Which track each act's levels use, and which track each boss fight uses.
const ACT_TRACKS := {1: &"music_act1", 2: &"music_act2", 3: &"music_act3"}
const BOSS_TRACKS := {
	&"brood_mother": &"music_boss_beast", &"leviathan": &"music_boss_leviathan",
	&"kiln_captain": &"music_boss_captain", &"kiln_warlord": &"music_boss_kiln",
}

@export var volume_db: float = -6.0
@export var fade_time: float = 1.5
## Quick fade when the player dies.
@export var death_fade: float = 0.8
## Silence after a boss falls (the victory sound plays) before the scene's track returns.
@export var after_boss_delay: float = 2.5

var _player: AudioStreamPlayer
var _old_player: AudioStreamPlayer
var _current: StringName = &""
## The scene's own track, which boss music hands back to.
var _scene_track: StringName = &""
var _streams: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = _make_player()
	_old_player = _make_player()
	EventBus.boss_started.connect(_on_boss_started)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.player_died.connect(func() -> void: stop(death_fade))


## The scene's track: played now, and returned to after a boss fight.
func play_scene_track(track: StringName) -> void:
	_scene_track = track
	play(track)


## The track for an act's levels.
func track_for_act(act: int) -> StringName:
	return ACT_TRACKS.get(act, &"music_act1")


func play(track: StringName, fade: float = -1.0) -> void:
	if track == _current and _player.playing:
		return
	var stream: AudioStream = _stream(track)
	if stream == null:
		return
	_fade_out_current(fade)
	_current = track
	_player.stream = stream
	_player.volume_db = -60.0
	_player.play()
	create_tween().tween_property(_player, "volume_db", volume_db, _fade(fade))


func stop(fade: float = -1.0) -> void:
	_current = &""
	_fade_out_current(fade)


func current() -> StringName:
	return _current


func _on_boss_started(boss_id: StringName, _name_key: String, _max_health: int) -> void:
	if BOSS_TRACKS.has(boss_id):
		play(BOSS_TRACKS[boss_id], 0.6)


func _on_boss_defeated(_boss_id: StringName) -> void:
	stop(0.6)
	await get_tree().create_timer(after_boss_delay).timeout
	if _current == &"" and _scene_track != &"":
		play(_scene_track)


## Moves the playing track onto the spare player and fades it out there.
func _fade_out_current(fade: float) -> void:
	var old: AudioStreamPlayer = _player
	_player = _old_player
	_old_player = old
	if not _old_player.playing:
		return
	var t := create_tween()
	t.tween_property(_old_player, "volume_db", -60.0, _fade(fade))
	t.tween_callback(_old_player.stop)


func _fade(fade: float) -> float:
	return fade_time if fade < 0.0 else fade


func _stream(track: StringName) -> AudioStream:
	if not _streams.has(track):
		var path: String = MUSIC_DIR + String(track) + ".ogg"
		var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		elif s == null:
			push_warning("MusicManager: missing track %s" % path)
		_streams[track] = s
	return _streams[track]


func _make_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = BUS_MUSIC
	p.volume_db = -60.0
	add_child(p)
	return p
