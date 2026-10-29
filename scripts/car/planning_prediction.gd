class_name PlanningPrediction
extends RefCounted

const PHYSICS_DT := 1.0 / 60.0
const SAMPLE_TICKS := 6
const MAX_SECONDS := 60.0

var zones: Array[Dictionary] = []

func simulate(track: TrackData, route: PackedVector2Array, challenge: PlanningChallenge, blocks: Array[Dictionary]) -> Dictionary:
	zones.clear()
	for zone in track.surface_zones:
		var host := _piece_at_cell(track, zone.cell)
		if host != null:
			zones.append({"data": zone, "point": zone.anchor(host)})
	var car := VectorCar.new()
	car.surface_query = Callable(self, "_surface_at")
	var direction := challenge.initial_velocity.normalized()
	car.physics.reset(challenge.initial_position, atan2(direction.x, -direction.y))
	car.physics.velocity = challenge.initial_velocity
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
	var offroad_index := -1
	var tick := 0
	for block in blocks:
		var kind := int(block.kind)
		var amount := float(block.acceleration)
		var duration := float(block.duration)
		var block_ticks := maxi(1, roundi(duration / PHYSICS_DT))
		for _step_index in range(block_ticks):
			if float(tick) * PHYSICS_DT >= MAX_SECONDS or attempt.finished:
				break
			var throttle := clampf(amount / CarPhysics.DRIVE_ACCEL, 0.0, 1.0) if kind == PlanningPanel.ControlKind.ACCELERATE else 0.0
			var braking := kind == PlanningPanel.ControlKind.BRAKE
			var strength := clampf(amount / CarPhysics.BRAKE_DECEL, 0.0, 1.0)
			car._update_surface_effect(PHYSICS_DT)
			car.physics.step(PHYSICS_DT, throttle, braking, 0.0, false, strength)
			var previous_progress := attempt.progress
			var road_distance := road.distance_to_road(car.physics.position)
			attempt.observe(car.physics, braking, PHYSICS_DT, road_distance)
			while next_checkpoint < checkpoints.size():
				var checkpoint: Dictionary = checkpoints[next_checkpoint]
				if previous_progress >= checkpoint.progress or attempt.progress < checkpoint.progress or road_distance > TrackPieceData.ROAD_HALF_WIDTH:
					break
				attempt.time_limit += (checkpoint.data as CheckpointData).bonus_seconds
				next_checkpoint += 1
			tick += 1
			if tick % SAMPLE_TICKS == 0 or attempt.finished:
				samples.append(car.physics.position)
				times.append(float(tick) * PHYSICS_DT)
				headings.append(car.physics.heading)
				velocities.append(car.physics.velocity)
				accelerations.append(car.physics.acceleration)
				if offroad_index < 0 and road.distance_for_road_rule(car.physics.position) > TrackPieceData.ROAD_HALF_WIDTH + TrackRoadLimits.MARGIN:
					offroad_index = samples.size() - 1
		if samples[samples.size() - 1] != car.physics.position:
			samples.append(car.physics.position)
			times.append(float(tick) * PHYSICS_DT)
			headings.append(car.physics.heading)
			velocities.append(car.physics.velocity)
			accelerations.append(car.physics.acceleration)
		changes.append({"index": samples.size() - 1, "time": float(tick) * PHYSICS_DT, "velocity": car.physics.velocity, "acceleration": car.physics.acceleration})
		if attempt.finished or float(tick) * PHYSICS_DT >= MAX_SECONDS:
			break
	var result := {
		"samples": samples,
		"times": times,
		"headings": headings,
		"velocities": velocities,
		"accelerations": accelerations,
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
