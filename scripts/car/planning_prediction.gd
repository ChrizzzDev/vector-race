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
	var outside_time := 0.0
	for block in plan.blocks:
		while car.plan_tick < int(block.end_tick):
			car.step_plan()
			var previous_progress := attempt.progress
			var road_distance := road.distance_to_road(car.physics.position)
			attempt.observe(car.physics, car.physics.is_braking, plan.dt, road_distance)
			var outside := road.distance_for_road_rule(car.physics.position) > TrackPieceData.ROAD_HALF_WIDTH + TrackRoadLimits.MARGIN
			outside_time = outside_time + plan.dt if outside else 0.0
			while next_checkpoint < checkpoints.size():
				var checkpoint: Dictionary = checkpoints[next_checkpoint]
				if previous_progress >= checkpoint.progress or attempt.progress < checkpoint.progress or road_distance > TrackPieceData.ROAD_HALF_WIDTH:
					break
				attempt.time_limit += (checkpoint.data as CheckpointData).bonus_seconds
				next_checkpoint += 1
			var ended := attempt.finished or outside_time >= TrackRoadLimits.COYOTE_SECONDS
			var boundary := car.plan_tick == int(block.end_tick)
			if car.plan_tick % SAMPLE_TICKS == 0 or ended or boundary or (outside and offroad_index < 0):
				samples.append(car.physics.position)
				times.append(float(car.plan_tick) * plan.dt)
				headings.append(car.physics.heading)
				velocities.append(car.physics.velocity)
				accelerations.append(car.physics.acceleration)
				turning.append(not is_zero_approx(float(block.angular_speed)))
				if outside and offroad_index < 0:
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
		"awards": attempt.medals(),
		"finished": attempt.finished,
		"elapsed": attempt.elapsed,
	}
	car.free()
	return result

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
