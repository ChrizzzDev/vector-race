class_name PlanningPanel
extends CutPanel

signal prediction_submitted(point: Vector2)
signal drive_requested
signal back_requested
signal blocks_changed(blocks: Array[Dictionary])
signal teacher_mode_changed(enabled: bool)
signal auto_brake_requested

const ControlKind := PlanningPlan.ControlKind

var scenario: Label
var result_label: Label
var drive_button: Button
var blocks_list: VBoxContainer
var teacher_notes: Label
var blocks: Array[Dictionary] = []
var teacher_mode := false
var touch_layout := false
var controls_column: VBoxContainer
var body: VBoxContainer
var toggle_button: Button
var collapsed := false
var panel_view_size := Vector2.ZERO

func _ready() -> void:
	super._ready()
	position = Vector2(16, 16)
	controls_column = VBoxContainer.new()
	controls_column.add_theme_constant_override("separation", 8)
	add_child(controls_column)
	toggle_button = Button.new()
	toggle_button.pressed.connect(_toggle_panel)
	UITheme.accent_button(toggle_button, UITheme.LILAC)
	controls_column.add_child(toggle_button)
	body = VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	controls_column.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	body.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	scenario = Label.new()
	scenario.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(scenario)
	result_label = Label.new()
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_label.custom_minimum_size.y = 54
	column.add_child(result_label)
	var timeline_title := Label.new()
	timeline_title.text = "LÍNEA DE TIEMPO"
	timeline_title.add_theme_font_override("font", UITheme.DISPLAY_FONT)
	timeline_title.add_theme_font_size_override("font_size", 18)
	timeline_title.add_theme_color_override("font_color", UITheme.GOLD)
	column.add_child(timeline_title)
	var add_row := GridContainer.new()
	add_row.columns = 2
	add_row.add_theme_constant_override("h_separation", 5)
	add_row.add_theme_constant_override("v_separation", 5)
	column.add_child(add_row)
	for entry in [["+ Acelerar", ControlKind.ACCELERATE], ["+ Frenar", ControlKind.BRAKE], ["+ Mantener", ControlKind.HOLD], ["+ Girar", ControlKind.TURN]]:
		var add_button := Button.new()
		add_button.text = entry[0]
		add_button.pressed.connect(_add_block.bind(entry[1]))
		add_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_row.add_child(add_button)
	var auto_brake_button := Button.new()
	auto_brake_button.text = "Auto-frenar"
	UITheme.accent_button(auto_brake_button, UITheme.GOLD)
	auto_brake_button.pressed.connect(func() -> void: auto_brake_requested.emit())
	column.add_child(auto_brake_button)
	var teacher_button := CheckButton.new()
	teacher_button.text = "Modo profesor"
	teacher_button.toggled.connect(func(enabled: bool) -> void:
		teacher_mode = enabled
		teacher_notes.visible = enabled
		teacher_mode_changed.emit(enabled)
	)
	column.add_child(teacher_button)
	teacher_notes = Label.new()
	teacher_notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	teacher_notes.add_theme_color_override("font_color", UITheme.GOLD)
	teacher_notes.visible = false
	column.add_child(teacher_notes)
	blocks_list = VBoxContainer.new()
	blocks_list.add_theme_constant_override("separation", 5)
	column.add_child(blocks_list)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	body.add_child(footer)
	var back_button := Button.new()
	back_button.text = "Volver (Esc)"
	back_button.pressed.connect(func() -> void: back_requested.emit())
	footer.add_child(back_button)
	drive_button = Button.new()
	drive_button.text = "Conducir con mi plan"
	UITheme.accent_button(drive_button, UITheme.LIME)
	drive_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drive_button.pressed.connect(func() -> void: drive_requested.emit())
	footer.add_child(drive_button)
	fit_viewport(get_viewport().get_visible_rect().size)

func fit_viewport(viewport_size: Vector2) -> void:
	panel_view_size = viewport_size
	body.visible = not collapsed
	toggle_button.text = "Plan de carrera  ▸" if collapsed else "Plan de carrera  ▾"
	toggle_button.tooltip_text = "Expandir plan" if collapsed else "Colapsar plan"
	var available_width := floorf(viewport_size.x * 0.30)
	size = Vector2(minf(available_width, 172.0) if collapsed else available_width, 0.0 if collapsed else viewport_size.y - 32.0)

func _toggle_panel() -> void:
	collapsed = not collapsed
	fit_viewport(panel_view_size)

func set_touch_layout(enabled: bool) -> void:
	if enabled == touch_layout:
		return
	touch_layout = enabled
	_resize_inputs(controls_column)

func _resize_inputs(parent: Node) -> void:
	for child in parent.get_children():
		if child is BaseButton or child is SpinBox:
			child.custom_minimum_size.y = 44.0 if touch_layout else 0.0
		_resize_inputs(child)

