extends SceneTree

func _initialize() -> void:
	var limits := TrackRoadLimits.new()
	var preset := load("res://tracks/primer_tramo.tres") as TrackData
	limits.configure(preset)
	var path_point := preset.pieces[0].curve().get_point_position(0)
	if limits.distance_to_road(path_point) > 0.001:
		_fail("La distancia a la trayectoria no es cero en la propia curva")
		return
	var attempt := RaceAttempt.new()
	attempt.configure(PackedVector2Array([Vector2.ZERO, Vector2(0, -10)]), 0.2, 0.4, 5.0, 2.0, 0.2)
	var state := CarPhysics.new()
	state.position = Vector2(1, -3)
	attempt.observe(state, false, 0.08, 1.0)
	if not attempt.stayed_on_road:
		_fail("El coche perdió antes del tiempo de gracia")
		return
	attempt.observe(state, false, 0.08, 1.0)
	if attempt.stayed_on_road:
		_fail("El coche no perdió tras salir de pista")
		return
	var scene := load("res://scenes/main.tscn") as PackedScene
	var editor := scene.instantiate()
	root.add_child(editor)
	call_deferred("_check_scene", editor)

func _check_scene(editor: Node) -> void:
	editor.call("_load_track", "res://tracks/primer_tramo.tres")
	editor.call("_start_drive")
	var car := editor.get("race_car") as VectorCar
	car.physics.position = Vector2(30, 30)
	for i in range(10):
		editor.call("_on_car_advanced", car.physics, false)
	if not editor.get("falling") or car.active or not editor.get("fall_label").visible:
		_fail("La salida de pista no activó la caída visual")
		return
	await create_timer(0.78, true, false, true).timeout
	if editor.get("falling") or not car.active or Engine.time_scale != 1.0:
		_fail("El intento no se reinició automáticamente")
		return
	print("OK: distancia a Curve2D, tiempo de gracia, caída y reintento")
	quit(0)

func _fail(message: String) -> void:
	Engine.time_scale = 1.0
	printerr("FALLO: ", message)
	quit(1)
