class_name RaceAttempt
extends RefCounted

# Un intento guarda muestras por tick fijo. Sirven para el fantasma siguiente.
const ROAD_HALF_WIDTH := TrackPieceData.ROAD_HALF_WIDTH

var route := PackedVector2Array()
var route_length := 0.0
var zone_start := 0.0
var zone_end := 0.0
var time_limit := 0.0
var target_speed := 0.0
var speed_tolerance := 0.0

var elapsed := 0.0
var stayed_on_road := true
var braked_in_zone := false
var finished := false
var finish_speed := 0.0
var progress := 0.0
var distance_to_road := 0.0
var outside_time := 0.0
var positions := PackedVector2Array()
var headings := PackedFloat32Array()

func configure(points: PackedVector2Array, start_fraction: float, end_fraction: float, seconds: float, speed: float, tolerance: float) -> void:
	route = points
	route_length = 0.0
	for i in range(1, route.size()):
		route_length += route[i - 1].distance_to(route[i])
	zone_start = route_length * clampf(start_fraction, 0.0, 1.0)
	zone_end = route_length * clampf(end_fraction, 0.0, 1.0)
	time_limit = maxf(seconds, 0.0)
	target_speed = maxf(speed, 0.0)
	speed_tolerance = maxf(tolerance, 0.0)
	elapsed = 0.0
	stayed_on_road = true
	braked_in_zone = false
	finished = false
	finish_speed = 0.0
	progress = 0.0
	distance_to_road = 0.0
	outside_time = 0.0
	positions.clear()
	headings.clear()

func record_start(state: CarPhysics) -> void:
	positions.append(state.position)
	headings.append(state.heading)

func observe(state: CarPhysics, braking: bool, dt: float, road_distance: float = -1.0) -> void:
	if finished or route.size() < 2:
		return
	elapsed += dt
	positions.append(state.position)
	headings.append(state.heading)
	var old_progress := progress
	var nearest := _nearest_point(state.position)
	progress = nearest.x
	distance_to_road = road_distance if road_distance >= 0.0 else nearest.y
	if distance_to_road > ROAD_HALF_WIDTH + TrackRoadLimits.MARGIN:
		outside_time += dt
	else:
		outside_time = 0.0
	if outside_time >= TrackRoadLimits.COYOTE_SECONDS:
		stayed_on_road = false
	if braking and state.velocity.length() > 0.4 and progress >= zone_start and progress <= zone_end and distance_to_road <= ROAD_HALF_WIDTH:
		braked_in_zone = true
	# La meta se cruza desde el tramo final, no por acercarse desde otra zona.
	var finish_line := maxf(route_length - 0.08, 0.0)
	if old_progress < finish_line and progress >= finish_line and distance_to_road <= ROAD_HALF_WIDTH and progress >= route_length * 0.9:
		finished = true
		finish_speed = state.velocity.length()

func medals() -> Dictionary:
	return {
		"time": finished and elapsed <= time_limit,
		"road": finished and stayed_on_road,
		"brake": finished and braked_in_zone,
		"speed": finished and absf(finish_speed - target_speed) <= speed_tolerance,
	}

func _nearest_point(point: Vector2) -> Vector2:
	var best_distance := INF
	var best_progress := 0.0
	var distance_along := 0.0
	for i in range(1, route.size()):
		var a := route[i - 1]
		var b := route[i]
		var segment := b - a
		var length_squared := segment.length_squared()
		if length_squared < 0.000001:
			continue
		var fraction := clampf((point - a).dot(segment) / length_squared, 0.0, 1.0)
		var projected := a + segment * fraction
		var distance := point.distance_to(projected)
		var segment_length := sqrt(length_squared)
		if distance < best_distance:
			best_distance = distance
			best_progress = distance_along + segment_length * fraction
		distance_along += segment_length
	return Vector2(best_progress, best_distance)