func present(challenge: PlanningChallenge) -> void:
	collapsed = false
	fit_viewport(panel_view_size)
	scenario.text = "Desde p₀ = (%.2f, %.2f) · v₀ = (%.2f, %.2f) celdas/s" % [
		challenge.initial_position.x, challenge.initial_position.y,
		challenge.initial_velocity.x, challenge.initial_velocity.y
	]
	blocks = [
		{"kind": ControlKind.ACCELERATE, "acceleration": CarPhysics.DRIVE_ACCEL, "duration": 0.5},
		{"kind": ControlKind.BRAKE, "acceleration": CarPhysics.BRAKE_DECEL, "duration": 0.5},
		{"kind": ControlKind.HOLD, "acceleration": 0.0, "duration": 0.5},
	]
	result_label.text = "Edita los bloques para ver la predicción."
	teacher_notes.text = "Auto-frenar mostrará aquí el cálculo paso a paso."
	_rebuild_blocks()
	_emit_blocks()

func show_result(challenge: PlanningChallenge, guess: Vector2) -> void:
	result_label.text = "Tu punto: (%.2f, %.2f) · Parada: (%.2f, %.2f) · Error: %.2f celdas" % [
		guess.x, guess.y, challenge.stopping_point.x, challenge.stopping_point.y,
		challenge.error_to(guess)
	]

func show_prediction_status(result: Dictionary) -> void:
	var awards: Dictionary = result.awards
	var lines := PackedStringArray()
	var displayed_seconds := floorf(float(result.elapsed) * 100.0) / 100.0
	if result.finished:
		lines.append("Llega a meta en %.2f s." % displayed_seconds)
	elif result.fell:
		lines.append("No llega a meta: cae fuera de pista.")
	else:
		lines.append("No llega a meta al terminar el plan (%.2f s)." % displayed_seconds)
	if result.offroad_index >= 0:
		var point: Vector2 = result.exit_point
		lines.append("Sale en t = %.2f s, en (%.2f, %.2f). Hasta %.2f celdas del borde." % [result.exit_time, point.x, point.y, result.outside_distance])
	else:
		lines.append("Permanece dentro de la pista.")
	lines.append("%s Tiempo   %s Pista\n%s Frenada   %s Velocidad" % [
		_mark(awards.time), _mark(awards.road), _mark(awards.brake), _mark(awards.speed)
	])
	if not awards.brake and result.brake_gap > 0.0 and result.brake_gap <= 0.5:
		lines.append("Frenaste a %.2f celdas de la zona." % result.brake_gap)
	if not result.finished and not result.fell and result.remaining_to_finish > 0.0 and result.remaining_to_finish <= 0.5:
		lines.append("Quedan %.2f celdas hasta la meta." % result.remaining_to_finish)
	if result.finished and not awards.time and result.time_gap <= 0.5:
		lines.append("Tiempo excedido por %.2f s." % result.time_gap)
	if result.finished and not awards.speed and result.speed_gap <= 0.5:
		lines.append("A %.2f celdas/s de la velocidad válida." % result.speed_gap)
	if result.truncated:
		lines.append("El plan se limita a %.0f s." % PlanningPlan.MAX_SECONDS)
	result_label.text = "\n".join(lines)

func _mark(earned: bool) -> String:
	return "✓" if earned else "✗"

func apply_auto_brake(speed: float, braking: float, target_distance: float, coast_time: float) -> void:
	var stopping_distance := speed * speed / (2.0 * braking)
	var proposed_coast := snappedf(coast_time, 0.1)
	blocks.clear()
	if coast_time >= 0.1:
		blocks.append({"kind": ControlKind.HOLD, "acceleration": 0.0, "duration": proposed_coast})
	blocks.append({"kind": ControlKind.BRAKE, "acceleration": braking, "duration": snappedf(maxf(speed / braking, 0.1), 0.1)})
	teacher_notes.text = "1. Objetivo: centro de la zona, a %.2f celdas.\n2. v = %.2f celdas/s; a = %.2f celdas/s².\n3. d = v²/(2a) = %.2f celdas.\n4. Instante ideal %.2f s; bloque mantener %.2f s y frenar %.2f s.%s" % [
		target_distance, speed, braking, stopping_distance, coast_time, proposed_coast, float(blocks[blocks.size() - 1].duration),
		" La zona está demasiado cerca: frena ya." if stopping_distance > target_distance else ""
	]
	_rebuild_blocks()
	_emit_blocks()

func get_blocks() -> Array[Dictionary]:
	return blocks.duplicate(true)

func _add_block(kind: int) -> void:
	blocks.append({
		"kind": kind,
		"acceleration": CarPhysics.DRIVE_ACCEL if kind == ControlKind.ACCELERATE else CarPhysics.BRAKE_DECEL if kind == ControlKind.BRAKE else 0.0,
		"duration": 0.5,
		"angular_speed": 45.0 if kind == ControlKind.TURN else 0.0,
	})
	_rebuild_blocks()
	_emit_blocks()

