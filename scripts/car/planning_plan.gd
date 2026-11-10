class_name PlanningPlan
extends RefCounted

enum ControlKind { ACCELERATE, BRAKE, HOLD, TURN }

const MAX_SECONDS := 60.0

var dt := 1.0 / Engine.physics_ticks_per_second
var ticks := 0
var truncated := false
var blocks: Array[Dictionary] = []

func _init(source: Array[Dictionary]) -> void:
	var limit := roundi(MAX_SECONDS / dt)
	for block in source:
		var requested := maxi(1, roundi(float(block.duration) / dt))
		var count := mini(requested, limit - ticks)
		truncated = truncated or count < requested
		if count <= 0:
			break
		ticks += count
		blocks.append({
			"end_tick": ticks,
			"kind": int(block.kind),
			"acceleration": float(block.acceleration),
			"angular_speed": float(block.get("angular_speed", 0.0)),
		})

func block_at(tick: int) -> Dictionary:
	for block in blocks:
		if tick < block.end_tick:
			return block
	return {}

func steering_for(state: CarPhysics, degrees_per_second: float) -> float:
	# Invertimos el modelo de bicicleta para pedir un giro mediante el volante.
	# En reposo el coche no gira. En reversa, cambia el signo del volante.
	var forward_speed := state.velocity.dot(Vector2(sin(state.heading), -cos(state.heading)))
	if is_zero_approx(forward_speed):
		return 0.0
	var yaw := clampf(deg_to_rad(degrees_per_second), -CarPhysics.MAX_YAW_RATE, CarPhysics.MAX_YAW_RATE)
	var angle := atan(yaw * CarPhysics.WHEELBASE / forward_speed)
	return clampf(angle / CarPhysics.MAX_STEER_ANGLE, -1.0, 1.0)
