class_name PlanningChallenge
extends RefCounted

var initial_position := Vector2.ZERO
var initial_velocity := Vector2.ZERO
var braking_acceleration := Vector2.ZERO
var stopping_time := 0.0
var stopping_distance := 0.0
var stopping_point := Vector2.ZERO

func configure(route: PackedVector2Array, route_fraction: float, start_speed: float) -> bool:
	if route.size() < 2 or start_speed <= 0.0:
		return false
	var total := 0.0
	for i in range(1, route.size()):
		total += route[i - 1].distance_to(route[i])
	if total <= 0.0:
		return false
	var target := total * clampf(route_fraction, 0.0, 1.0)
	var traveled := 0.0
	var tangent := Vector2.ZERO
	for i in range(1, route.size()):
		var segment := route[i] - route[i - 1]
		var length := segment.length()
		if length <= 0.000001:
			continue
		if traveled + length >= target or i == route.size() - 1:
			initial_position = route[i - 1] + segment * clampf((target - traveled) / length, 0.0, 1.0)
			tangent = segment / length
			break
		traveled += length
	initial_velocity = tangent * start_speed
	braking_acceleration = -tangent * CarPhysics.BRAKE_DECEL
	stopping_time = start_speed / CarPhysics.BRAKE_DECEL
	stopping_distance = start_speed * start_speed / (2.0 * CarPhysics.BRAKE_DECEL)
	stopping_point = initial_position + initial_velocity * stopping_time + 0.5 * braking_acceleration * stopping_time * stopping_time
	return true

func error_to(guess: Vector2) -> float:
	return guess.distance_to(stopping_point)
