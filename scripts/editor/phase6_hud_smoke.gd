extends SceneTree

func _initialize() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	var editor := scene.instantiate()
	root.add_child(editor)
	call_deferred("_check", editor)

func _check(editor: Node) -> void:
	editor.call("_load_track", "res://tracks/primer_tramo.tres")
	editor.call("_start_drive")
	var gauges := editor.get("hud_gauges") as HudGauges
	var panel := editor.get("vector_panel") as VectorPanel
	if not gauges.visible or gauges.get_parent() == panel:
		_fail("El velocímetro no flota fuera del panel")
		return
	(editor.get("race_car") as VectorCar).active = false
	var state := CarPhysics.new()
	state.velocity = Vector2(CarPhysics.MAX_SPEED, 0)
	state.acceleration = Vector2(CarPhysics.TIRE_GRIP, 0)
	state.set_surface_effect(0.45, 0.55, 0.0, Vector2(3.0, 0.0), "Aceite/hielo + pad")
	gauges.show_state(state)
	panel.show_state(state)
	if not panel.surface_value.text.contains("Zona: Aceite/hielo + pad") or not panel.effects_value.text.contains("a_pad = (3.00, 0.00)"):
		_fail("El modo profesor no muestra el efecto de superficie")
		return
	await create_timer(0.05).timeout
	if gauges.target_speed != 1.0 or gauges.target_acceleration != 1.0 or gauges.shown_speed <= 0.0:
		_fail("Los indicadores no responden al coche")
		return
	panel.toggle_teacher()
	if not panel.teacher_panel.visible:
		_fail("El modo profesor no abre")
		return
	editor.call("_exit_drive")
	await create_timer(0.3).timeout
	if gauges.visible:
		_fail("El velocímetro siguió visible en el editor")
		return
	print("OK: HUD flotante, aguja suavizada y panel profesor")
	quit(0)

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
