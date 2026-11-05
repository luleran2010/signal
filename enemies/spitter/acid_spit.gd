extends "res://components/hitbox.gd"
## A glob of acid flying in an arc. Adds radiation on hit; splashes into a short puddle on the ground.

const PUDDLE_SCENE: PackedScene = preload("res://enemies/spitter/acid_puddle.tscn")
const COL_DARK := Color("3f6b1c")
const COL_MID := Color("7fb52a")
const COL_HOT := Color("c8f05a")

@export var fall_gravity: float = 400.0
@export var lifetime: float = 3.0

var velocity: Vector2 = Vector2.ZERO
var _age: float = 0.0


func _ready() -> void:
	super()
	destroy_on_hit = true
	max_hits = 1


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	velocity.y += fall_gravity * delta
	var from: Vector2 = global_position
	var to: Vector2 = from + velocity * delta
	var query := PhysicsRayQueryParameters2D.create(from, to, 1 | 128)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position = to
		queue_redraw()
		return
	# Only splash on floors (one-way platforms count from above).
	if hit["normal"].y < -0.5:
		var puddle: Node2D = PUDDLE_SCENE.instantiate()
		puddle.global_position = hit["position"]
		get_parent().add_child.call_deferred(puddle)
	queue_free()


func _draw() -> void:
	var tail: Vector2 = (-velocity.normalized() * 3.0).round()
	draw_rect(Rect2(tail - Vector2(1, 1), Vector2(2, 2)), COL_DARK)
	draw_rect(Rect2(-2.0, -2.0, 4.0, 4.0), COL_MID)
	draw_rect(Rect2(-1.0, -2.0, 2.0, 1.0), COL_HOT)
