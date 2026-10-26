class_name PlanningPanel
extends CutPanel

signal prediction_submitted(point: Vector2)
signal drive_requested
signal back_requested

var scenario: Label
var x_input: SpinBox
var y_input: SpinBox
var result_label: Label
var drive_button: Button

func _ready() -> void:
	super._ready()
	position = Vector2(16, 16)
	custom_minimum_size = Vector2(310, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	var heading := Label.new()
	heading.text = "VECTOR RACE · PLANEACIÓN"
	column.add_child(heading)
	scenario = Label.new()
	scenario.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(scenario)
	var instruction := Label.new()
	instruction.text = "Predice el punto donde se detendrá:\np = p₀ + v₀·t + ½a·t²"
	column.add_child(instruction)
	var row := HBoxContainer.new()
	column.add_child(row)
	var x_label := Label.new()
	x_label.text = "x"
	row.add_child(x_label)
	x_input = SpinBox.new()
	x_input.min_value = -100.0
	x_input.max_value = 100.0
	x_input.step = 0.01
	x_input.custom_minimum_size.x = 105
	row.add_child(x_input)
	var y_label := Label.new()
	y_label.text = "y"
	row.add_child(y_label)
	y_input = SpinBox.new()
	y_input.min_value = -100.0
	y_input.max_value = 100.0
	y_input.step = 0.01
	y_input.custom_minimum_size.x = 105
	row.add_child(y_input)
	var check_button := Button.new()
	check_button.text = "Comprobar predicción"
	check_button.pressed.connect(_submit)
	column.add_child(check_button)
	result_label = Label.new()
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_label.custom_minimum_size.y = 64
	column.add_child(result_label)
	var legend := Label.new()
	legend.text = "Cian: inicio · Rosa: predicción · Verde: resultado"
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(legend)
	drive_button = Button.new()
	drive_button.text = "Conducir con mi plan"
	drive_button.pressed.connect(func() -> void: drive_requested.emit())
	column.add_child(drive_button)
	var back_button := Button.new()
	back_button.text = "Volver al editor (Esc)"
	back_button.pressed.connect(func() -> void: back_requested.emit())
	column.add_child(back_button)

func present(challenge: PlanningChallenge) -> void:
	scenario.text = "Desde p₀ = (%.2f, %.2f) celdas\nv₀ = (%.2f, %.2f) celdas/s\na = (%.2f, %.2f) celdas/s²\nMantén S hasta detenerte." % [
		challenge.initial_position.x, challenge.initial_position.y,
		challenge.initial_velocity.x, challenge.initial_velocity.y,
		challenge.braking_acceleration.x, challenge.braking_acceleration.y
	]
	x_input.value = challenge.initial_position.x
	y_input.value = challenge.initial_position.y
	result_label.text = "Introduce las coordenadas antes de ver la solución."
	drive_button.disabled = true

func show_result(challenge: PlanningChallenge, guess: Vector2) -> void:
	result_label.text = "Tu punto: (%.2f, %.2f)\nParada real: (%.2f, %.2f)\nError: %.2f celdas · d = %.2f" % [
		guess.x, guess.y, challenge.stopping_point.x, challenge.stopping_point.y,
		challenge.error_to(guess), challenge.stopping_distance
	]
	drive_button.disabled = false
	result_label.pivot_offset = result_label.size * 0.5
	result_label.scale = Vector2(1.1, 1.1)
	create_tween().tween_property(result_label, "scale", Vector2.ONE, UITheme.BOUNCE_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _submit() -> void:
	prediction_submitted.emit(Vector2(x_input.value, y_input.value))
