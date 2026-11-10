class_name VectorPanel
extends CutPanel

signal exit_requested
signal restart_requested
signal restart_from_start_requested

var timer_label: Label
var medal_icons: Array[Label] = []
var medal_lit := [false, false, false, false]
var teacher_panel: PanelContainer
var teacher_scroll: ScrollContainer
var race_column: VBoxContainer
var teacher_index: int
var position_value: Label
var velocity_value: Label
var acceleration_value: Label
var motion_value: Label
var braking_value: Label
var surface_value: Label
var effects_value: Label
var medal_sound: AudioStreamPlayer
var medal_combo := 0
var bonus_label: Label
var split_label: Label
var practice_label: Label
var practice_mode := false
var teacher_button: Button
var restart_button: Button
var start_button: Button
var exit_button: Button

func _ready() -> void:
	super._ready()
	position = Vector2(16, 16)
	custom_minimum_size = Vector2(335, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	race_column = column
	column.add_child(UITheme.badge("EN CARRERA", UITheme.GOLD, 25))
	practice_label = Label.new()
	practice_label.text = "PRÁCTICA · sin medallas · reinicia desde salida"
	practice_label.add_theme_color_override("font_color", UITheme.MAGENTA)
	practice_label.add_theme_font_size_override("font_size", 12)
	practice_label.visible = false
	column.add_child(practice_label)
	timer_label = Label.new()
	timer_label.text = "00:00.00"
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.add_theme_font_override("font", UITheme.DISPLAY_FONT)
	timer_label.add_theme_stylebox_override("normal", UITheme.make_inset_style())
	timer_label.add_theme_color_override("font_outline_color", UITheme.OUTLINE)
	timer_label.add_theme_constant_override("outline_size", 8)
	timer_label.add_theme_font_size_override("font_size", UITheme.TIMER_FONT_SIZE)
	timer_label.add_theme_color_override("font_color", UITheme.GOLD)
	column.add_child(timer_label)
	bonus_label = Label.new()
	bonus_label.visible = false
	bonus_label.add_theme_color_override("font_color", UITheme.CYAN)
	bonus_label.add_theme_font_size_override("font_size", 20)
	column.add_child(bonus_label)
	split_label = Label.new()
	split_label.visible = false
	split_label.add_theme_font_size_override("font_size", 17)
	column.add_child(split_label)
	var medals_grid := GridContainer.new()
	medals_grid.columns = 2
	medals_grid.add_theme_constant_override("h_separation", 5)
	medals_grid.add_theme_constant_override("v_separation", 4)
	column.add_child(medals_grid)
	for title in ["◆ TIEMPO", "◆ PISTA", "◆ FRENADA", "◆ VELOCIDAD"]:
		var icon := Label.new()
		icon.text = title
		icon.custom_minimum_size = Vector2(145, 24)
		icon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon.add_theme_font_override("font", UITheme.DISPLAY_FONT)
		_style_medal(icon, false)
		medals_grid.add_child(icon)
		icon.resized.connect(func() -> void: icon.pivot_offset = icon.size * 0.5)
		medal_icons.append(icon)
	medal_sound = AudioStreamPlayer.new()
	var chime := AudioStreamWAV.new()
	chime.format = AudioStreamWAV.FORMAT_16_BITS
	chime.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(2200 * 2)
	for i in range(2200):
		var t := float(i) / 22050.0
		var envelope := pow(1.0 - float(i) / 2200.0, 2.0)
		data.encode_s16(i * 2, int(sin(TAU * 880.0 * t) * envelope * 6500.0))
	chime.data = data
	medal_sound.stream = chime
	add_child(medal_sound)
	teacher_button = Button.new()
	teacher_button.text = "Modo profesor (Tab)"
	teacher_button.focus_mode = Control.FOCUS_NONE
	teacher_button.pressed.connect(toggle_teacher)
	column.add_child(teacher_button)
	_build_teacher(column)
	restart_button = Button.new()
	restart_button.text = "Reiniciar intento (R)"
	restart_button.focus_mode = Control.FOCUS_NONE
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	var restart_row := HBoxContainer.new()
	restart_row.add_theme_constant_override("separation", 5)
	column.add_child(restart_row)
	restart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restart_row.add_child(restart_button)
	start_button = Button.new()
	start_button.text = "Desde la salida"
	start_button.tooltip_text = "Reiniciar desde la salida (Mayús + R)"
	start_button.focus_mode = Control.FOCUS_NONE
	start_button.pressed.connect(func() -> void: restart_from_start_requested.emit())
	restart_row.add_child(start_button)
	exit_button = Button.new()
	exit_button.text = "Volver al editor (Esc)"
	UITheme.accent_button(exit_button, UITheme.CORAL)
	exit_button.focus_mode = Control.FOCUS_NONE
	exit_button.pressed.connect(func() -> void: exit_requested.emit())
	column.add_child(exit_button)
	show_state(CarPhysics.new())

func _build_teacher(column: VBoxContainer) -> void:
	teacher_panel = PanelContainer.new()
	teacher_panel.hide()
	teacher_panel.add_theme_stylebox_override("panel", UITheme.make_inset_style())
	column.add_child(teacher_panel)
	teacher_index = teacher_panel.get_index()
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	teacher_panel.add_child(content)
	content.add_child(UITheme.badge("VECTORES", UITheme.LILAC, 17))
	teacher_scroll = ScrollContainer.new()
	teacher_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	teacher_scroll.custom_minimum_size.y = 222.0
	content.add_child(teacher_scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 4)
	teacher_scroll.add_child(rows)
	position_value = _vector_row(rows, "p", "Posición · celdas", UITheme.GOLD)
	velocity_value = _vector_row(rows, "v", "Velocidad · celdas/s", UITheme.BLUE)
	acceleration_value = _vector_row(rows, "a", "Aceleración · celdas/s²", UITheme.LILAC)
	motion_value = _teacher_label(rows, 13, UITheme.INK)
	braking_value = _teacher_label(rows, 13, UITheme.GOLD)
	surface_value = _teacher_label(rows, 13, UITheme.INK)
	effects_value = _teacher_label(rows, 13, UITheme.muted_color())

func _vector_row(rows: VBoxContainer, symbol: String, caption: String, tint: Color) -> Label:
	var plate := PanelContainer.new()
	var style := UITheme.make_inset_style()
	style.content_margin_top = 2.0
	style.content_margin_bottom = 4.0
	style.content_margin_left = 5.0
	plate.add_theme_stylebox_override("panel", style)
	rows.add_child(plate)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	plate.add_child(row)
	var badge := UITheme.badge(symbol, tint, 19)
	badge.custom_minimum_size.x = 38.0
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var values := VBoxContainer.new()
	values.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	values.add_theme_constant_override("separation", 0)
	row.add_child(values)
	var heading := _teacher_label(values, 12, tint)
	heading.text = caption
	return _teacher_label(values, 15, UITheme.INK)

func _teacher_label(parent: VBoxContainer, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label

func set_touch_layout(touch: bool) -> void:
	if touch and teacher_panel.get_parent() == race_column:
		teacher_panel.top_level = true
		teacher_panel.reparent(self, false)
		reset_size.call_deferred()
	elif not touch and teacher_panel.get_parent() == self:
		teacher_panel.reparent(race_column, false)
		teacher_panel.top_level = false
		race_column.move_child(teacher_panel, teacher_index)
		reset_size.call_deferred()
	if touch:
		var viewport_width := get_viewport().get_visible_rect().size.x
		teacher_panel.position = Vector2(viewport_width - 326.0, 211.0)
		teacher_panel.size = Vector2(310.0, 0.0)
	teacher_scroll.custom_minimum_size.y = 202.0 if touch else 222.0
	teacher_button.text = "Modo profesor" if touch else "Modo profesor (Tab)"
	restart_button.text = "Reiniciar" if touch else "Reiniciar (R)"
	exit_button.text = "Volver al editor" if touch else "Volver al editor (Esc)"
	for button in [teacher_button, restart_button, start_button, exit_button]:
		button.custom_minimum_size.y = 44.0 if touch else 0.0

func toggle_teacher() -> void:
	teacher_panel.visible = not teacher_panel.visible
	reset_size.call_deferred()

func set_practice(enabled: bool) -> void:
	practice_mode = enabled
	practice_label.visible = enabled

func clear_feedback() -> void:
	set_practice(false)
	for label in [bonus_label, split_label]:
		label.visible = false
		label.text = ""

func show_checkpoint_bonus(seconds: float) -> void:
	bonus_label.text = "+%.1f s" % seconds
	bonus_label.visible = true
	bonus_label.modulate.a = 1.0
	bonus_label.scale = Vector2.ONE * 1.25
	create_tween().tween_property(bonus_label, "scale", Vector2.ONE, UITheme.BOUNCE_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(bonus_label, "modulate:a", 0.0, 0.65).set_delay(0.55)
	timer_label.scale = Vector2.ONE * 1.18
	create_tween().tween_property(timer_label, "scale", Vector2.ONE, UITheme.BOUNCE_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func show_checkpoint_split(value: String, better: bool) -> void:
	split_label.text = value
	split_label.add_theme_color_override("font_color", UITheme.success_color() if better else UITheme.error_color())
	split_label.visible = true
	split_label.modulate.a = 1.0
	split_label.scale = Vector2.ONE * 1.28
	create_tween().tween_property(split_label, "scale", Vector2.ONE, UITheme.BOUNCE_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(split_label, "modulate:a", 0.0, 0.85).set_delay(0.65)

func show_state(state: CarPhysics) -> void:
	var slip_text := "derrape" if state.handbrake_skid else "agarre insuficiente" if state.is_skidding else "con agarre"
	var drive_text := "pausa antes de reversa" if state.reverse_pause_remaining > 0.0 else "reversa" if state.reverse_engaged else "frenando" if state.is_braking else "avance"
	var stopping_distance := state.stopping_distance()
	var stopping_text := "∞ (el pad supera el freno)" if is_inf(stopping_distance) else "%.2f celdas" % stopping_distance
	position_value.text = _components(state.position)
	velocity_value.text = "%s  ·  |v| %.2f" % [_components(state.velocity), state.velocity.length()]
	acceleration_value.text = "%s  ·  |a| %.2f" % [_components(state.acceleration), state.acceleration.length()]
	motion_value.text = "Estado: %s · %s" % [drive_text, slip_text]
	braking_value.text = "Distancia de frenado ≈ %s" % stopping_text
	surface_value.text = "Zona: %s  ·  Agarre ×%.2f  ·  Freno ×%.2f" % [
		state.surface_name, state.surface_lateral_factor, state.surface_brake_factor
	]
	var pad_active := not state.surface_pad_acceleration.is_zero_approx()
	var sand_active := not state.surface_sand_acceleration.is_zero_approx()
	effects_value.visible = pad_active or sand_active
	if effects_value.visible:
		effects_value.text = "a_pad = %s  ·  a_arena = %s celdas/s²" % [
			_components(state.surface_pad_acceleration), _components(state.surface_sand_acceleration)
		]

func _components(vector: Vector2) -> String:
	return "(%.2f, %.2f)" % [vector.x, vector.y]

func show_attempt(attempt: RaceAttempt) -> void:
	var minutes := int(attempt.elapsed) / 60
	var seconds := int(attempt.elapsed) % 60
	var centiseconds := int(floorf(attempt.elapsed * 100.0)) % 100
	timer_label.text = "%02d:%02d.%02d" % [minutes, seconds, centiseconds]
	medal_icons[0].tooltip_text = "Termina en %.1f s" % attempt.time_limit
	medal_icons[1].tooltip_text = "No salgas de la pista"
	medal_icons[2].tooltip_text = "Frena entre %.0f y %.0f %% del trayecto" % [100.0 * attempt.zone_start / maxf(attempt.route_length, 0.001), 100.0 * attempt.zone_end / maxf(attempt.route_length, 0.001)]
	medal_icons[3].tooltip_text = "Llega a %.2f ± %.2f celdas/s" % [attempt.target_speed, attempt.speed_tolerance]
	if attempt.finished and not practice_mode:
		var awards := attempt.medals()
		_set_medal(0, awards.time)
		_set_medal(1, awards.road)
		_set_medal(2, awards.brake)
		_set_medal(3, awards.speed)
	else:
		medal_combo = 0
		for i in range(4):
			_set_medal(i, false)

func _set_medal(index: int, lit: bool) -> void:
	if medal_lit[index] == lit:
		return
	medal_lit[index] = lit
	var icon := medal_icons[index]
	_style_medal(icon, lit)
	if lit:
		icon.scale = Vector2.ONE * 1.28
		create_tween().tween_property(icon, "scale", Vector2.ONE, UITheme.BOUNCE_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		medal_combo += 1
		_play_medal_chime(medal_combo)
		for i in range(10):
			var spark := ColorRect.new()
			spark.color = UITheme.GOLD if i % 3 == 0 else UITheme.CYAN if i % 3 == 1 else UITheme.MAGENTA
			spark.size = Vector2(4, 4)
			spark.position = icon.size * 0.5
			spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon.add_child(spark)
			var angle := TAU * float(i) / 10.0
			var target := spark.position + Vector2(cos(angle), sin(angle)) * randf_range(20.0, 42.0)
			var tween := create_tween().set_parallel(true)
			tween.tween_property(spark, "position", target, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tween.tween_property(spark, "modulate:a", 0.0, 0.42)
			tween.chain().tween_callback(spark.queue_free)
	else:
		icon.scale = Vector2.ONE

func _style_medal(icon: Label, lit: bool) -> void:
	var chip := UITheme.button_plate(UITheme.GOLD if lit else UITheme.BACKGROUND)
	chip.set_corner_radius_all(9)
	chip.border_width_bottom = 4
	chip.content_margin_top = 3.0
	chip.content_margin_bottom = 5.0
	icon.add_theme_stylebox_override("normal", chip)
	icon.add_theme_color_override("font_color", UITheme.OUTLINE if lit else UITheme.muted_color())

func _play_medal_chime(combo: int) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = medal_sound.stream
	player.pitch_scale = 0.95 + float(combo) * 0.16
	add_child(player)
	get_tree().create_timer(0.055 * float(combo - 1), true, false, true).timeout.connect(func() -> void:
		if is_instance_valid(player):
			player.play()
			player.finished.connect(player.queue_free)
	)
