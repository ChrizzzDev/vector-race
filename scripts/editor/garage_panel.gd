class_name GaragePanel
extends ColorRect

signal vehicle_selected(index: int)
signal closed

var selection := 0
var title: Label
var counter: Label
var confirm: Button
var preview_root: Node3D
var model: Node3D

func _ready() -> void:
	color = Color(0.10, 0.04, 0.24, 0.78)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := CutPanel.new()
	center.add_child(panel)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(15, UITheme.PAPER))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	column.add_child(UITheme.badge("GARAJE", UITheme.GOLD, 33))
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UITheme.make_inset_style())
	column.add_child(frame)
	var preview := Control.new()
	preview.custom_minimum_size = Vector2(500, 228)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(preview)
	var grid := TextureRect.new()
	grid.texture = preload("res://assets/ui/garage-grid.svg")
	grid.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_child(grid)
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stage := SubViewportContainer.new()
	stage.stretch = true
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_preview(stage)
	var preview_badge := UITheme.badge("SELECCIÓN DE CARRO", UITheme.PAPER, 15)
	preview_badge.position = Vector2(8, 8)
	preview.add_child(preview_badge)
	counter = _label("", 18, UITheme.PAPER)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	counter.add_theme_color_override("font_outline_color", UITheme.OUTLINE)
	counter.add_theme_constant_override("outline_size", 8)
	preview.add_child(counter)
	counter.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	counter.offset_top = 8
	counter.offset_right = -12
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	var previous := _add_button(row, "◀", _cycle.bind(-1))
	previous.tooltip_text = "Carro anterior (←)"
	UITheme.accent_button(previous, UITheme.BLUE)
	title = _label("", 32, UITheme.OUTLINE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var next := _add_button(row, "▶", _cycle.bind(1))
	next.tooltip_text = "Carro siguiente (→)"
	UITheme.accent_button(next, UITheme.BLUE)
	var note := Label.new()
	note.text = "Todos los carros comparten la misma física."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_color_override("font_color", Color("544366"))
	column.add_child(note)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	column.add_child(actions)
	_add_button(actions, "Volver", _close)
	confirm = _add_button(actions, "Usar este carro", _confirm)
	confirm.tooltip_text = "Confirmar carro (Enter)"
	UITheme.accent_button(confirm, UITheme.LIME)
	confirm.add_theme_font_size_override("font_size", 22)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hide()

func present(index: int) -> void:
	selection = index
	_refresh_model()
	show()
	confirm.grab_focus()

func handle_input(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel"):
		_close()
	elif event.is_action_pressed("ui_left"):
		_cycle(-1)
	elif event.is_action_pressed("ui_right"):
		_cycle(1)
	else:
		return false
	return true

func _process(delta: float) -> void:
	if visible and model != null:
		preview_root.rotation.y += delta * 0.45

func _build_preview(container: SubViewportContainer) -> void:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	container.add_child(viewport)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("fff0dd")
	environment.environment.ambient_light_energy = 0.65
	viewport.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52, -25, 0)
	light.light_energy = 1.3
	viewport.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.22
	viewport.add_child(camera)
	camera.position = Vector3(2.9, 2.25, 3.6)
	camera.look_at(Vector3(0.0, 0.36, 0.0))
	camera.make_current()
	var pedestal := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 1.15
	cylinder.bottom_radius = 1.20
	cylinder.height = 0.16
	cylinder.radial_segments = 32
	pedestal.mesh = cylinder
	pedestal.position.y = -0.09
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("54369b")
	material.roughness = 0.9
	pedestal.material_override = material
	viewport.add_child(pedestal)
	preview_root = Node3D.new()
	viewport.add_child(preview_root)

func _refresh_model() -> void:
	if model != null:
		preview_root.remove_child(model)
		model.queue_free()
	model = CarCatalog.instantiate(selection)
	if model != null:
		model.scale = Vector3.ONE * CarCatalog.race_scale(selection) * 2.1
		preview_root.add_child(model)
	preview_root.rotation.y = -0.3
	title.text = CarCatalog.NAMES[selection]
	counter.text = "%02d / %02d" % [selection + 1, CarCatalog.IDS.size()]
	confirm.disabled = model == null

func _cycle(step: int) -> void:
	selection = posmod(selection + step, CarCatalog.IDS.size())
	_refresh_model()

func _confirm() -> void:
	vehicle_selected.emit(selection)
	_close()

func _close() -> void:
	hide()
	closed.emit()

func _add_button(parent: Control, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(76, 44)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _label(caption: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UITheme.DISPLAY_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	return label
