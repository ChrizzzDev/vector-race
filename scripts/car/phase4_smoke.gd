extends SceneTree

# Ejecutar con: Godot --headless --path . --script res://scripts/car/phase4_smoke.gd
func _initialize() -> void:
	var components := PlanningTrajectoryView.turn_components(Vector2(3, 0), Vector2(-2, 4))
	if components.tangent + components.normal != Vector2(-2, 4) or not is_equal_approx(components.radius, 2.25):
		_fail("La descomposición de aceleración o el radio son incorrectos")
		return
	var track := load("res://tracks/primer_tramo.tres") as TrackData
	var route: PackedVector2Array = TrackValidator.validate(track).points
	var challenge := PlanningChallenge.new()
	if not challenge.configure(route, track.brake_zone_start, track.planning_speed):
		_fail("No se pudo construir el ejercicio")
		return
	var expected_distance := track.planning_speed * track.planning_speed / (2.0 * CarPhysics.BRAKE_DECEL)
	if absf(challenge.stopping_distance - expected_distance) > 0.0001 or challenge.error_to(challenge.stopping_point) > 0.0001:
		_fail("El cálculo de la parada no coincide con d = v²/(2a)")
		return
	var physics := CarPhysics.new()
	var direction := challenge.initial_velocity.normalized()
	physics.reset(challenge.initial_position, atan2(direction.x, -direction.y))
	physics.velocity = challenge.initial_velocity
	for i in range(240):
		physics.step(1.0 / 60.0, 0.0, true, 0.0, false)
		if physics.velocity == Vector2.ZERO:
			break
	if physics.velocity != Vector2.ZERO or physics.position.distance_to(challenge.stopping_point) > 0.001:
		_fail("La predicción y la física del coche no se detienen en el mismo punto")
		return
	var scene := load("res://scenes/main.tscn") as PackedScene
	var editor := scene.instantiate()
	root.add_child(editor)
	call_deferred("_check_scene", editor)

func _check_scene(editor: Node) -> void:
	editor.call("_load_track", "res://tracks/primer_tramo.tres")
	editor.call("_start_planning")
	var panel := editor.get("planning_panel") as PlanningPanel
	var markers := editor.get("planning_markers") as PlanningMarkers
	if not editor.get("planning_mode") or not panel.visible or not markers.initial_marker.visible:
		_fail("No se abrió el modo de planeación")
		return
	var challenge := editor.get("planning_challenge") as PlanningChallenge
	editor.call("_on_prediction_submitted", challenge.initial_position)
	if panel.drive_button.disabled or not markers.guess_marker.visible or not markers.answer_marker.visible:
		_fail("La respuesta no reveló las marcas ni habilitó la carrera")
		return
	var controls: Array[Dictionary] = [
		{"kind": PlanningPlan.ControlKind.ACCELERATE, "acceleration": 2.0, "duration": 0.3, "angular_speed": -45.0},
		{"kind": PlanningPlan.ControlKind.BRAKE, "acceleration": 2.0, "duration": 0.3, "angular_speed": 30.0},
		{"kind": PlanningPlan.ControlKind.TURN, "acceleration": 0.0, "duration": 0.2, "angular_speed": 45.0},
	]
	editor.call("_on_plan_blocks_changed", controls)
	var prediction: Dictionary = editor.get("predicted_result")
	if is_equal_approx(float(prediction.headings[0]), float(prediction.headings[1])):
		_fail("El bloque de giro no cambia el rumbo")
		return
	editor.call("_drive_from_plan")
	if not editor.get("race_mode") or not markers.visible:
		_fail("La carrera no conservó las marcas del plan")
		return
	var live := editor.get("race_car") as VectorCar
	for i in range(prediction.tick_positions.size() - 1):
		live._physics_process(1.0 / 60.0)
		if live.physics.position != prediction.tick_positions[i + 1]:
			_fail("La predicción y la carrera difieren en el tick %d" % (i + 1))
			return
	var trajectory := editor.get("planning_trajectory") as PlanningTrajectoryView
	var comparison := editor.get("prediction_error_label") as Label
	if not comparison.visible or trajectory.real_line.mesh == null or trajectory.maximum_error(prediction) != 0.0:
		_fail("La comparación no muestra un error máximo de cero para ticks idénticos")
		return
	var live_attempt := editor.get("attempt") as RaceAttempt
	if live_attempt.positions != prediction.tick_positions or live_attempt.medals() != prediction.awards:
		_fail("El fin del intento o las medallas difieren de la predicción")
		return
	editor.call("_exit_drive")
	if markers.visible or editor.get("race_mode"):
		_fail("Las marcas no se limpiaron al volver al editor")
		return
	await create_timer(0.8, true, false, true).timeout
	_check_checkpoint_and_surface(editor)

func _check_checkpoint_and_surface(editor: Node) -> void:
	editor.call("_load_track", "res://tracks/primer_tramo.tres")
	var track := editor.get("track") as TrackData
	var cell := Vector2i(3, 5)
	track.checkpoints.append(CheckpointData.new(cell, 0.4))
	track.surface_zones.append(SurfaceZoneData.new(SurfaceZoneData.Kind.BOOST, cell))
	editor.call("_refresh_views")
	editor.call("_start_planning")
	var blocks: Array[Dictionary] = [{"kind": PlanningPlan.ControlKind.HOLD, "acceleration": 0.0, "duration": 1.5}]
	editor.call("_on_plan_blocks_changed", blocks)
	var prediction: Dictionary = editor.get("predicted_result")
	editor.call("_drive_from_plan")
	var car := editor.get("race_car") as VectorCar
	var boosted := false
	for i in range(prediction.tick_positions.size() - 1):
		car._physics_process(0.001)
		boosted = boosted or not car.physics.surface_pad_acceleration.is_zero_approx()
		if car.physics.position != prediction.tick_positions[i + 1]:
			_fail("Una superficie o el tiempo visual alteró el plan en el tick %d" % (i + 1))
			return
	var attempt := editor.get("attempt") as RaceAttempt
	if not boosted or editor.get("next_checkpoint_index") != 1 or not attempt.finished or attempt.medals() != prediction.awards:
		_fail("El plan con impulso y checkpoint no conserva el resultado real")
		return
	editor.call("_exit_drive")
	await create_timer(1.1, true, false, true).timeout
	editor.queue_free()
	await process_frame
	print("OK: giro, vectores y paridad exacta con impulso, checkpoint y medallas")
	quit(0)

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
