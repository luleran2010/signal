extends Node2D
## Effects drawn for the Kiln Warlord (child "FX"): the laser sight while he aims, dust running
## along the floor from a landing, and the ring of his roar. Reads the boss's state; no logic of its own.

const LASER := Color(0.82, 0.27, 0.18, 0.75)
const LASER_LOCKED := Color(0.94, 0.33, 0.2, 1.0)
const DUST := Color("958d82")
const ROAR := Color(0.82, 0.27, 0.18, 0.4)

var _time: float = 0.0

@onready var boss: CharacterBody2D = get_parent() as CharacterBody2D


func _process(delta: float) -> void:
	_time += delta


func _draw() -> void:
	var mode: int = boss.get("mode")
	var t: float = boss.timer_left()
	if mode == boss.Mode.AIM:
		var from: Vector2 = boss.muzzle() - boss.global_position
		var to: Vector2 = from + boss.aim_dir() * 260.0
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters2D.create(boss.global_position + from, boss.global_position + to, 1))
		if not hit.is_empty():
			to = hit["position"] - boss.global_position
		draw_line(from, to, LASER_LOCKED if t <= boss.lock_time else LASER, 1.0)
	elif boss.is_shocking() or (mode == boss.Mode.LAND and t > boss.land_time - 0.3):
		var k: float = 1.0 - clampf(t / boss.land_time, 0.0, 1.0)
		for side in [-1.0, 1.0]:
			for i in 5:
				var x: float = side * (8.0 + k * boss.shock_reach * 2.5 + float(i) * 6.0)
				if absf(x) <= boss.shock_reach:
					draw_rect(Rect2(x, -3.0 - float(i % 2) * 2.0, 3.0, 3.0), DUST)
	elif mode == boss.Mode.ROAR:
		var r: float = 20.0 + fmod(_time * 60.0, 20.0)
		draw_arc(Vector2(0.0, -32.0), r, 0.0, TAU, 20, ROAR, 1.0)