func _rebuild_blocks() -> void:
	for child in blocks_list.get_children():
		blocks_list.remove_child(child)
		child.queue_free()
	for index in range(blocks.size()):
		var block: Dictionary = blocks[index]
		var block_rows := VBoxContainer.new()
		block_rows.add_theme_constant_override("separation", 4)
		blocks_list.add_child(block_rows)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		block_rows.add_child(row)
		var number := Label.new()
		number.text = "%d" % (index + 1)
		number.custom_minimum_size.x = 18
		row.add_child(number)
		var kind_select := OptionButton.new()
		kind_select.add_item("Acelerar", ControlKind.ACCELERATE)
		kind_select.add_item("Frenar", ControlKind.BRAKE)
		kind_select.add_item("Mantener", ControlKind.HOLD)
		kind_select.add_item("Girar", ControlKind.TURN)
		kind_select.select(int(block.kind))
		kind_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kind_select.item_selected.connect(_set_kind.bind(index))
		row.add_child(kind_select)
		var values := HBoxContainer.new()
		values.add_theme_constant_override("separation", 4)
		block_rows.add_child(values)
		var acceleration := SpinBox.new()
		var longitudinal := int(block.kind) in [ControlKind.ACCELERATE, ControlKind.BRAKE]
		acceleration.min_value = 0.1 if longitudinal else 0.0
		acceleration.max_value = CarPhysics.DRIVE_ACCEL if int(block.kind) == ControlKind.ACCELERATE else CarPhysics.BRAKE_DECEL
		acceleration.step = 0.1
		acceleration.suffix = "celdas/s²"
		acceleration.custom_minimum_size.x = 132
		acceleration.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acceleration.value = float(block.acceleration)
		acceleration.editable = longitudinal
		acceleration.value_changed.connect(_set_acceleration.bind(index))
		values.add_child(acceleration)
		var duration := SpinBox.new()
		duration.min_value = 0.1
		duration.max_value = 20.0
		duration.step = 0.1
		duration.suffix = "s"
		duration.custom_minimum_size.x = 65
		duration.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		duration.value = float(block.duration)
		duration.value_changed.connect(_set_duration.bind(index))
		values.add_child(duration)
		for entry in [["↑", -1], ["↓", 1]]:
			var move_button := Button.new()
			move_button.text = entry[0]
			move_button.disabled = index + int(entry[1]) < 0 or index + int(entry[1]) >= blocks.size()
			move_button.pressed.connect(_move_block.bind(index, int(entry[1])))
			row.add_child(move_button)
		var delete_button := Button.new()
		delete_button.text = "×"
		delete_button.tooltip_text = "Borrar bloque"
		delete_button.pressed.connect(_delete_block.bind(index))
		row.add_child(delete_button)
		_add_turn_inputs(block_rows, index)
	if touch_layout:
		_resize_inputs(blocks_list)

func _add_turn_inputs(block_rows: VBoxContainer, index: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	block_rows.add_child(row)
	var angular_speed := float(blocks[index].get("angular_speed", 0.0))
	var direction := OptionButton.new()
	direction.add_item("Sin giro")
	direction.add_item("Izquierda")
	direction.add_item("Derecha")
	direction.select(1 if angular_speed < 0.0 else 2 if angular_speed > 0.0 else 0)
	direction.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(direction)
	var rate := SpinBox.new()
	rate.min_value = 1.0
	rate.max_value = floorf(rad_to_deg(CarPhysics.MAX_YAW_RATE))
	rate.step = 1.0
	rate.value = absf(angular_speed) if angular_speed != 0.0 else 45.0
	rate.editable = direction.selected != 0
	rate.custom_minimum_size.x = 96
	rate.suffix = "°/s"
	row.add_child(rate)
	direction.item_selected.connect(func(selected: int) -> void:
		rate.editable = selected != 0
		_set_turn_rate(index, selected, rate.value)
	)
	rate.value_changed.connect(func(value: float) -> void:
		_set_turn_rate(index, direction.selected, value)
	)

func _set_turn_rate(index: int, direction: int, magnitude: float) -> void:
	blocks[index].angular_speed = magnitude * (0 if direction == 0 else -1 if direction == 1 else 1)
	_emit_blocks()

func _set_kind(selected: int, index: int) -> void:
	blocks[index].kind = selected
	if selected == ControlKind.TURN and is_zero_approx(float(blocks[index].get("angular_speed", 0.0))):
		blocks[index].angular_speed = 45.0
	blocks[index].acceleration = CarPhysics.DRIVE_ACCEL if selected == ControlKind.ACCELERATE else CarPhysics.BRAKE_DECEL if selected == ControlKind.BRAKE else 0.0
	_rebuild_blocks()
	_emit_blocks()

func _set_acceleration(value: float, index: int) -> void:
	blocks[index].acceleration = value
	_emit_blocks()

func _set_duration(value: float, index: int) -> void:
	blocks[index].duration = value
	_emit_blocks()

func _move_block(index: int, direction: int) -> void:
	var target := index + direction
	if target < 0 or target >= blocks.size():
		return
	var block := blocks[index]
	blocks[index] = blocks[target]
	blocks[target] = block
	_rebuild_blocks()
	_emit_blocks()

func _delete_block(index: int) -> void:
	blocks.remove_at(index)
	_rebuild_blocks()
	_emit_blocks()

func _emit_blocks() -> void:
	drive_button.disabled = blocks.is_empty()
	blocks_changed.emit(get_blocks())
