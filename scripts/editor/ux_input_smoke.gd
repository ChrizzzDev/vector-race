extends SceneTree

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	root.size = Vector2i(1280, 720)
	var editor := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(editor)
	await create_timer(0.35).timeout
	editor.call("_update_camera", 1.0)
	var track := editor.get("track") as TrackData
	var camera := editor.get("camera") as Camera3D
	var cell := track.grid_origin + Vector2i(3, 2)
	var point := camera.unproject_position(Vector3(cell.x + 0.5, 0.0, cell.y + 0.5))
	_key(KEY_S)
	if not _require(editor.get("selected_kind") == TrackPieceData.Kind.S_CURVE, "S selecciona la curva en S"):
		return
	for kind in [TrackPieceData.Kind.STRAIGHT, TrackPieceData.Kind.LONG_STRAIGHT, TrackPieceData.Kind.WIDE_STRAIGHT, TrackPieceData.Kind.WIDTH_TRANSITION, TrackPieceData.Kind.STRAIGHT]:
		_key(KEY_1)
		if not _require(editor.get("selected_kind") == kind, "1 recorre las variantes de recta y vuelve al inicio"):
			return
	_key(KEY_F2)
	if not _require(editor.get("settings_panel").visible, "F2 abre ajustes"):
		return
	_key(KEY_F2)
	_key(KEY_R)
	if not _require(editor.get("selected_rotation") == 1, "R gira la pieza"):
		return
	_joy(JOY_BUTTON_BACK)
	editor.set("gamepad_position", point)
	_joy(JOY_BUTTON_A)
	if not _require(track.pieces.size() == 1, "A coloca desde el cursor de mando"):
		return
	_joy(JOY_BUTTON_RIGHT_SHOULDER)
	if not _require(editor.get("selected_kind") == TrackPieceData.Kind.CORNER, "RB pasa a la siguiente tarjeta"):
		return
	_joy(JOY_BUTTON_X)
	_joy(JOY_BUTTON_BACK)
	if not _require(track.pieces.is_empty() and not editor.get("gamepad_editing"), "X borra y View devuelve el foco"):
		return
	_key(KEY_G)
	var garage := editor.get("garage") as GaragePanel
	var first_vehicle: int = garage.selection
	_joy(JOY_BUTTON_DPAD_RIGHT)
	if not _require(garage.visible and garage.selection != first_vehicle and garage.model != null, "el garaje navega con cruceta"):
		return
	_joy(JOY_BUTTON_B)
	if not _require(not garage.visible and editor.get("vehicle_index") == first_vehicle, "B cancela la selección"):
		return
	for index in range(CarCatalog.IDS.size()):
		editor.call("_apply_vehicle", index)
		var selected := editor.get("race_car") as VectorCar
		if not _require(selected.using_imported_model and selected.wheel_spinners.size() == 4, "GLB y ruedas de " + CarCatalog.NAMES[index]):
			return
	editor.call("_load_track", "res://tracks/primer_tramo.tres")
	_key(KEY_F4)
	if not _require(editor.get("car").visible, "F4 prueba el recorrido"):
		return
	_key(KEY_F5)
	var race_car := editor.get("race_car") as VectorCar
	if not _require(race_car.active, "F5 inicia conducción desde el editor"):
		return
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.8)
	_axis(JOY_AXIS_LEFT_X, -0.6)
	await physics_frame
	await physics_frame
	if not _require(Input.get_action_strength("race_accelerate") > 0.5 and Input.get_axis("race_left", "race_right") < -0.3 and race_car.physics.velocity.length() > 0.0, "gatillo y palanca analógicos"):
		return
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.65)
	if not _require(Input.is_action_pressed("race_brake") and not Input.is_action_pressed("race_exit"), "el gatillo izquierdo frena sin salir"):
		return
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	editor.set("last_checkpoint_snapshot", {"position": Vector2.ZERO})
	_key(KEY_R, true)
	if not _require(editor.get("last_checkpoint_snapshot").is_empty(), "Mayús + R reinicia desde salida"):
		return
	_joy(JOY_BUTTON_Y)
	var hud := editor.get("vector_panel") as VectorPanel
	if not _require(hud.teacher_panel.visible, "Y alterna modo profesor"):
		return
	_joy(JOY_BUTTON_B)
	root.size = Vector2i(800, 360)
	await create_timer(0.35).timeout
	editor.call("_update_camera", 1.0)
	track = editor.get("track") as TrackData
	cell = track.grid_origin
	point = camera.unproject_position(Vector3(cell.x + 0.5, 0.0, cell.y + 0.5))
	editor.call("_select_tool", TrackPieceData.Kind.STRAIGHT)
	var pieces_before := track.pieces.size()
	_touch(0, true, point)
	_touch(0, false, point)
	if not _require(track.pieces.size() == pieces_before + 1 and editor.get("compact_picker").is_visible_in_tree(), "toque coloca una pieza y activa la barra compacta"):
		return
	var picker := editor.get("compact_picker") as OptionButton
	for index in range(picker.item_count):
		if picker.get_item_metadata(index) == TrackEditorTools.ERASE:
			picker.item_selected.emit(index)
			break
	if not _require(editor.get("selected_kind") == TrackEditorTools.ERASE, "la barra compacta selecciona Borrar"):
		return
	editor.call("_load_track", "res://tracks/primer_tramo.tres")
	_key(KEY_F5)
	var pads := editor.get("touch_drive") as TouchDrive
	_touch(0, true, pads.accelerate.position)
	_touch(1, true, pads.left.position)
	if not _require(pads.pressed(pads.accelerate) and pads.pressed(pads.left), "dos dedos independientes"):
		return
	_touch(0, false, pads.accelerate.position)
	if not _require(not pads.pressed(pads.accelerate) and pads.pressed(pads.left), "soltar un dedo conserva el otro"):
		return
	_key(KEY_ESCAPE)
	if not _require(not pads.visible and not pads.left.is_pressed(), "salir limpia controles táctiles"):
		return
	_touch(1, false, pads.left.position)
	await create_timer(0.35).timeout
	root.remove_child(editor)
	editor.queue_free()
	await process_frame
	print("OK: teclado, cursor de mando, garaje, conducción analógica y multitáctil")
	quit()

func _key(code: Key, shift: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.shift_pressed = shift
	_tap(event)

func _joy(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	_tap(event)

func _tap(event: InputEvent) -> void:
	event.pressed = true
	_dispatch(event)
	var release := event.duplicate() as InputEvent
	release.pressed = false
	_dispatch(release)

func _axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	_dispatch(event)

func _touch(index: int, down: bool, point: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = down
	event.position = root.get_final_transform() * point
	_dispatch(event)

func _dispatch(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _require(result: bool, description: String) -> bool:
	if not result:
		printerr("FALLO: ", description)
		quit(1)
	return result
