extends Node
## Plays every sound effect (audio/sfx/<name>.wav, made by tools/sfx/generate_sfx.js).
## - play(name): a one-shot heard everywhere (UI, jingles, the player's own sounds).
## - play_at(name, position): a one-shot in the world; quieter with distance, panned left/right.
## - attach_loop(node, name): a looping sound that follows `node` and stops when it is freed.
## - set_ambience(name, priority): the background loop; the highest priority request in a scene wins.
## Game events from the EventBus (pickups, intel, checkpoints, deaths, boss wins, level ends) and
## every menu button are hooked up here, so most scripts never call this directly.

const SFX_DIR := "res://audio/sfx/"
const BUS_SFX := &"SFX"
const BUS_UI := &"UI"
const BUS_AMBIENCE := &"Ambience"
## Made here, with the other buses, so it exists before Settings applies the volumes.
const BUS_MUSIC := &"Music"

## Positional players: how far (px) a sound carries, and how fast it fades.
@export var max_distance: float = 420.0
@export var attenuation: float = 1.6
## One-shot voices that can play at once.
@export var voice_count: int = 24
## The same sound never restarts sooner than this (seconds), so a burst of hits stays one sound.
@export var repeat_guard: float = 0.045
## Random pitch spread (+/- share) for gameplay one-shots; UI sounds and jingles keep their pitch.
@export var pitch_spread: float = 0.06
@export var ambience_volume_db: float = -4.0
@export var ambience_fade: float = 1.2

## Per-sound volume trims (dB) and sounds that never get a random pitch.
const VOLUME_DB := {
	&"player_footstep": -8.0, &"player_land": -4.0, &"npc_talk": -6.0, &"melee_swing": -3.0,
	&"crawler_skitter": -4.0, &"acid_sizzle": -5.0, &"gun_empty": -2.0,
}
const STEADY := [
	&"ui_move", &"ui_confirm", &"ui_back", &"ui_pause", &"checkpoint", &"level_complete",
	&"boss_defeated", &"pickup_intel", &"player_death", &"transmitter_signal", &"radiation_cure",
]

var _streams: Dictionary = {}      # name -> AudioStream (loaded on first use)
var _loop_streams: Dictionary = {} # name -> looping copy
var _last_played: Dictionary = {}  # name -> time (s)
var _voices: Array[AudioStreamPlayer2D] = []
var _flat_voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _next_flat: int = 0
var _ambience: AudioStreamPlayer
var _ambience_old: AudioStreamPlayer
var _ambience_name: StringName = &""
var _ambience_priority: int = -1
var _ambience_requested: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	for i in voice_count:
		var v := AudioStreamPlayer2D.new()
		v.bus = BUS_SFX
		v.max_distance = max_distance
		v.attenuation = attenuation
		add_child(v)
		_voices.append(v)
	for i in 8:
		var f := AudioStreamPlayer.new()
		f.bus = BUS_SFX
		add_child(f)
		_flat_voices.append(f)
	_ambience = _make_ambience_player()
	_ambience_old = _make_ambience_player()
	_connect_events()
	get_tree().node_added.connect(_on_node_added)


# --- Public API ---------------------------------------------------------------------------------

## A one-shot heard at full volume wherever the camera is.
func play(sfx: StringName, volume_db: float = 0.0, pitch: float = 0.0) -> void:
	var stream: AudioStream = _start(sfx)
	if stream == null:
		return
	var f: AudioStreamPlayer = _flat_voices[_next_flat]
	_next_flat = (_next_flat + 1) % _flat_voices.size()
	f.bus = BUS_UI if String(sfx).begins_with("ui_") else BUS_SFX
	f.stream = stream
	f.volume_db = volume_db + VOLUME_DB.get(sfx, 0.0)
	f.pitch_scale = _pitch_for(sfx, pitch)
	f.play()


## A one-shot placed in the world at `at` (global position).
func play_at(sfx: StringName, at: Vector2, volume_db: float = 0.0, pitch: float = 0.0) -> void:
	var stream: AudioStream = _start(sfx)
	if stream == null:
		return
	var v: AudioStreamPlayer2D = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	v.stream = stream
	v.global_position = at
	v.volume_db = volume_db + VOLUME_DB.get(sfx, 0.0)
	v.pitch_scale = _pitch_for(sfx, pitch)
	v.play()


## A short burst of the same sound (NPC chatter): `count` plays, `gap` seconds apart.
func play_burst(sfx: StringName, at: Vector2, count: int, gap: float) -> void:
	for i in count:
		if i > 0:
			await get_tree().create_timer(gap).timeout
		_last_played.erase(sfx)  # the burst itself may repeat faster than repeat_guard
		play_at(sfx, at, 0.0, randf_range(-0.12, 0.12))


