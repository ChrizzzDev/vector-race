class_name VectorPanel
extends CutPanel

signal exit_requested
signal restart_requested

var timer_label: Label
var gauges: HudGauges
var challenge: Label
var medal_icons: Array[Label] = []
var medal_lit := [false, false, false, false]
var teacher_panel: PanelContainer
var telemetry: Label

func _ready() -> void:
	super._ready()
	position = Vector2(16, 16)
	custom_minimum_size = Vector2(335, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	var heading := Label.new()
	heading.text = "VECTOR RACE · CARRERA"
	heading.add_theme_color_override("font_color", UITheme.CYAN)
	column.add_child(heading)
	timer_label = Label.new()
	timer_label.text = "00:00.00"
	timer_label.add_theme_font_override("font", UITheme.numeric_font())
	timer_label.add_theme_font_size_override("font_size", UITheme.TIMER_FONT_SIZE)
	timer_label.add_theme_color_override("font_color", UITheme.GOLD)
	column.add_child(timer_label)
	gauges = HudGauges.new()
	column.add_child(gauges)
	challenge = Label.new()
	challenge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(challenge)
	var medals_grid := GridContainer.new()
	medals_grid.columns = 2
	column.add_child(medals_grid)
	for title in ["◆ TIEMPO", "◆ PISTA", "◆ FRENADA", "◆ VELOCIDAD"]:
		var icon := Label.new()
		icon.text = title
		icon.custom_minimum_size.x = 145
		icon.add_theme_color_override("font_color", UITheme.muted_color())
		medals_grid.add_child(icon)
		icon.resized.connect(func() -> void: icon.pivot_offset = icon.size * 0.5)
		medal_icons.append(icon)
	var controls := Label.new()
	controls.text = "W acelerar · S frenar/reversa · A/D girar\nEspacio derrapar · Tab modo profesor"
	controls.add_theme_font_size_override("font_size", UITheme.SMALL_FONT_SIZE)
	column.add_child(controls)
	teacher_panel = PanelContainer.new()
	teacher_panel.visible = false
	teacher_panel.add_theme_stylebox_override("panel", UITheme.make_inset_style())
	column.add_child(teacher_panel)
	telemetry = Label.new()
	telemetry.add_theme_font_override("font", UITheme.numeric_font())
	telemetry.add_theme_font_size_override("font_size", 13)
	teacher_panel.add_child(telemetry)
	var restart_button := Button.new()
	restart_button.text = "Reiniciar intento (R)"
	restart_button.focus_mode = Control.FOCUS_NONE
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	column.add_child(restart_button)
	var exit_button := Button.new()
	exit_button.text = "Volver al editor (Esc)"
	exit_button.focus_mode = Control.FOCUS_NONE
	exit_button.pressed.connect(func() -> void: exit_requested.emit())
	column.add_child(exit_button)
	show_state(CarPhysics.new())

func toggle_teacher() -> void:
	teacher_panel.visible = not teacher_panel.visible

func show_state(state: CarPhysics) -> void:
	gauges.show_state(state)
	var slip_text := "Espacio" if state.handbrake_skid else "agarre insuficiente" if state.is_skidding else "con agarre"
	var drive_text := "pausa antes de reversa" if state.reverse_pause_remaining > 0.0 else "reversa" if state.reverse_engaged else "frenando" if state.is_braking else "avance"
	telemetry.text = "p = (%.2f, %.2f) celdas\nv = (%.2f, %.2f) celdas/s\n|v| = %.2f celdas/s\na = (%.2f, %.2f) celdas/s²\n|a| = %.2f celdas/s²\nEstado: %s · %s\nDistancia de frenado ≈ %.2f celdas" % [
		state.position.x, state.position.y,
		state.velocity.x, state.velocity.y, state.velocity.length(),
		state.acceleration.x, state.acceleration.y, state.acceleration.length(),
		drive_text, slip_text, state.stopping_distance()
	]

func show_attempt(attempt: RaceAttempt) -> void:
	var minutes := int(attempt.elapsed) / 60
	var seconds := int(attempt.elapsed) % 60
	var centiseconds := int(floorf(attempt.elapsed * 100.0)) % 100
	timer_label.text = "%02d:%02d.%02d" % [minutes, seconds, centiseconds]
	challenge.text = "Límite %.1f s · Frenada %.0f–%.0f %%\nMeta %.2f ± %.2f celdas/s" % [
		attempt.time_limit,
		100.0 * attempt.zone_start / maxf(attempt.route_length, 0.001),
		100.0 * attempt.zone_end / maxf(attempt.route_length, 0.001),
		attempt.target_speed, attempt.speed_tolerance
	]
	if attempt.finished:
		var awards := attempt.medals()
		_set_medal(0, awards.time)
		_set_medal(1, awards.road)
		_set_medal(2, awards.brake)
		_set_medal(3, awards.speed)
	else:
		for i in range(4):
			_set_medal(i, false)

func _set_medal(index: int, lit: bool) -> void:
	if medal_lit[index] == lit:
		return
	medal_lit[index] = lit
	var icon := medal_icons[index]
	icon.add_theme_color_override("font_color", UITheme.GOLD if lit else UITheme.muted_color())
	if lit:
		icon.scale = Vector2.ONE * 1.28
		create_tween().tween_property(icon, "scale", Vector2.ONE, UITheme.BOUNCE_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		icon.scale = Vector2.ONE
