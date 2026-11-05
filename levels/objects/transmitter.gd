@tool
extends "res://levels/objects/interactable.gd"
## The relay transmitter at the top of Relay 7. Dead until the boss named in `wake_on_boss` falls;
## then its lights come on and E keys it: the message goes out, the game is marked complete and the
## ending plays. Position = the foot of the cabinet.

const STEEL := [Color("1e2630"), Color("2f3d4a"), Color("4a5d6b"), Color("7a8f9a")]
const LIT := Color("c8f05a")
const RED := Color("d1452e")
const AMBER := Color("e8b96e")
const ENDING := "res://ui/ending/ending.tscn"

@export var wake_on_boss: StringName = &"kiln_warlord"
@export var level_id: StringName = &"level_10"
@export var reply_document: StringName = &"doc_l10_reply"
## Seconds of "transmitting" before the ending starts.
@export var send_time: float = 2.5

var awake: bool = false
var sent: bool = false
var _time: float = 0.0


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	enabled = wake_on_boss == &""
	awake = enabled
	EventBus.boss_defeated.connect(func(id: StringName) -> void:
		if id == wake_on_boss:
			awake = true
			enabled = true
			queue_redraw())
	interacted.connect(func(_a: StringName) -> void: send())


func send() -> void:
	if sent or not awake:
		return
	sent = true
	enabled = false
	var player: Node = get_tree().get_first_node_in_group("player")
	if player:
		player.lock_controls()
		player.sync_to_game_state()
	EventBus.toast.emit(tr("TOAST_TRANSMITTING"))
	AudioManager.play(&"transmitter_signal")
	GameState.game_completed = true
	GameState.complete_level(level_id, &"")
	GameState.add_intel(reply_document)
	SaveManager.save_game()
	await get_tree().create_timer(send_time).timeout
	if is_inside_tree():
		SceneLoader.change_to(ENDING)


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	if awake:
		queue_redraw()


func _draw() -> void:
	# Cabinet with dials, and a dish on a short mast pointing north (right).
	draw_rect(Rect2(-12.0, -26.0, 24.0, 26.0), STEEL[1])
	draw_rect(Rect2(-12.0, -26.0, 24.0, 1.0), STEEL[3])
	draw_rect(Rect2(-12.0, -26.0, 1.0, 26.0), STEEL[2])
	draw_rect(Rect2(-9.0, -22.0, 8.0, 6.0), STEEL[0])
	draw_rect(Rect2(-6.0, -21.0, 1.0, 4.0), AMBER if awake else STEEL[2])
	for i in 4:
		var on: bool = awake and (sent or int(_time * 4.0 + float(i)) % 4 != 0)
		draw_rect(Rect2(2.0 + float(i) * 2.0, -21.0, 1.0, 1.0), LIT if on else Color("3a1214"))
	draw_rect(Rect2(-9.0, -12.0, 18.0, 1.0), STEEL[2])
	draw_rect(Rect2(-9.0, -8.0, 18.0, 1.0), STEEL[2])
	draw_rect(Rect2(6.0, -48.0, 2.0, 22.0), STEEL[2])
	draw_rect(Rect2(8.0, -56.0, 3.0, 14.0), STEEL[3])
	draw_rect(Rect2(11.0, -54.0, 2.0, 10.0), STEEL[2])
	var tip: Color = (LIT if sent else RED) if awake and int(_time * 2.0) % 2 == 0 else STEEL[0]
	draw_rect(Rect2(6.0, -51.0, 2.0, 2.0), tip)
	super()  # the prompt