## A looping sound that rides on `node` (follows it, pauses with it, ends when it is freed).
## Returns the player so the caller can stop or restart it.
func attach_loop(node: Node2D, sfx: StringName, volume_db: float = 0.0, autoplay: bool = true) -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	p.stream = looping_stream(sfx)
	p.bus = BUS_SFX
	p.volume_db = volume_db
	p.max_distance = max_distance
	p.attenuation = attenuation
	node.add_child(p)
	if autoplay and p.stream:
		p.play()
	return p


## A loop heard everywhere (an alarm), stopped after `seconds`.
func play_loop_for(sfx: StringName, seconds: float, volume_db: float = 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = looping_stream(sfx)
	p.bus = BUS_SFX
	p.volume_db = volume_db
	add_child(p)
	p.play()
	await get_tree().create_timer(seconds).timeout
	var t := create_tween()
	t.tween_property(p, "volume_db", -40.0, 0.4)
	t.tween_callback(p.queue_free)


## Asks for a background loop. Within one scene the highest priority wins (level default 0,
## water 1, storm 2), so the order nodes become ready in doesn't matter.
func set_ambience(sfx: StringName, priority: int = 0) -> void:
	_ambience_requested = true
	if priority < _ambience_priority or sfx == _ambience_name:
		_ambience_priority = maxi(priority, _ambience_priority)
		return
	_ambience_priority = priority
	_switch_ambience(sfx)


## SceneLoader calls these around a scene change: requests reset, and a scene that asks for no
## ambience (title, ending) fades the old one out.
func scene_leaving() -> void:
	_ambience_priority = -1
	_ambience_requested = false


func scene_entered() -> void:
	if not _ambience_requested:
		_switch_ambience(&"")


# --- Event hooks ---------------------------------------------------------------------------------

func _connect_events() -> void:
	EventBus.pickup_collected.connect(_on_pickup)
	EventBus.intel_found.connect(func(_id: StringName) -> void: play(&"pickup_intel"))
	EventBus.checkpoint_reached.connect(func(_id: StringName) -> void: play(&"checkpoint"))
	EventBus.player_died.connect(func() -> void: play(&"player_death"))
	EventBus.boss_defeated.connect(func(_id: StringName) -> void: play(&"boss_defeated"))
	EventBus.level_completed.connect(func(_id: StringName) -> void: play(&"level_complete"))


func _on_pickup(kind: StringName, _amount: int) -> void:
	if String(kind).begins_with("weapon:"):
		play(&"pickup_weapon")
	elif kind == &"cure":
		play(&"pickup_health")
	else:
		play(&"pickup_item")


## Every button in every menu: a tick when focus moves, a confirm when pressed.
func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var b: BaseButton = node
		b.focus_entered.connect(func() -> void: play(&"ui_move"))
		b.pressed.connect(func() -> void: play(&"ui_confirm"))


# --- Internals -----------------------------------------------------------------------------------

func _start(sfx: StringName) -> AudioStream:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - float(_last_played.get(sfx, -1.0)) < repeat_guard:
		return null
	_last_played[sfx] = now
	return _stream(sfx)


func _stream(sfx: StringName) -> AudioStream:
	if not _streams.has(sfx):
		var path: String = SFX_DIR + String(sfx) + ".wav"
		_streams[sfx] = load(path) if ResourceLoader.exists(path) else null
		if _streams[sfx] == null:
			push_warning("AudioManager: missing sound %s" % path)
	return _streams[sfx]


## The sound as a seamless loop (a looping copy, made once).
func looping_stream(sfx: StringName) -> AudioStream:
	if not _loop_streams.has(sfx):
		var s: AudioStream = _stream(sfx)
		if s is AudioStreamWAV:
			var w: AudioStreamWAV = (s as AudioStreamWAV).duplicate()
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(round(w.get_length() * w.mix_rate))
			s = w
		_loop_streams[sfx] = s
	return _loop_streams[sfx]


func _pitch_for(sfx: StringName, offset: float) -> float:
	var spread: float = 0.0 if STEADY.has(sfx) or String(sfx).begins_with("ui_") else pitch_spread
	return maxf(0.1, 1.0 + offset + randf_range(-spread, spread))


func _switch_ambience(sfx: StringName) -> void:
	_ambience_name = sfx
	# Fade the current loop out on the spare player, start the new one on the main player.
	var old: AudioStreamPlayer = _ambience
	_ambience = _ambience_old
	_ambience_old = old
	var out := create_tween()
	out.tween_property(_ambience_old, "volume_db", -60.0, ambience_fade)
	out.tween_callback(_ambience_old.stop)
	if sfx == &"":
		return
	_ambience.stream = looping_stream(sfx)
	_ambience.volume_db = -60.0
	_ambience.play()
	create_tween().tween_property(_ambience, "volume_db", ambience_volume_db, ambience_fade)


func _make_ambience_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = BUS_AMBIENCE
	p.volume_db = -60.0
	add_child(p)
	return p


func _make_buses() -> void:
	for bus_name in [BUS_MUSIC, BUS_SFX, BUS_UI, BUS_AMBIENCE]:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var i: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, &"Master")
