class_name PlanningPrediction
extends RefCounted

const SAMPLE_TICKS := 6

var zones: Array[Dictionary] = []

func simulate(track: TrackData, route: PackedVector2Array, challenge: PlanningChallenge, plan: PlanningPlan) -> Dictionary:
	zones.clear()
	for zone in track.surface_zones:
		var host := _piece_at_cell(track, zone.cell)
		if host != null:
			zones.append({"data": zone, "point": zone.anchor(host)})
	var car := VectorCar.new()
	car.surface_query = Callable(self, "_surface_at")
	car.start_plan(plan, challenge)
	var road := TrackRoadLimits.new()
	road.configure(track)
	var attempt := RaceAttempt.new()
	attempt.configure(route, track.brake_zone_start, track.brake_zone_end, track.medal_time_limit, track.target_finish_speed, track.finish_speed_tolerance)
	attempt.record_start(car.physics)
	var validation := TrackValidator.validate(track)
	var checkpoints: Array[Dictionary] = validation.checkpoints if validation.ok else []
	var next_checkpoint := 0
	var samples := PackedVector2Array([car.physics.position])
	var times := PackedFloat32Array([0.0])
	var headings := PackedFloat32Array([car.physics.heading])
	var velocities: Array[Vector2] = [car.physics.velocity]
	var accelerations: Array[Vector2] = [car.physics.acceleration]
	var changes: Array[Dictionary] = []
	var turning: Array[bool] = [false]
	var offroad_index := -1
	var exit_point := Vector2.ZERO
	var exit_time := 0.0
	var outside_distance := 0.0
	var outside_time := 0.0
	var closest_brake_gap := INF
	for block in plan.blocks:
		while car.plan_tick < int(block.end_tick):
			var previous_position := car.physics.position
			car.step_plan()
			var previous_progress := attempt.progress
			var road_distance := road.distance_to_road(car.physics.position)
			attempt.observe(car.physics, car.physics.is_braking, plan.dt, road_distance)
			if car.physics.is_braking and car.physics.velocity.length() > 0.4 and road_distance <= TrackPieceData.ROAD_HALF_WIDTH:
				var gap := maxf(attempt.zone_start - attempt.progress, attempt.progress - attempt.zone_end)
				closest_brake_gap = minf(closest_brake_gap, maxf(gap, 0.0))
			var outside := road.distance_for_road_rule(car.physics.position) > TrackPieceData.ROAD_HALF_WIDTH + TrackRoadLimits.MARGIN
			outside_time = outside_time + plan.dt if outside else 0.0
			while next_checkpoint < checkpoints.size():
				var checkpoint: Dictionary = checkpoints[next_checkpoint]
				if previous_progress >= checkpoint.progress or attempt.progress < checkpoint.progress or road_distance > TrackPieceData.ROAD_HALF_WIDTH:
					break
				attempt.time_limit += (checkpoint.data as CheckpointData).bonus_seconds
				next_checkpoint += 1
			var clearance := road.clearance_to_road(car.physics.position)
			outside_distance = maxf(outside_distance, clearance)
			var first_exit := clearance > 0.0 and offroad_index < 0
			if first_exit:
				var fraction := _edge_fraction(road, previous_position, car.physics.position)
				exit_point = previous_position.lerp(car.physics.position, fraction)
				exit_time = (float(car.plan_tick - 1) + fraction) * plan.dt
			var ended := attempt.finished or outside_time >= TrackRoadLimits.COYOTE_SECONDS
			var boundary := car.plan_tick == int(block.end_tick)
			if car.plan_tick % SAMPLE_TICKS == 0 or ended or boundary or first_exit:
				samples.append(car.physics.position)
				times.append(float(car.plan_tick) * plan.dt)
				headings.append(car.physics.heading)
				velocities.append(car.physics.velocity)
				accelerations.append(car.physics.acceleration)
				turning.append(not is_zero_approx(float(block.angular_speed)))
				if first_exit:
					offroad_index = samples.size() - 1
			if ended:
				break
		changes.append({"index": samples.size() - 1, "time": float(car.plan_tick) * plan.dt, "velocity": car.physics.velocity, "acceleration": car.physics.acceleration})
		if attempt.finished or outside_time >= TrackRoadLimits.COYOTE_SECONDS:
			break
	var result := {
		"samples": samples,
		"tick_positions": attempt.positions,
		"times": times,
		"headings": headings,
		"velocities": velocities,
		"accelerations": accelerations,
		"turning": turning,
		"changes": changes,
		"offroad_index": offroad_index,
		"exit_point": exit_point,
		"exit_time": exit_time,
		"outside_distance": outside_distance,
		"awards": attempt.medals(),
		"finished": attempt.finished,
		"elapsed": attempt.elapsed,
		"fell": outside_time >= TrackRoadLimits.COYOTE_SECONDS,
		"brake_gap": closest_brake_gap,
		"remaining_to_finish": maxf(attempt.route_length - attempt.progress, 0.0),
		"time_gap": maxf(attempt.elapsed - attempt.time_limit, 0.0),
		"speed_gap": maxf(absf(attempt.finish_speed - attempt.target_speed) - attempt.speed_tolerance, 0.0),
		"truncated": plan.truncated,
	}
	car.free()
	return result

func _edge_fraction(road: TrackRoadLimits, inside: Vector2, outside: Vector2) -> float:
	var lower := 0.0
	var upper := 1.0
	for _i in range(10):
		var middle := (lower + upper) * 0.5
		if road.clearance_to_road(inside.lerp(outside, middle)) > 0.0:
			upper = middle
		else:
			lower = middle
	return (lower + upper) * 0.5

func _surface_at(point: Vector2) -> SurfaceZoneData:
	var nearest: SurfaceZoneData
	var nearest_distance := INF
	for entry in zones:
		var data: SurfaceZoneData = entry.data
		var distance := point.distance_squared_to(entry.point)
		if distance <= data.radius * data.radius and distance < nearest_distance:
			nearest = data
			nearest_distance = distance
	return nearest

func _piece_at_cell(track: TrackData, cell: Vector2i) -> TrackPieceData:
	for piece in track.pieces:
		var size := piece.footprint_size()
		if cell.x >= piece.cell.x and cell.y >= piece.cell.y and cell.x < piece.cell.x + size.x and cell.y < piece.cell.y + size.y:
			return piece
	return null
