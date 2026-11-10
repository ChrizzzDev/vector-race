extends SceneTree

func _initialize() -> void:
	var editor := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(editor)
	call_deferred("_check", editor)

func _check(editor: Node) -> void:
	editor.call("_load_track", "res://tracks/01_facil.tres")
	editor.call("_select_tool", TrackEditorTools.CHECKPOINT)
	editor.call("_place_checkpoint", Vector2i(5, 6))
	editor.call("_start_drive")
	assert(editor.get("race_mode"))
	editor.set("best_splits", {"5,6": 0.0})
	var race_checkpoints: Array[Dictionary] = editor.get("race_checkpoints")
	assert(race_checkpoints.size() == 1)
	var car := editor.get("race_car") as VectorCar
	car.physics.position = race_checkpoints[0].point
	car.physics.velocity = Vector2(1.2, -0.4)
	car.physics.acceleration = Vector2(0.8, -0.3)
	car.physics.lateral_speed = 0.4
	car.physics.heading = 0.2
	var attempt := editor.get("attempt") as RaceAttempt
	attempt.elapsed = 2.0
	editor.call("_on_car_advanced", car.physics, false)
	assert(editor.get("next_checkpoint_index") == 1)
	assert(is_equal_approx(attempt.time_limit, 15.0))
	editor.call("_restart_attempt")
	assert(editor.get("practice_mode"))
	assert(car.physics.position.is_equal_approx(race_checkpoints[0].point))
	assert(car.physics.velocity == Vector2.ZERO)
	assert(car.physics.acceleration == Vector2.ZERO)
	assert(is_zero_approx(car.physics.lateral_speed))
	assert(is_equal_approx(car.physics.heading, 0.2))
	var practice_attempt := editor.get("attempt") as RaceAttempt
	practice_attempt.finished = true
	var panel := editor.get("vector_panel") as VectorPanel
	panel.show_attempt(practice_attempt)
	for lit in panel.medal_lit:
		assert(not lit)
	editor.call("_restart_attempt", true)
	assert(not editor.get("practice_mode"))
	assert(editor.get("last_checkpoint_snapshot").is_empty())
	editor.call("_exit_drive")
	await create_timer(1.1, true, false, true).timeout
	editor.queue_free()
	await process_frame
	print("OK: bono, reaparición de práctica y medallas desactivadas")
	quit(0)
