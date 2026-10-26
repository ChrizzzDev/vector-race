extends SceneTree

# Ejecutar con: Godot --headless --path . --script res://scripts/car/phase3_smoke.gd
func _initialize() -> void:
	var route := PackedVector2Array([Vector2.ZERO, Vector2(0, -10)])
	var attempt := RaceAttempt.new()
	attempt.configure(route, 0.3, 0.6, 4.0, 2.0, 0.2)
	var state := CarPhysics.new()
	state.reset(Vector2.ZERO, 0.0)
	attempt.record_start(state)
	state.position = Vector2(0, -4)
	state.velocity = Vector2(0, -2)
	attempt.observe(state, true, 0.5)
	if not attempt.braked_in_zone or not attempt.stayed_on_road:
		_fail("No se detectó el frenado dentro de la zona")
		return
	state.position = Vector2(1, -5)
	attempt.observe(state, false, 0.5)
	if attempt.stayed_on_road:
		_fail("No se detectó la salida de pista")
		return
	state.position = Vector2(0, -10)
	attempt.observe(state, false, 0.5)
	var awards := attempt.medals()
	if not attempt.finished or not awards.time or awards.road or not awards.brake or not awards.speed:
		_fail("Las medallas no coinciden con el intento")
		return
	if attempt.positions.size() != 4 or attempt.headings.size() != 4:
		_fail("El registro del fantasma perdió muestras")
		return
	var preset := load("res://tracks/primer_tramo.tres") as TrackData
	var copy := preset.duplicate_track()
	if copy.medal_time_limit != preset.medal_time_limit or copy.target_finish_speed != preset.target_finish_speed:
		_fail("La copia del recurso perdió objetivos de medallas")
		return
	var scene := load("res://scenes/main.tscn") as PackedScene
	var editor := scene.instantiate()
	root.add_child(editor)
	call_deferred("_check_scene", editor)

func _check_scene(editor: Node) -> void:
	editor.call("_load_track", "res://tracks/primer_tramo.tres")
	var zone := editor.get("zone_view") as BrakeZoneView
	if zone == null or not zone.visible:
		_fail("La zona de frenado no es visible")
		return
	editor.call("_start_drive")
	var car := editor.get("race_car") as VectorCar
	var state := car.physics
	state.step(1.0 / 60.0, 1.0, false, 0.0, false)
	editor.call("_on_car_advanced", state, false)
	editor.call("_restart_attempt")
	var ghost := editor.get("ghost_car") as GhostCar
	if not ghost.visible or ghost.positions.size() != 2 or not car.active:
		_fail("El reinicio no reprodujo el intento anterior")
		return
	editor.call("_exit_drive")
	if ghost.visible or car.active:
		_fail("La salida del modo de carrera no detuvo los coches")
		return
	print("OK: medallas, zona, llegada, reinicio y fantasma")
	quit(0)

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
