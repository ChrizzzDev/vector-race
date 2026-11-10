extends Node3D

const GARAGE_CONFIG := "user://garage.cfg"
const SAVE_DIR := "user://tracks"
const PRESET_DIR := "res://tracks"
const PIECE_NAMES := ["Recta", "Curva 90°", "Curva amplia", "Salida", "Meta", "Checkpoint", "Borrar", "Impulso", "Aceite", "Arena"]
const STRAIGHT_VARIANTS := [
	TrackPieceData.Kind.STRAIGHT, TrackPieceData.Kind.LONG_STRAIGHT,
	TrackPieceData.Kind.WIDE_STRAIGHT, TrackPieceData.Kind.WIDTH_TRANSITION,
]
const STRAIGHT_NAMES := ["Recta", "Recta larga", "Recta ancha", "Transición de ancho"]
const PIECE_BAR_ORDER := [0, 1, 2, 100, 3, 4, 5, 7, 8, 9, 6]
const PIECE_BAR_WIDTH := 1120.0
const EDITOR_MARGIN := 16.0

var track := TrackData.new()
var selected_kind := TrackPieceData.Kind.STRAIGHT
var selected_rotation := 0
var hovered_cell := Vector2i(-1, -1)
var ghost: TrackPieceView
var pieces_root: Node3D
var checkpoints_root: Node3D
var checkpoint_ghost: CheckpointView
var surfaces_root: Node3D
var surface_ghost: SurfaceZoneView
var editor_ground: MeshInstance3D
var editor_platform: MeshInstance3D
var editor_grid: MeshInstance3D
var debug_overlay: TrackDebugOverlay
var cut_marker: MeshInstance3D
var decorations: TrackDecorationView
var backdrop: MountainBackdrop
var car: PreviewCar
var race_car: VectorCar
var race_effects_root: Node3D
var ghost_car: GhostCar
var zone_view: BrakeZoneView
var planning_markers: PlanningMarkers
var vector_arrows: WorldVectorArrows
var planning_challenge: PlanningChallenge
var planning_prediction: PlanningPrediction
var planning_trajectory: PlanningTrajectoryView
var planning_route := PackedVector2Array()
var predicted_result: Dictionary = {}
var planned_run := false
var planned_duration := 0.0
var plan_comparison_shown := false
var attempt: RaceAttempt
var race_checkpoints: Array[Dictionary] = []
var race_surfaces: Array[Dictionary] = []
var pad_combo := 0
var next_checkpoint_index := 0
var best_splits := {}
var green_checkpoint_combo := 0
var checkpoint_hitstop_generation := 0
var last_checkpoint_snapshot := {}
var practice_mode := false
var r_hold_started_msec := 0
var r_held := false
var r_long_triggered := false
var road_limits := TrackRoadLimits.new()
var best_progress := 0.0
var falling := false
var fall_outside_time := 0.0
var fall_generation := 0
var fall_label: Label
var finish_label: Label
var near_miss_label: Label
var closest_brake_gap := INF
var last_brake_shake_msec := 0
var previous_positions := PackedVector2Array()
var previous_headings := PackedFloat32Array()
var race_mode := false
var planning_mode := false
var camera: Camera3D
var camera_offset := Vector3(12.0, 18.0, 14.5)
var last_shake_offset := Vector3.ZERO
var editor_zoom := 1.0
var editor_pan := Vector3.ZERO
var editor_panning := false
var touch_available := false
var touch_drive: TouchDrive
var zoom_buttons: HBoxContainer
var touch_origin := Vector2.ZERO
var touch_on_track := false
var touch_dragged := false
var gamepad_editing := false
var gamepad_cursor: Label
var gamepad_position := Vector2.ZERO
var ui_theme: Theme
var editor_panel: PanelContainer
var controls_dialog: AcceptDialog
var editor_top_row: HBoxContainer
var garage: GaragePanel
var garage_button: Button
var vehicle_index := 0
var piece_row: HBoxContainer
var compact_piece_row: HBoxContainer
var compact_picker: OptionButton
var editor_actions: VBoxContainer
var editor_actions_home := Vector2.ZERO
var settings_panel: PanelContainer
var action_buttons: Array[Button] = []
var action_blockers: Array[Control] = []
var vector_panel: VectorPanel
var hud_gauges: HudGauges
var hud_home := Vector2.ZERO
var hud_tween: Tween
var planning_panel: PlanningPanel
var status_label: Label
var name_input: LineEdit
var name_display: Label
var preset_select: OptionButton
var piece_buttons: Array[PieceCard] = []
var more_pieces_menu: MenuButton
var more_pieces_anchor: Control
var piece_separators: Array[ColorRect] = []
var bottom_bar: CutPanel
var bottom_bar_home := Vector2.ZERO
var bar_tween: Tween
var audio: AudioStreamPlayer
var invalid_audio: AudioStreamPlayer
var invalid_flash: ColorRect
var invalid_message: Label
var prediction_error_label: Label
var invalid_feedback_tween: Tween
var invalid_flash_tween: Tween
var shake_mode_select: OptionButton
var transition_overlay: ColorRect
var panel_tween: Tween
var overlay_tween: Tween

func _ready() -> void:
	touch_available = DisplayServer.is_touchscreen_available() or "--touch-ui" in OS.get_cmdline_user_args()
	_build_world()
	_build_ui()
	_clear_race_feedback()
	_build_sound()
	_refresh_presets()
	_refresh_views()
	_restore_vehicle()

func _build_world() -> void:
	backdrop = MountainBackdrop.new()
	add_child(backdrop)
	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(track.grid_width, track.grid_height)
	ground.mesh = ground_mesh
	ground.position = Vector3(track.grid_origin.x + track.grid_width * 0.5, -0.025, track.grid_origin.y + track.grid_height * 0.5)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("1d2635")
	ground.material_override = ground_material
	add_child(ground)
	editor_ground = ground
	var platform := MeshInstance3D.new()
	var platform_mesh := BoxMesh.new()
	platform_mesh.size = Vector3(track.grid_width, 0.42, track.grid_height)
	platform.mesh = platform_mesh
	platform.position = Vector3(track.grid_origin.x + track.grid_width * 0.5, -0.24, track.grid_origin.y + track.grid_height * 0.5)
	var platform_material := StandardMaterial3D.new()
	platform_material.albedo_color = Color("111d31")
	platform.material_override = platform_material
	add_child(platform)
	editor_platform = platform

	var grid := MeshInstance3D.new()
	var lines := ImmediateMesh.new()
	grid.mesh = lines
	var grid_material := StandardMaterial3D.new()
	grid_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grid_material.albedo_color = Color("3b4a60")
	grid.material_override = grid_material
	add_child(grid)
	editor_grid = grid
	_resize_grid_view()

	pieces_root = Node3D.new()
	add_child(pieces_root)
	checkpoints_root = Node3D.new()
	add_child(checkpoints_root)
	checkpoint_ghost = CheckpointView.new()
	add_child(checkpoint_ghost)
	checkpoint_ghost.visible = false
	surfaces_root = Node3D.new()
	add_child(surfaces_root)
	surface_ghost = SurfaceZoneView.new()
	add_child(surface_ghost)
	surface_ghost.visible = false
	debug_overlay = TrackDebugOverlay.new()
	debug_overlay.visible = false
	add_child(debug_overlay)
	cut_marker = MeshInstance3D.new()
	var cut_material := StandardMaterial3D.new()
	cut_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cut_material.albedo_color = UITheme.MAGENTA
	cut_material.no_depth_test = true
	cut_marker.material_override = cut_material
	add_child(cut_marker)
	decorations = TrackDecorationView.new()
	add_child(decorations)
	zone_view = BrakeZoneView.new()
	add_child(zone_view)
	planning_markers = PlanningMarkers.new()
	add_child(planning_markers)
	planning_trajectory = PlanningTrajectoryView.new()
	add_child(planning_trajectory)
	ghost = TrackPieceView.new()
	add_child(ghost)
	ghost.visible = false
	car = PreviewCar.new()
	add_child(car)
	race_car = VectorCar.new()
	add_child(race_car)
	race_effects_root = Node3D.new()
	race_effects_root.name = "Efectos de carrera"
	add_child(race_effects_root)
	vector_arrows = WorldVectorArrows.new()
	add_child(vector_arrows)
	ghost_car = GhostCar.new()
	add_child(ghost_car)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 13.0
	camera.position = _editor_track_center() + Vector3(12.0, 18.0, 14.5)
	add_child(camera)
	camera.look_at(_editor_track_center())
	camera.current = true
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -30, 0)
	light.shadow_enabled = true
	light.light_angular_distance = 2.0
	add_child(light)

func _resize_grid_view() -> void:
	var width := track.grid_width
	var height := track.grid_height
	var origin := track.grid_origin
	(editor_ground.mesh as PlaneMesh).size = Vector2(width, height)
	editor_ground.position = Vector3(origin.x + width * 0.5, -0.025, origin.y + height * 0.5)
	(editor_platform.mesh as BoxMesh).size = Vector3(width, 0.42, height)
	editor_platform.position = Vector3(origin.x + width * 0.5, -0.24, origin.y + height * 0.5)
	var lines := editor_grid.mesh as ImmediateMesh
	lines.clear_surfaces()
	lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for x in range(origin.x, origin.x + width + 1):
		lines.surface_add_vertex(Vector3(x, 0.005, origin.y))
		lines.surface_add_vertex(Vector3(x, 0.005, origin.y + height))
	for y in range(origin.y, origin.y + height + 1):
		lines.surface_add_vertex(Vector3(origin.x, 0.005, y))
		lines.surface_add_vertex(Vector3(origin.x + width, 0.005, y))
	lines.surface_end()
	backdrop.set_platform_size(origin, width, height)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ui_theme = UITheme.make_theme()
	editor_panel = CutPanel.new()
	editor_panel.theme = ui_theme
	layer.add_child(editor_panel)
	editor_panel.anchor_right = 1.0
	editor_panel.offset_left = 16.0
	editor_panel.offset_top = 16.0
	editor_panel.offset_right = -16.0
	editor_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(9.0))
	var top_column := VBoxContainer.new()
	top_column.add_theme_constant_override("separation", 1)
	editor_panel.add_child(top_column)
	var top_row := HBoxContainer.new()
	editor_top_row = top_row
	top_row.add_theme_constant_override("separation", 8)
	top_column.add_child(top_row)
	var wordmark := UITheme.badge("VECTOR RACE", UITheme.GOLD, 21)
	top_row.add_child(wordmark)
	name_input = LineEdit.new()
	name_input.text = "mi_pista"
	name_input.placeholder_text = "Nombre de la pista"
	name_input.tooltip_text = name_input.text
	name_input.custom_minimum_size.x = 96
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(name_input)
	name_display = Label.new()
	name_display.text = name_input.text
	name_display.clip_text = true
	name_display.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_display.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_input.add_child(name_display)
	name_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	name_display.offset_left = 10.0
	name_display.offset_right = -10.0
	name_input.add_theme_color_override("font_uneditable_color", Color.TRANSPARENT)
	name_input.add_theme_color_override("font_color", Color.TRANSPARENT)
	name_input.text_changed.connect(func(value: String) -> void:
		name_display.text = value
		name_input.tooltip_text = value
	)
	name_input.focus_entered.connect(func() -> void:
		name_display.visible = false
		name_input.remove_theme_color_override("font_color")
	)
	name_input.focus_exited.connect(func() -> void:
		name_display.text = name_input.text
		name_display.visible = true
		name_input.add_theme_color_override("font_color", Color.TRANSPARENT)
	)
	var file_menu := MenuButton.new()
	file_menu.text = "Archivo ▾"
	file_menu.flat = false
	file_menu.focus_mode = Control.FOCUS_ALL
	file_menu.get_popup().add_item("Guardar .tres", 0)
	file_menu.get_popup().add_item("Cargar mi pista", 1)
	file_menu.get_popup().id_pressed.connect(func(id: int) -> void:
		if id == 0:
			_save_track()
		else:
			_load_user_track()
	)
	top_row.add_child(file_menu)
	var help_button := Button.new()
	help_button.text = "Controles"
	help_button.tooltip_text = "Ver atajos (F1)"
	help_button.pressed.connect(_show_controls)
	top_row.add_child(help_button)
	garage_button = Button.new()
	UITheme.accent_button(garage_button, UITheme.LILAC)
	garage_button.pressed.connect(_open_garage)
	top_row.add_child(garage_button)
	controls_dialog = AcceptDialog.new()
	controls_dialog.title = "Controles"
	controls_dialog.ok_button_text = "Listo"
	controls_dialog.theme = ui_theme
	controls_dialog.dialog_text = """TECLADO Y RATÓN
1 · variantes de recta     2–9 / 0 · piezas, zonas y borrar
S · curva en S     R · girar pieza
Clic · colocar     Clic derecho · borrar
Rueda · zoom     Alt + arrastrar · mover vista
Ctrl + S · guardar     Ctrl + O · cargar mi pista
G · garaje     F2 · ajustes     F3 · diagnóstico
F4 · probar recorrido     F5 · conducir     F6 · planear     F7 · cargar circuito
En carrera: WASD o flechas · conducir     Espacio · derrapar
R · reiniciar     Mayús + R / mantener R · desde salida     Tab · profesor     Esc · salir

MANDO (NOMBRES TIPO XBOX)
Cruceta y A · menús     View/Select · cursor de pista
Cursor: palanca · mover     A · colocar     X · borrar     Y · girar
LB/RB · cambiar pieza     View/Select · volver a menús
En carrera: RT / LT · acelerar y frenar     Palanca · girar
LB · derrapar     X · reiniciar (mantén para salida)     Y · profesor     B · salir

TÁCTIL
Toca la pista para editar, arrastra para mover la vista y usa +/− para el zoom.
En carrera, puedes sostener dirección y acelerador a la vez."""
	add_child(controls_dialog)
	preset_select = OptionButton.new()
	preset_select.custom_minimum_size.x = 160
	top_row.add_child(preset_select)
	var preset_button := Button.new()
	preset_button.text = "Cargar"
	preset_button.tooltip_text = "Cargar circuito seleccionado (F7)"
	UITheme.accent_button(preset_button, UITheme.BLUE)
	preset_button.pressed.connect(_load_preset)
	top_row.add_child(preset_button)
	var settings_button := Button.new()
	settings_button.text = "⚙"
	settings_button.tooltip_text = "Ajustes (F2)"
	settings_button.custom_minimum_size.x = 42
	settings_button.pressed.connect(_toggle_settings)
	top_row.add_child(settings_button)
	var rotate_button := Button.new()
	rotate_button.text = "↻"
	rotate_button.tooltip_text = "Rotar pieza (R)"
	rotate_button.custom_minimum_size.x = 42
	rotate_button.pressed.connect(_rotate_piece)
	top_row.add_child(rotate_button)
	zoom_buttons = HBoxContainer.new()
	top_row.add_child(zoom_buttons)
	for direction in [-1, 1]:
		var zoom := Button.new()
		zoom.text = "+" if direction > 0 else "−"
		zoom.custom_minimum_size = Vector2(40, 40)
		zoom.tooltip_text = "Acercar pista" if direction > 0 else "Alejar pista"
		zoom.pressed.connect(_zoom_editor.bind(direction > 0))
		zoom_buttons.add_child(zoom)
	zoom_buttons.visible = touch_available
	status_label = Label.new()
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size.y = 20
	status_label.add_theme_font_size_override("font_size", 13)
	top_column.add_child(status_label)
	settings_panel = CutPanel.new()
	settings_panel.theme = ui_theme
	settings_panel.custom_minimum_size = Vector2(214, 86)
	layer.add_child(settings_panel)
	settings_panel.visible = false
	var settings_column := VBoxContainer.new()
	settings_column.add_theme_constant_override("separation", 5)
	settings_panel.add_child(settings_column)
	var motion_label := Label.new()
	motion_label.text = "Vibración de cámara"
	settings_column.add_child(UITheme.badge("AJUSTES", UITheme.GOLD))
	settings_column.add_child(motion_label)
	shake_mode_select = OptionButton.new()
	shake_mode_select.add_item("Normal", ShakeService.Mode.NORMAL)
	shake_mode_select.add_item("Reducida", ShakeService.Mode.REDUCED)
	shake_mode_select.add_item("Desactivada", ShakeService.Mode.OFF)
	shake_mode_select.select(ShakeService.mode)
	shake_mode_select.item_selected.connect(func(index: int) -> void: ShakeService.set_mode(index))
	settings_column.add_child(shake_mode_select)
	editor_actions = VBoxContainer.new()
	editor_actions.theme = ui_theme
	editor_actions.add_theme_constant_override("separation", 9)
	layer.add_child(editor_actions)
	_add_editor_action("Probar recorrido · F4", UITheme.BLUE, _preview_route)
	_add_editor_action("Conducir directo · F5", UITheme.LIME, _start_direct_drive)
	_add_editor_action("Planear y conducir · F6", UITheme.LILAC, _start_planning)
	_show_validation()
	vector_panel = VectorPanel.new()
	vector_panel.theme = ui_theme
	layer.add_child(vector_panel)
	vector_panel.visible = false
	vector_panel.exit_requested.connect(_exit_drive)
	vector_panel.restart_requested.connect(_restart_attempt)
	vector_panel.restart_from_start_requested.connect(_restart_attempt.bind(true))
	hud_gauges = HudGauges.new()
	hud_gauges.theme = ui_theme
	hud_gauges.scale = Vector2.ONE * 0.75
	var viewport_size := get_viewport().get_visible_rect().size
	hud_home = Vector2(viewport_size.x - 267.0, 24.0 if touch_available else viewport_size.y - 184.0)
	hud_gauges.position = hud_home
	layer.add_child(hud_gauges)
	hud_gauges.visible = false
	race_car.telemetry_updated.connect(vector_panel.show_state)
	race_car.telemetry_updated.connect(hud_gauges.show_state)
	race_car.telemetry_updated.connect(vector_arrows.show_state)
	race_car.physics_advanced.connect(_on_car_advanced)
	race_car.surface_entered.connect(_on_surface_entered)
	planning_panel = PlanningPanel.new()
	planning_panel.theme = ui_theme
	layer.add_child(planning_panel)
	planning_panel.visible = false
	planning_panel.prediction_submitted.connect(_on_prediction_submitted)
	planning_panel.blocks_changed.connect(_on_plan_blocks_changed)
	planning_panel.teacher_mode_changed.connect(planning_trajectory.set_teacher_mode)
	planning_panel.auto_brake_requested.connect(_propose_auto_brake)
	planning_panel.drive_requested.connect(_drive_from_plan)
	planning_panel.back_requested.connect(_cancel_planning)
	_build_piece_bar(layer)
	touch_drive = TouchDrive.new()
	layer.add_child(touch_drive)
	race_car.touch_drive = touch_drive
	gamepad_cursor = Label.new()
	gamepad_cursor.text = "+"
	gamepad_cursor.add_theme_font_size_override("font_size", 32)
	gamepad_cursor.add_theme_color_override("font_color", UITheme.GOLD)
	gamepad_cursor.add_theme_color_override("font_outline_color", UITheme.BACKGROUND)
	gamepad_cursor.add_theme_constant_override("outline_size", 6)
	gamepad_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gamepad_cursor.hide()
	layer.add_child(gamepad_cursor)
	_install_button_motion(layer)
	_update_piece_buttons()
	transition_overlay = ColorRect.new()
	transition_overlay.color = UITheme.BACKGROUND
	transition_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(transition_overlay)
	transition_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	transition_overlay.modulate.a = 0.0
	invalid_flash = ColorRect.new()
	invalid_flash.color = UITheme.error_color()
	invalid_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(invalid_flash)
	invalid_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	invalid_flash.modulate.a = 0.0
	invalid_message = Label.new()
	invalid_message.theme = ui_theme
	invalid_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	invalid_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	invalid_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	invalid_message.add_theme_color_override("font_color", UITheme.error_color())
	invalid_message.add_theme_font_size_override("font_size", 24)
	invalid_message.anchor_right = 1.0
	invalid_message.offset_left = 16
	invalid_message.offset_right = -16
	invalid_message.offset_top = 16
	invalid_message.offset_bottom = 88
	invalid_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	invalid_message.visible = false
	layer.add_child(invalid_message)
	prediction_error_label = Label.new()
	prediction_error_label.theme = ui_theme
	prediction_error_label.add_theme_font_override("font", UITheme.DISPLAY_FONT)
	prediction_error_label.add_theme_color_override("font_outline_color", UITheme.OUTLINE)
	prediction_error_label.add_theme_constant_override("outline_size", 9)
	prediction_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prediction_error_label.anchor_right = 1.0
	prediction_error_label.offset_left = 16.0
	prediction_error_label.offset_right = -16.0
	prediction_error_label.offset_top = 105.0
	prediction_error_label.offset_bottom = 160.0
	prediction_error_label.add_theme_font_size_override("font_size", 32)
	prediction_error_label.add_theme_color_override("font_color", UITheme.GOLD)
	prediction_error_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prediction_error_label.visible = false
	layer.add_child(prediction_error_label)
	fall_label = Label.new()
	fall_label.theme = ui_theme
	fall_label.add_theme_font_override("font", UITheme.DISPLAY_FONT)
	fall_label.add_theme_color_override("font_outline_color", UITheme.OUTLINE)
	fall_label.add_theme_constant_override("outline_size", 9)
	fall_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fall_label.add_theme_color_override("font_color", UITheme.MAGENTA)
	fall_label.add_theme_font_size_override("font_size", 48)
	fall_label.anchor_left = 0.5
	fall_label.anchor_right = 0.5
	fall_label.offset_left = -300
	fall_label.offset_right = 300
	fall_label.offset_top = 90
	fall_label.offset_bottom = 200
	fall_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fall_label.visible = false
	layer.add_child(fall_label)
	finish_label = Label.new()
	finish_label.theme = ui_theme
	finish_label.add_theme_font_override("font", UITheme.DISPLAY_FONT)
	finish_label.add_theme_color_override("font_outline_color", UITheme.OUTLINE)
	finish_label.add_theme_constant_override("outline_size", 9)
	finish_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finish_label.add_theme_color_override("font_color", UITheme.GOLD)
	finish_label.add_theme_font_size_override("font_size", 58)
	finish_label.anchor_left = 0.5
	finish_label.anchor_right = 0.5
	finish_label.offset_left = -320
	finish_label.offset_right = 320
	finish_label.offset_top = 64
	finish_label.offset_bottom = 140
	finish_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finish_label.visible = false
	layer.add_child(finish_label)
	near_miss_label = Label.new()
	near_miss_label.theme = ui_theme
	near_miss_label.add_theme_font_override("font", UITheme.DISPLAY_FONT)
	near_miss_label.add_theme_color_override("font_outline_color", UITheme.OUTLINE)
	near_miss_label.add_theme_constant_override("outline_size", 9)
	near_miss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	near_miss_label.add_theme_color_override("font_color", UITheme.CYAN)
	near_miss_label.add_theme_font_size_override("font_size", 19)
	near_miss_label.anchor_left = 0.5
	near_miss_label.anchor_right = 0.5
	near_miss_label.offset_left = -340
	near_miss_label.offset_right = 340
	near_miss_label.offset_top = 143
	near_miss_label.offset_bottom = 215
	near_miss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	near_miss_label.visible = false
	layer.add_child(near_miss_label)
	garage = GaragePanel.new()
	garage.theme = ui_theme
	garage.vehicle_selected.connect(_select_vehicle)
	garage.closed.connect(garage_button.grab_focus)
	layer.add_child(garage)
	_install_button_motion(garage)
	get_viewport().size_changed.connect(_layout_floating_ui)
	_layout_floating_ui()
	call_deferred("_animate_piece_bar", true)

func _add_editor_action(title: String, accent: Color, action: Callable) -> void:
	var wrapper := Control.new()
	wrapper.custom_minimum_size = Vector2(246, 54)
	editor_actions.add_child(wrapper)
	var button := Button.new()
	button.text = title
	button.pressed.connect(action)
	wrapper.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UITheme.accent_button(button, accent)
	button.add_theme_font_size_override("font_size", 20)
	var blocker := ColorRect.new()
	blocker.color = Color.TRANSPARENT
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
	wrapper.add_child(blocker)
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_invalid_action(TrackValidator.validate(track).message)
			blocker.accept_event()
	)
	action_buttons.append(button)
	action_blockers.append(blocker)

func _layout_floating_ui() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	settings_panel.anchor_left = 1.0
	settings_panel.anchor_right = 1.0
	settings_panel.offset_left = -230.0
	settings_panel.offset_right = -16.0
	settings_panel.offset_top = editor_panel.offset_bottom + 8.0
	settings_panel.offset_bottom = settings_panel.offset_top + 86.0
	editor_actions.anchor_left = 1.0
	editor_actions.anchor_right = 1.0
	editor_actions.anchor_top = 1.0
	editor_actions.anchor_bottom = 1.0
	editor_actions.offset_left = -262.0
	editor_actions.offset_right = -16.0
	editor_actions.offset_bottom = -160.0
	editor_actions.offset_top = editor_actions.offset_bottom - 174.0
	editor_actions_home = editor_actions.position
	var bar_width := minf(520.0 if touch_available else PIECE_BAR_WIDTH, viewport_size.x - EDITOR_MARGIN * 2.0)
	piece_row.visible = not touch_available
	compact_piece_row.visible = touch_available
	for control: Control in editor_top_row.get_children():
		control.custom_minimum_size.y = 52.0 if touch_available else 0.0
		if control is Button:
			control.add_theme_font_size_override("font_size", 17 if touch_available else 15)
	status_label.add_theme_font_size_override("font_size", 15 if touch_available else 13)
	for control: Control in zoom_buttons.get_children():
		control.custom_minimum_size.y = 52.0
	for button in action_buttons:
		button.text = button.text.get_slice(" · ", 0) if touch_available else button.text
	vector_panel.set_touch_layout(touch_available)
	planning_panel.set_touch_layout(touch_available)
	var card_width := maxf(52.0, (bar_width - 56.0 - 12.0 * 6.0 - 16.0) / 11.0)
	var card_height := 56.0 if touch_available else clampf(card_width / 103.0 * 98.0, 72.0, 98.0)
	if more_pieces_anchor != null:
		more_pieces_anchor.custom_minimum_size = Vector2(card_width, card_height)
	for card in piece_buttons:
		card.custom_minimum_size = Vector2(card_width, card_height)
		card.queue_redraw()
	var bar_height := maxf(ceilf(card_height) + UITheme.PANEL_PADDING * 2.0, bottom_bar.get_combined_minimum_size().y)
	bottom_bar.size = Vector2(bar_width, bar_height)
	bottom_bar.anchor_left = 0.5
	bottom_bar.anchor_right = 0.5
	bottom_bar.anchor_top = 1.0
	bottom_bar.anchor_bottom = 1.0
	bottom_bar.offset_left = -bar_width * 0.5
	bottom_bar.offset_right = bar_width * 0.5
	bottom_bar.offset_bottom = -EDITOR_MARGIN
	bottom_bar.offset_top = -EDITOR_MARGIN - bar_height
	bottom_bar_home = bottom_bar.position
	hud_home = Vector2(viewport_size.x - 267.0, 24.0 if touch_available else viewport_size.y - 184.0)
	if bar_tween == null or not bar_tween.is_running():
		bottom_bar.position = bottom_bar_home
	if hud_tween == null or not hud_tween.is_running():
		hud_gauges.position = hud_home

func _build_piece_bar(layer: CanvasLayer) -> void:
	bottom_bar = CutPanel.new()
	bottom_bar.theme = ui_theme
	layer.add_child(bottom_bar)
	piece_row = HBoxContainer.new()
	piece_row.add_theme_constant_override("separation", 6)
	bottom_bar.add_child(piece_row)
	_build_compact_piece_picker()
	for i in [0, 1, 2, 3, 4, 5, 7, 8, 9, 6]:
		if i == 3:
			var s_card := PieceCard.new()
			s_card.piece_kind = TrackPieceData.Kind.S_CURVE
			s_card.shortcut_label = "S"
			s_card.title = "Curva S"
			s_card.tooltip_text = "Curva en S (S)"
			s_card.pressed.connect(_select_extra_piece.bind(TrackPieceData.Kind.S_CURVE))
			piece_row.add_child(s_card)
			piece_buttons.append(s_card)
		if i in [7, 6]:
			var separator := ColorRect.new()
			separator.color = Color("7758a7")
			separator.custom_minimum_size.x = 8.0
			separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
			piece_row.add_child(separator)
			piece_separators.append(separator)
		var card := PieceCard.new()
		card.piece_kind = i if i <= TrackPieceData.Kind.FINISH else -2 if i == 5 else -1 if i == 6 else -(i - 4)
		card.hotkey = 0 if i == 6 else i + 1 if i <= 5 else i
		card.title = PIECE_NAMES[i]
		card.tooltip_text = "%s · tecla %d" % [card.title, card.hotkey]
		card.pressed.connect(_on_piece_selected.bind(i))
		if i == 0:
			more_pieces_anchor = Control.new()
			more_pieces_anchor.custom_minimum_size = Vector2(103, 98)
			more_pieces_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
			piece_row.add_child(more_pieces_anchor)
			card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			more_pieces_anchor.add_child(card)
			_build_straight_variant_menu(card)
		else:
			piece_row.add_child(card)
		card.custom_minimum_size = Vector2(103, 98)
		piece_buttons.append(card)

func _build_compact_piece_picker() -> void:
	compact_piece_row = HBoxContainer.new()
	compact_piece_row.add_theme_constant_override("separation", 12)
	bottom_bar.add_child(compact_piece_row)
	compact_piece_row.add_child(UITheme.badge("PIEZA", UITheme.GOLD, 17))
	compact_picker = OptionButton.new()
	compact_picker.custom_minimum_size.y = 56
	compact_picker.add_theme_font_size_override("font_size", 20)
	compact_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	compact_piece_row.add_child(compact_picker)
	for index in [0, 1, 2, 3, 4, 5, 7, 8, 9, 6]:
		compact_picker.add_item(PIECE_NAMES[index], index)
	compact_picker.add_separator()
	compact_picker.add_item("Curva en S", 100)
	compact_picker.add_item("Recta larga", 101)
	compact_picker.add_item("Recta ancha", 102)
	compact_picker.add_item("Transición de ancho", 103)
	compact_picker.item_selected.connect(func(index: int) -> void:
		var id := compact_picker.get_item_id(index)
		if id < 100:
			_on_piece_selected(id)
		else:
			_select_extra_piece([TrackPieceData.Kind.S_CURVE, TrackPieceData.Kind.LONG_STRAIGHT, TrackPieceData.Kind.WIDE_STRAIGHT, TrackPieceData.Kind.WIDTH_TRANSITION][id - 100])
	)
	var rotate := Button.new()
	rotate.text = "Girar ↻"
	rotate.add_theme_font_size_override("font_size", 20)
	rotate.custom_minimum_size = Vector2(100, 56)
	rotate.pressed.connect(_rotate_piece)
	compact_piece_row.add_child(rotate)

func _build_straight_variant_menu(card: PieceCard) -> void:
	more_pieces_menu = MenuButton.new()
	more_pieces_menu.text = "▾"
	more_pieces_menu.tooltip_text = "Variantes de recta"
	more_pieces_menu.focus_mode = Control.FOCUS_ALL
	more_pieces_menu.anchor_left = 1.0
	more_pieces_menu.anchor_right = 1.0
	more_pieces_menu.offset_left = -28.0
	more_pieces_menu.offset_right = -3.0
	more_pieces_menu.offset_top = 3.0
	more_pieces_menu.offset_bottom = 28.0
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = UITheme.BACKGROUND.lightened(0.12 if state == "hover" else 0.06)
		style.border_color = UITheme.GOLD if state == "hover" else UITheme.CYAN
		style.set_border_width_all(1)
		more_pieces_menu.add_theme_stylebox_override(state, style)
	for i in range(STRAIGHT_VARIANTS.size()):
		more_pieces_menu.get_popup().add_item(STRAIGHT_NAMES[i], STRAIGHT_VARIANTS[i])
	more_pieces_menu.get_popup().id_pressed.connect(_select_extra_piece)
	card.add_child(more_pieces_menu)

func _animate_piece_bar(show: bool) -> void:
	if bar_tween != null and bar_tween.is_running():
		bar_tween.kill()
	bottom_bar.visible = true
	bottom_bar.position = bottom_bar_home + Vector2(0, 105 if show else 0)
	bottom_bar.modulate.a = 0.0 if show else 1.0
	bar_tween = create_tween().set_parallel(true)
	bar_tween.tween_property(bottom_bar, "position", bottom_bar_home if show else bottom_bar_home + Vector2(0, 105), UITheme.PANEL_DURATION).set_trans(Tween.TRANS_BACK if show else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if show else Tween.EASE_IN)
	bar_tween.tween_property(bottom_bar, "modulate:a", 1.0 if show else 0.0, UITheme.PANEL_DURATION)
	if not show:
		bar_tween.finished.connect(func() -> void: bottom_bar.visible = false)

func _animate_hud_gauges(show: bool) -> void:
	if hud_tween != null and hud_tween.is_running():
		hud_tween.kill()
	hud_gauges.visible = true
	hud_gauges.position = hud_home + Vector2(0, 30 if show else 0)
	hud_gauges.modulate.a = 0.0 if show else 1.0
	hud_tween = create_tween().set_parallel(true)
	hud_tween.tween_property(hud_gauges, "position", hud_home if show else hud_home + Vector2(0, 30), UITheme.PANEL_DURATION).set_trans(Tween.TRANS_BACK if show else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	hud_tween.tween_property(hud_gauges, "modulate:a", 1.0 if show else 0.0, UITheme.PANEL_DURATION)
	if not show:
		hud_tween.finished.connect(func() -> void: hud_gauges.visible = false)

func _transition_panels(outgoing: Control, incoming: Control) -> void:
	if panel_tween != null and panel_tween.is_running():
		panel_tween.kill()
	if overlay_tween != null and overlay_tween.is_running():
		overlay_tween.kill()
	_animate_piece_bar(incoming == editor_panel)
	_animate_hud_gauges(incoming == vector_panel)
	settings_panel.visible = false
	_set_gamepad_editing(false)
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	if incoming == editor_panel:
		editor_actions.visible = true
		editor_actions.position = editor_actions_home + Vector2(36, 0)
		editor_actions.modulate.a = 0.0
	elif outgoing == editor_panel:
		editor_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for panel in [editor_panel, planning_panel, vector_panel]:
		if panel != outgoing and panel != incoming:
			panel.visible = false
	var home := Vector2(16, 16)
	outgoing.visible = true
	outgoing.position = home
	outgoing.modulate.a = 1.0
	outgoing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	incoming.visible = true
	incoming.position = home + Vector2(36, 0)
	incoming.modulate.a = 0.0
	panel_tween = create_tween().set_parallel(true)
	panel_tween.tween_property(outgoing, "position", home + Vector2(-36, 0), UITheme.PANEL_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	panel_tween.tween_property(outgoing, "modulate:a", 0.0, UITheme.PANEL_DURATION)
	panel_tween.tween_property(incoming, "position", home, UITheme.PANEL_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	panel_tween.tween_property(incoming, "modulate:a", 1.0, UITheme.PANEL_DURATION)
	if incoming == editor_panel:
		panel_tween.tween_property(editor_actions, "position", editor_actions_home, UITheme.PANEL_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		panel_tween.tween_property(editor_actions, "modulate:a", 1.0, UITheme.PANEL_DURATION)
	elif outgoing == editor_panel:
		panel_tween.tween_property(editor_actions, "position", editor_actions_home + Vector2(-36, 0), UITheme.PANEL_DURATION)
		panel_tween.tween_property(editor_actions, "modulate:a", 0.0, UITheme.PANEL_DURATION)
	panel_tween.finished.connect(func() -> void:
		outgoing.visible = false
		outgoing.position = home
		outgoing.modulate.a = 1.0
		outgoing.mouse_filter = Control.MOUSE_FILTER_STOP
		editor_actions.visible = incoming == editor_panel
		editor_actions.mouse_filter = Control.MOUSE_FILTER_PASS
		if incoming == editor_panel and not Input.get_connected_joypads().is_empty():
			preset_select.grab_focus()
		elif incoming == planning_panel and not Input.get_connected_joypads().is_empty():
			planning_panel.drive_button.grab_focus()
	)
	transition_overlay.modulate.a = 0.0
	overlay_tween = create_tween()
	overlay_tween.tween_property(transition_overlay, "modulate:a", 0.18, UITheme.PANEL_DURATION * 0.5)
	overlay_tween.tween_property(transition_overlay, "modulate:a", 0.0, UITheme.PANEL_DURATION * 0.5)

func _install_button_motion(root: Node) -> void:
	if root is BaseButton:
		var animation := ButtonMotion.new()
		animation.name = "ButtonMotion"
		if root is PieceCard:
			animation.hover_lift = 8.0
			animation.selected_drop = 5.0
		root.add_child(animation)
	for child in root.get_children():
		if child is ButtonMotion:
			continue
		_install_button_motion(child)

func _update_piece_buttons() -> void:
	var selected_index := _selected_toolbar_index()
	var compact_id := selected_index
	match selected_kind:
		TrackPieceData.Kind.LONG_STRAIGHT: compact_id = 101
		TrackPieceData.Kind.WIDE_STRAIGHT: compact_id = 102
		TrackPieceData.Kind.WIDTH_TRANSITION: compact_id = 103
	var compact_index := compact_picker.get_item_index(compact_id)
	if compact_index >= 0:
		compact_picker.select(compact_index)
	for i in range(piece_buttons.size()):
		var animation := piece_buttons[i].get_node_or_null("ButtonMotion") as ButtonMotion
		if animation != null:
			animation.set_selected(PIECE_BAR_ORDER[i] == selected_index)
		piece_buttons[i].set_selected_visual(PIECE_BAR_ORDER[i] == selected_index)
	var variant := STRAIGHT_VARIANTS.find(selected_kind)
	piece_buttons[0].title = STRAIGHT_NAMES[variant] if variant >= 0 else STRAIGHT_NAMES[0]
	piece_buttons[0].tooltip_text = "%s · 1 cambia de variante" % piece_buttons[0].title
	piece_buttons[0].queue_redraw()
	if more_pieces_menu != null:
		more_pieces_menu.tooltip_text = "Variantes de recta (1)"

func _selected_toolbar_index() -> int:
	if selected_kind >= 0 and selected_kind <= TrackPieceData.Kind.FINISH:
		return selected_kind
	if selected_kind == TrackPieceData.Kind.S_CURVE:
		return 100
	if selected_kind in STRAIGHT_VARIANTS:
		return 0
	if selected_kind == -1:
		return 6
	if selected_kind == -2:
		return 5
	return 4 - selected_kind if selected_kind < -2 else -99

func _select_extra_piece(kind: int) -> void:
	selected_kind = kind
	_update_piece_buttons()
	_update_ghost()

func _build_sound() -> void:
	audio = AudioStreamPlayer.new()
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var samples := 2500
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t := float(i) / 22050.0
		var envelope := pow(1.0 - float(i) / samples, 2.0)
		data.encode_s16(i * 2, int(sin(TAU * (520.0 * t + 680.0 * t * t)) * envelope * 10500.0))
	stream.data = data
	audio.stream = stream
	add_child(audio)
	invalid_audio = AudioStreamPlayer.new()
	var low_sound := AudioStreamWAV.new()
	low_sound.format = AudioStreamWAV.FORMAT_16_BITS
	low_sound.mix_rate = 22050
	var low_data := PackedByteArray()
	low_data.resize(3300 * 2)
	for i in range(3300):
		var t := float(i) / 22050.0
		var envelope := pow(1.0 - float(i) / 3300.0, 2.0)
		low_data.encode_s16(i * 2, int(sin(TAU * (155.0 * t - 180.0 * t * t)) * envelope * 10000.0))
	low_sound.data = low_data
	invalid_audio.stream = low_sound
	add_child(invalid_audio)

func _process(delta: float) -> void:
	_update_camera(delta)
	if race_mode and r_held and not r_long_triggered and Time.get_ticks_msec() - r_hold_started_msec >= 600:
		r_long_triggered = true
		r_held = false
		_restart_attempt(true)
	if race_mode or planning_mode:
		return
	if gamepad_editing:
		var stick := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		var free := _editor_free_rect()
		gamepad_position = (gamepad_position + stick * 600.0 * delta).clamp(free.position, free.end)
		gamepad_cursor.position = gamepad_position - gamepad_cursor.size * 0.5
		_update_hovered_cell(_screen_cell(gamepad_position))
		return
	if editor_panning:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			editor_panning = false
			hovered_cell = _mouse_cell()
			_update_ghost()
		return
	_update_hovered_cell(_mouse_cell())

func _update_hovered_cell(cell: Vector2i) -> void:
	if cell != hovered_cell:
		hovered_cell = cell
		_update_ghost()

func _set_gamepad_editing(enabled: bool) -> void:
	gamepad_editing = enabled
	gamepad_cursor.visible = enabled
	if enabled:
		gamepad_position = _editor_free_rect().get_center()
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null:
			focused.release_focus()

func _update_camera(delta: float) -> void:
	var focus := _editor_track_center()
	var desired_size := _editor_camera_size()
	if race_mode:
		focus = Vector3(race_car.physics.position.x, 0.0, race_car.physics.position.y)
		desired_size = _track_camera_size() + minf(race_car.physics.velocity.length() * 0.18, 1.5)
	elif planning_mode and planning_challenge != null:
		focus = Vector3(planning_challenge.initial_position.x, 0.0, planning_challenge.initial_position.y)
		desired_size = _track_camera_size()
	else:
		desired_size *= editor_zoom
		var viewport_size := get_viewport().get_visible_rect().size
		var free_center := _editor_free_rect().get_center()
		var shift := free_center - viewport_size * 0.5
		focus -= camera.global_transform.basis.x * (shift.x * desired_size / viewport_size.y)
		focus += camera.global_transform.basis.y * (shift.y * desired_size / viewport_size.y)
		focus += editor_pan
	var blend := 1.0 - exp((-12.0 if editor_panning else -6.0) * delta)
	camera.position = (camera.position - last_shake_offset).lerp(focus + camera_offset, blend) + ShakeService.offset
	last_shake_offset = ShakeService.offset
	camera.size = lerpf(camera.size, desired_size, blend)

func _editor_camera_size() -> float:
	var viewport_size := get_viewport().get_visible_rect().size
	var free_rect := _editor_free_rect()
	var track_bounds := _projected_track_bounds()
	var platform_bounds := _projected_rect_bounds(Rect2(Vector2(track.grid_origin), Vector2(track.grid_width, track.grid_height)))
	var focus := _editor_track_center()
	var focus_x := focus.dot(camera.global_transform.basis.x)
	var focus_y := focus.dot(camera.global_transform.basis.y)
	var platform_x := maxf(absf(platform_bounds.position.x - focus_x), absf(platform_bounds.end.x - focus_x))
	var platform_y := maxf(absf(platform_bounds.position.y - focus_y), absf(platform_bounds.end.y - focus_y))
	var safe_width := maxf(free_rect.size.x - EDITOR_MARGIN * 2.0, 1.0)
	var safe_height := maxf(free_rect.size.y - EDITOR_MARGIN * 2.0, 1.0)
	var fill := 0.65
	var track_size := maxf(track_bounds.size.x * viewport_size.y / (free_rect.size.x * fill), track_bounds.size.y * viewport_size.y / (free_rect.size.y * fill))
	var platform_size := maxf(2.0 * platform_x * viewport_size.y / safe_width, 2.0 * platform_y * viewport_size.y / safe_height)
	return maxf(3.5, maxf(track_size, platform_size))

func _projected_track_bounds() -> Rect2:
	if track.pieces.is_empty():
		return _projected_rect_bounds(Rect2(Vector2(track.grid_origin), Vector2(track.grid_width, track.grid_height)))
	var bounds := Rect2(Vector2(INF, INF), Vector2.ZERO)
	var maximum := Vector2(-INF, -INF)
	for piece in track.pieces:
		var piece_bounds := _projected_rect_bounds(Rect2(Vector2(piece.cell), Vector2(piece.footprint_size())))
		bounds.position = bounds.position.min(piece_bounds.position)
		maximum = maximum.max(piece_bounds.end)
	bounds.size = maximum - bounds.position
	return bounds

func _projected_rect_bounds(rect: Rect2) -> Rect2:
	var right := camera.global_transform.basis.x
	var up := camera.global_transform.basis.y
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for x in [rect.position.x, rect.end.x]:
		for z in [rect.position.y, rect.end.y]:
			var point := Vector3(x, 0.0, z)
			var projected := Vector2(point.dot(right), point.dot(up))
			minimum = minimum.min(projected)
			maximum = maximum.max(projected)
	return Rect2(minimum, maximum - minimum)

func _editor_track_center() -> Vector3:
	if track.pieces.is_empty():
		return Vector3(track.grid_origin.x + track.grid_width * 0.5, 0.0, track.grid_origin.y + track.grid_height * 0.5)
	var min_cell := Vector2(INF, INF)
	var max_cell := Vector2(-INF, -INF)
	for piece in track.pieces:
		var size := piece.footprint_size()
		min_cell = min_cell.min(Vector2(piece.cell))
		max_cell = max_cell.max(Vector2(piece.cell + size))
	return Vector3((min_cell.x + max_cell.x) * 0.5, 0.0, (min_cell.y + max_cell.y) * 0.5)

func _editor_free_rect() -> Rect2:
	var top := editor_panel.position.y + editor_panel.size.y + EDITOR_MARGIN
	var bottom := bottom_bar_home.y - EDITOR_MARGIN
	var right := editor_actions_home.x - EDITOR_MARGIN
	return Rect2(Vector2(EDITOR_MARGIN, top), Vector2(maxf(right - EDITOR_MARGIN, 1.0), maxf(bottom - top, 1.0)))

func _track_camera_size() -> float:
	if track.pieces.is_empty():
		return 8.0
	var right := camera.global_transform.basis.x
	var up := camera.global_transform.basis.y
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	for piece in track.pieces:
		var size := piece.footprint_size()
		for dx in [0, size.x]:
			for dy in [0, size.y]:
				var corner := Vector3(piece.cell.x + dx, 0.0, piece.cell.y + dy)
				var projected_x := corner.dot(right)
				var projected_y := corner.dot(up)
				min_x = minf(min_x, projected_x)
				max_x = maxf(max_x, projected_x)
				min_y = minf(min_y, projected_y)
				max_y = maxf(max_y, projected_y)
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := maxf(viewport_size.x / maxf(viewport_size.y, 1.0), 0.1)
	return clampf(maxf(max_y - min_y + 2.5, (max_x - min_x + 2.5) / aspect), 5.5, 14.0)

func _input(event: InputEvent) -> void:
	if garage.visible:
		if garage.handle_input(event):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and event.pressed and not touch_available:
		touch_available = true
		zoom_buttons.show()
		_refresh_touch_controls()
		_layout_floating_ui()
	if touch_on_track and event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		touch_on_track = false
		if not touch_dragged and not race_mode and not planning_mode and _editor_free_rect().has_point(event.position):
			_edit_cell(_screen_cell(event.position))
		get_viewport().set_input_as_handled()
		return
	if race_mode:
		if event.is_action_pressed("race_teacher"):
			vector_panel.toggle_teacher()
		elif event.is_action_pressed("race_exit"):
			_exit_drive()
		elif event.is_action_pressed("race_restart"):
			if event is InputEventKey and event.shift_pressed:
				r_held = false
				_restart_attempt(true)
			else:
				r_held = true
				r_long_triggered = false
				r_hold_started_msec = Time.get_ticks_msec()
		elif event.is_action_released("race_restart"):
			if r_held and not r_long_triggered:
				_restart_attempt()
			r_held = false
			r_long_triggered = false
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and gamepad_editing:
		_set_gamepad_editing(false)
	if not event is InputEventJoypadButton or not event.pressed:
		return
	if not planning_mode and event.button_index == JOY_BUTTON_BACK:
		_set_gamepad_editing(not gamepad_editing)
		if not gamepad_editing:
			preset_select.grab_focus()
	elif gamepad_editing:
		match event.button_index:
			JOY_BUTTON_A:
				_edit_cell(_screen_cell(gamepad_position))
			JOY_BUTTON_X:
				_edit_cell(_screen_cell(gamepad_position), true)
			JOY_BUTTON_Y:
				_rotate_piece()
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
				var index := PIECE_BAR_ORDER.find(_selected_toolbar_index())
				var step := 1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1
				piece_buttons[posmod(index + step, piece_buttons.size())].pressed.emit()
			_:
				return
	elif not planning_mode and event.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT] and get_viewport().gui_get_focus_owner() == null:
		preset_select.grab_focus()
	else:
		return
	get_viewport().set_input_as_handled()

func _open_garage() -> void:
	_set_gamepad_editing(false)
	garage.present(vehicle_index)

func _restore_vehicle() -> void:
	var config := ConfigFile.new()
	var index := 0
	if config.load(GARAGE_CONFIG) == OK:
		index = maxi(0, CarCatalog.IDS.find(config.get_value("garage", "vehicle", "")))
	_apply_vehicle(index)

func _select_vehicle(index: int) -> void:
	_apply_vehicle(index)
	var config := ConfigFile.new()
	config.set_value("garage", "vehicle", CarCatalog.IDS[index])
	if config.save(GARAGE_CONFIG) != OK:
		_set_status("Carro aplicado a la sesión. No se pudo guardar la selección.", false)

func _apply_vehicle(index: int) -> void:
	vehicle_index = index
	garage_button.text = "Garaje · " + CarCatalog.NAMES[index]
	garage_button.tooltip_text = "Carro: %s · G para abrir" % CarCatalog.NAMES[index]
	race_car.set_vehicle(index)
	car.set_vehicle(index)

func _toggle_settings() -> void:
	settings_panel.visible = not settings_panel.visible

func _show_controls() -> void:
	controls_dialog.popup_centered()

func _unhandled_input(event: InputEvent) -> void:
	if garage.visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_F3 and not event.echo:
		debug_overlay.visible = not debug_overlay.visible
		get_viewport().set_input_as_handled()
		return
	if planning_mode:
		if event.is_action_pressed("ui_cancel"):
			_cancel_planning()
			get_viewport().set_input_as_handled()
		return
	if race_mode:
		return
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			touch_origin = event.position
			touch_on_track = true
			touch_dragged = false
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom_editor(event.button_index == MOUSE_BUTTON_WHEEL_UP)
			get_viewport().set_input_as_handled()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and event.alt_pressed:
				editor_panning = true
				ghost.visible = false
				get_viewport().set_input_as_handled()
				return
			if not event.pressed and editor_panning:
				editor_panning = false
				hovered_cell = _mouse_cell()
				_update_ghost()
				get_viewport().set_input_as_handled()
				return
	if event is InputEventMouseMotion and (editor_panning or touch_on_track):
		if touch_on_track and not touch_dragged and event.position.distance_to(touch_origin) < 12.0:
			return
		touch_dragged = touch_on_track
		var before := _ground_point_at(event.position - event.relative)
		var after := _ground_point_at(event.position)
		editor_pan += before - after
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_rotate_piece()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_1:
			var variant := STRAIGHT_VARIANTS.find(selected_kind)
			_select_extra_piece(STRAIGHT_VARIANTS[(variant + 1) % STRAIGHT_VARIANTS.size()])
			get_viewport().set_input_as_handled()
		elif event.keycode >= KEY_2 and event.keycode <= KEY_9:
			_on_piece_selected(event.keycode - KEY_1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_0:
			_on_piece_selected(6)
			get_viewport().set_input_as_handled()
		elif event.ctrl_pressed and event.keycode == KEY_S:
			_save_track()
			get_viewport().set_input_as_handled()
		elif event.ctrl_pressed and event.keycode == KEY_O:
			_load_user_track()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_S and not event.ctrl_pressed and not event.alt_pressed:
			_select_extra_piece(TrackPieceData.Kind.S_CURVE)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F2:
			_toggle_settings()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F4:
			_preview_route()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F7:
			_load_preset()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F1:
			_show_controls()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_G:
			_open_garage()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F5:
			_start_direct_drive()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F6:
			_start_planning()
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_edit_cell(_screen_cell(event.position), event.button_index == MOUSE_BUTTON_RIGHT)
		get_viewport().set_input_as_handled()

func _zoom_editor(inward: bool) -> void:
	editor_zoom = clampf(editor_zoom * (0.85 if inward else 1.15), 0.5, 2.25)

func _refresh_touch_controls() -> void:
	touch_drive.visible = touch_available and race_mode and not planned_run

func _edit_cell(cell: Vector2i, erase: bool = false) -> void:
	if not _inside(cell):
		return
	if erase or selected_kind == -1:
		_erase_piece(cell)
	else:
		_place_piece(cell)

func _mouse_cell() -> Vector2i:
	return _screen_cell(get_viewport().get_mouse_position())

func _screen_cell(screen_position: Vector2) -> Vector2i:
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(origin, direction)
	return Vector2i(floori(hit.x), floori(hit.z)) if hit != null else Vector2i(-1, -1)

func _ground_point_at(screen_position: Vector2) -> Vector3:
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(origin, direction)
	return hit if hit != null else Vector3.ZERO

func _inside(cell: Vector2i) -> bool:
	return cell.x >= track.grid_origin.x and cell.y >= track.grid_origin.y and cell.x < track.grid_origin.x + track.grid_width and cell.y < track.grid_origin.y + track.grid_height

func _update_ghost() -> void:
	checkpoint_ghost.visible = false
	surface_ghost.visible = false
	for child in ghost.get_children():
		ghost.remove_child(child)
		child.queue_free()
	if selected_kind == -1:
		ghost.visible = false
		return
	if selected_kind == -2:
		ghost.visible = false
		var host := _piece_at_cell(hovered_cell)
		if host != null and host.kind in [TrackPieceData.Kind.STRAIGHT, TrackPieceData.Kind.CORNER, TrackPieceData.Kind.WIDE_CORNER] and not _has_checkpoint(host.cell):
			checkpoint_ghost.setup(host, true)
			checkpoint_ghost.visible = true
		return
	if selected_kind <= -3:
		ghost.visible = false
		var host := _piece_at_cell(hovered_cell)
		if host != null and not _has_surface(hovered_cell):
			var kind := SurfaceZoneData.Kind.BOOST if selected_kind == -3 else SurfaceZoneData.Kind.OIL if selected_kind == -4 else SurfaceZoneData.Kind.SAND
			surface_ghost.setup(SurfaceZoneData.new(kind, hovered_cell, selected_rotation), host, true)
			surface_ghost.visible = true
		return
	var candidate := TrackPieceData.new(selected_kind, hovered_cell, selected_rotation)
	ghost.visible = _inside(hovered_cell) and track.can_fit_piece(candidate)
	if ghost.visible:
		ghost.setup(candidate, true)

func _on_piece_selected(index: int) -> void:
	selected_kind = -1 if index == 6 else -2 if index == 5 else 4 - index if index >= 7 else index
	_update_piece_buttons()
	_update_ghost()

func _rotate_piece() -> void:
	selected_rotation = (selected_rotation + 1) % 4
	_update_ghost()

func _place_piece(cell: Vector2i) -> void:
	if selected_kind == -2:
		_place_checkpoint(cell)
		return
	if selected_kind <= -3:
		_place_surface(cell)
		return
	var candidate := TrackPieceData.new(selected_kind, cell, selected_rotation)
	if not _inside(cell) or not track.can_fit_piece(candidate):
		_invalid_action("La pieza supera el límite de 24 × 18 celdas.")
		return
	for piece in track.pieces:
		if selected_kind == TrackPieceData.Kind.START and piece.kind == TrackPieceData.Kind.START:
			_invalid_action("Ya hay una salida. Bórrala para moverla.")
			return
		if selected_kind == TrackPieceData.Kind.FINISH and piece.kind == TrackPieceData.Kind.FINISH:
			_invalid_action("Ya hay una meta. Bórrala para moverla.")
			return
		if _overlaps(candidate, piece):
			_invalid_action("Esa celda ya está ocupada.")
			return
	var old_origin := track.grid_origin
	var old_size := Vector2i(track.grid_width, track.grid_height)
	track.expand_for_piece(candidate)
	track.pieces.append(candidate)
	if old_origin != track.grid_origin or old_size != Vector2i(track.grid_width, track.grid_height):
		_resize_grid_view()
	debug_overlay.rebuild(track)
	decorations.rebuild(track)
	_forget_ghost()
	var view := TrackPieceView.new()
	pieces_root.add_child(view)
	view.setup(candidate)
	view.land()
	_spawn_particles(candidate.center())
	audio.pitch_scale = randf_range(0.9, 1.15)
	audio.play()
	car.visible = false
	_show_validation()

func _overlaps(a: TrackPieceData, b: TrackPieceData) -> bool:
	var a_size := a.footprint_size()
	var b_size := b.footprint_size()
	return a.cell.x < b.cell.x + b_size.x and a.cell.x + a_size.x > b.cell.x and a.cell.y < b.cell.y + b_size.y and a.cell.y + a_size.y > b.cell.y

func _piece_at_cell(cell: Vector2i) -> TrackPieceData:
	for piece in track.pieces:
		var size := piece.footprint_size()
		if cell.x >= piece.cell.x and cell.y >= piece.cell.y and cell.x < piece.cell.x + size.x and cell.y < piece.cell.y + size.y:
			return piece
	return null

func _has_checkpoint(host_cell: Vector2i) -> bool:
	for checkpoint in track.checkpoints:
		if checkpoint.host_cell == host_cell:
			return true
	return false

func _place_checkpoint(cell: Vector2i) -> void:
	var host := _piece_at_cell(cell)
	if host == null or host.kind not in [TrackPieceData.Kind.STRAIGHT, TrackPieceData.Kind.CORNER, TrackPieceData.Kind.WIDE_CORNER, TrackPieceData.Kind.S_CURVE, TrackPieceData.Kind.LONG_STRAIGHT, TrackPieceData.Kind.WIDE_STRAIGHT]:
		_invalid_action("Coloca el checkpoint sobre una recta o curva.")
		return
	if _has_checkpoint(host.cell):
		_invalid_action("Esta pieza ya tiene un checkpoint.")
		return
	track.checkpoints.append(CheckpointData.new(host.cell))
	_rebuild_checkpoints()
	_spawn_particles(host.center())
	audio.pitch_scale = randf_range(1.0, 1.2)
	audio.play()
	_show_validation()
	_update_ghost()

func _place_surface(cell: Vector2i) -> void:
	var host := _piece_at_cell(cell)
	if host == null:
		_invalid_action("Coloca la superficie sobre una celda de carretera.")
		return
	if _has_surface(cell):
		_invalid_action("Esta celda ya tiene una superficie. Bórrala primero.")
		return
	var kind := SurfaceZoneData.Kind.BOOST if selected_kind == -3 else SurfaceZoneData.Kind.OIL if selected_kind == -4 else SurfaceZoneData.Kind.SAND
	var zone := SurfaceZoneData.new(kind, cell, selected_rotation)
	track.surface_zones.append(zone)
	var view := SurfaceZoneView.new()
	surfaces_root.add_child(view)
	view.setup(zone, host)
	view.land()
	_spawn_particles(Vector2(cell) + Vector2.ONE * 0.5)
	audio.pitch_scale = randf_range(0.95, 1.15)
	audio.play()
	_show_validation()
	_update_ghost()

func _has_surface(cell: Vector2i) -> bool:
	for zone in track.surface_zones:
		if zone.cell == cell:
			return true
	return false

func _rebuild_surfaces() -> void:
	for child in surfaces_root.get_children():
		surfaces_root.remove_child(child)
		child.queue_free()
	for zone in track.surface_zones:
		var host := _piece_at_cell(zone.cell)
		if host == null:
			continue
		var view := SurfaceZoneView.new()
		surfaces_root.add_child(view)
		view.setup(zone, host)

func _rebuild_checkpoints() -> void:
	for child in checkpoints_root.get_children():
		checkpoints_root.remove_child(child)
		child.queue_free()
	for checkpoint in track.checkpoints:
		var host := _piece_at_cell(checkpoint.host_cell)
		if host == null:
			continue
		var view := CheckpointView.new()
		checkpoints_root.add_child(view)
		view.setup(host)

func _erase_piece(cell: Vector2i) -> void:
	for index in range(track.surface_zones.size()):
		if track.surface_zones[index].cell == cell:
			track.surface_zones.remove_at(index)
			_rebuild_surfaces()
			_show_validation()
			_update_ghost()
			return
	var checkpoint_host := _piece_at_cell(cell)
	if checkpoint_host != null and _has_checkpoint(checkpoint_host.cell):
		for i in range(track.checkpoints.size()):
			if track.checkpoints[i].host_cell == checkpoint_host.cell:
				track.checkpoints.remove_at(i)
				_rebuild_checkpoints()
				_show_validation()
				return
	for i in range(track.pieces.size()):
		var piece := track.pieces[i]
		var size := piece.footprint_size()
		if cell.x >= piece.cell.x and cell.y >= piece.cell.y and cell.x < piece.cell.x + size.x and cell.y < piece.cell.y + size.y:
			track.pieces.remove_at(i)
			for checkpoint_index in range(track.checkpoints.size() - 1, -1, -1):
				if track.checkpoints[checkpoint_index].host_cell == piece.cell:
					track.checkpoints.remove_at(checkpoint_index)
			for zone_index in range(track.surface_zones.size() - 1, -1, -1):
				var zone_cell := track.surface_zones[zone_index].cell
				if zone_cell.x >= piece.cell.x and zone_cell.y >= piece.cell.y and zone_cell.x < piece.cell.x + size.x and zone_cell.y < piece.cell.y + size.y:
					track.surface_zones.remove_at(zone_index)
			_rebuild_checkpoints()
			_rebuild_surfaces()
			debug_overlay.rebuild(track)
			decorations.rebuild(track)
			_forget_ghost()
			var old_view := pieces_root.get_child(i)
			pieces_root.remove_child(old_view)
			old_view.queue_free()
			car.visible = false
			_show_validation()
			return

func _spawn_particles(point: Vector2) -> void:
	var particles := CPUParticles3D.new()
	particles.amount = 10
	particles.lifetime = 0.28
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = Vector3.UP
	particles.spread = 80.0
	particles.initial_velocity_min = 0.8
	particles.initial_velocity_max = 1.7
	particles.gravity = Vector3(0, -5, 0)
	particles.position = Vector3(point.x, 0.08, point.y)
	var mesh := SphereMesh.new()
	mesh.radius = 0.025
	mesh.height = 0.05
	particles.mesh = mesh
	add_child(particles)
	particles.emitting = true
	get_tree().create_timer(0.5).timeout.connect(particles.queue_free)

func _refresh_views() -> void:
	_resize_grid_view()
	for child in pieces_root.get_children():
		pieces_root.remove_child(child)
		child.queue_free()
	for piece in track.pieces:
		var view := TrackPieceView.new()
		pieces_root.add_child(view)
		view.setup(piece)
	_rebuild_checkpoints()
	_rebuild_surfaces()
	debug_overlay.rebuild(track)
	decorations.rebuild(track)
	car.visible = false
	_show_validation()

func _show_validation() -> void:
	var result := TrackValidator.validate(track)
	_set_status(result.message, result.ok)
	for i in range(action_buttons.size()):
		action_buttons[i].disabled = not result.ok
		action_blockers[i].visible = not result.ok
		action_blockers[i].tooltip_text = result.message if not result.ok else ""
	_show_cut_marker(result)
	if result.ok:
		zone_view.show_zone(result.points, track.brake_zone_start, track.brake_zone_end)
	else:
		zone_view.visible = false

func _show_cut_marker(result: Dictionary) -> void:
	cut_marker.visible = not result.ok and result.cut_cell.x >= 0
	if not cut_marker.visible:
		return
	var cell: Vector2i = result.cut_cell
	var side: int = result.cut_size
	var x := float(cell.x)
	var z := float(cell.y)
	var corners := [Vector2(x, z), Vector2(x + side, z), Vector2(x + side, z + side), Vector2(x, z + side)]
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(4):
		var start: Vector2 = corners[i]
		var finish: Vector2 = corners[(i + 1) % 4]
		mesh.surface_add_vertex(Vector3(start.x, 0.16, start.y))
		mesh.surface_add_vertex(Vector3(finish.x, 0.16, finish.y))
	var point: Vector2 = result.cut_point
	for segment in [[Vector2(-0.14, -0.14), Vector2(0.14, 0.14)], [Vector2(-0.14, 0.14), Vector2(0.14, -0.14)]]:
		var a: Vector2 = point + segment[0]
		var b: Vector2 = point + segment[1]
		mesh.surface_add_vertex(Vector3(a.x, 0.16, a.y))
		mesh.surface_add_vertex(Vector3(b.x, 0.16, b.y))
	mesh.surface_end()
	cut_marker.mesh = mesh

func _set_status(message: String, valid: bool = true) -> void:
	status_label.text = message
	status_label.tooltip_text = message
	status_label.add_theme_color_override("font_color", UITheme.success_color() if valid else UITheme.error_color())

func _invalid_action(message: String) -> void:
	_set_status(message, false)
	ShakeService.shake(0.16, 0.18)
	if invalid_flash_tween != null and invalid_flash_tween.is_running():
		invalid_flash_tween.kill()
	invalid_flash.modulate.a = 0.3
	invalid_flash_tween = create_tween()
	invalid_flash_tween.tween_property(invalid_flash, "modulate:a", 0.0, 0.18)
	if invalid_feedback_tween != null and invalid_feedback_tween.is_running():
		invalid_feedback_tween.kill()
	invalid_message.text = message
	invalid_message.visible = true
	invalid_message.modulate.a = 1.0
	invalid_message.scale = Vector2.ONE * 0.9
	invalid_message.pivot_offset = invalid_message.size * 0.5
	invalid_feedback_tween = create_tween()
	invalid_feedback_tween.tween_property(invalid_message, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	invalid_feedback_tween.tween_interval(0.45)
	invalid_feedback_tween.tween_property(invalid_message, "modulate:a", 0.0, 0.18)
	invalid_feedback_tween.tween_callback(func() -> void: invalid_message.visible = false)
	invalid_audio.pitch_scale = randf_range(0.88, 1.03)
	invalid_audio.play()

func _save_track() -> void:
	var filename := name_input.text.strip_edges().validate_filename()
	if filename.is_empty():
		_set_status("Escribe un nombre para guardar.")
		return
	var directory := ProjectSettings.globalize_path(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(directory)
	var copy := track.duplicate_track()
	copy.title = filename
	var error := ResourceSaver.save(copy, SAVE_DIR.path_join(filename + ".tres"))
	_set_status("Guardada en " + SAVE_DIR + "/" + filename + ".tres" if error == OK else "Error al guardar: " + error_string(error))

func _load_user_track() -> void:
	_load_track(SAVE_DIR.path_join(name_input.text.strip_edges().validate_filename() + ".tres"))

func _refresh_presets() -> void:
	preset_select.clear()
	var filenames := DirAccess.get_files_at(PRESET_DIR)
	filenames.sort()
	for filename in filenames:
		if filename.ends_with(".tres"):
			var path := PRESET_DIR.path_join(filename)
			var preset := ResourceLoader.load(path) as TrackData
			preset_select.add_item(preset.title if preset != null else filename.get_basename())
			preset_select.set_item_metadata(preset_select.item_count - 1, path)

func _load_preset() -> void:
	if preset_select.item_count == 0:
		_set_status("No hay pistas predefinidas.")
		return
	_load_track(preset_select.get_item_metadata(preset_select.selected))

func _load_track(path: String) -> void:
	if not ResourceLoader.exists(path):
		_set_status("No existe: " + path)
		return
	var loaded := ResourceLoader.load(path) as TrackData
	if loaded == null:
		_set_status("El archivo no es una pista válida.")
		return
	track = loaded.duplicate_track()
	_forget_ghost()
	name_input.text = track.title
	name_display.text = track.title
	name_input.tooltip_text = track.title
	_refresh_views()

func _preview_route() -> void:
	var result := TrackValidator.validate(track)
	if not result.ok:
		_invalid_action(result.message)
		return
	car.follow(result.points)
	_set_status("Recorrido válido. El coche sigue las Curve2D.")

func _start_direct_drive() -> void:
	planning_markers.clear()
	_start_drive()

func _start_planning() -> void:
	var result := TrackValidator.validate(track)
	if not result.ok:
		_invalid_action(result.message)
		return
	if track.brake_zone_start >= track.brake_zone_end:
		_invalid_action("La zona de frenado debe tener inicio y final distintos.")
		return
	planning_challenge = PlanningChallenge.new()
	if not planning_challenge.configure(result.points, track.brake_zone_start, track.planning_speed):
		_set_status("No se pudo crear el ejercicio de planeación.")
		return
	planning_prediction = PlanningPrediction.new()
	planning_route = result.points
	planning_mode = true
	_transition_panels(editor_panel, planning_panel)
	ghost.visible = false
	car.visible = false
	planning_markers.show_initial(planning_challenge.initial_position)
	planning_panel.present(planning_challenge)

func _on_plan_blocks_changed(blocks: Array[Dictionary]) -> void:
	if not planning_mode or planning_challenge == null or planning_prediction == null:
		return
	predicted_result = planning_prediction.simulate(track, planning_route, planning_challenge, blocks)
	planning_trajectory.show_prediction(predicted_result)
	var awards: Dictionary = predicted_result.awards
	var count := int(awards.time) + int(awards.road) + int(awards.brake) + int(awards.speed)
	var message := "Predicción: %.1f s · %d/4 medallas" % [float(predicted_result.elapsed), count] if predicted_result.finished else "Predicción: no llega a meta"
	if int(predicted_result.offroad_index) >= 0:
		message += " · SALE DE PISTA"
	planning_panel.show_prediction_status(message)

func _propose_auto_brake() -> void:
	if not planning_mode or planning_challenge == null:
		return
	var route_length := 0.0
	for i in range(1, planning_route.size()):
		route_length += planning_route[i - 1].distance_to(planning_route[i])
	var target_distance := route_length * (track.brake_zone_end - track.brake_zone_start) * 0.5
	var speed := planning_challenge.initial_velocity.length()
	var deceleration := CarPhysics.BRAKE_DECEL
	var stopping_distance := speed * speed / (2.0 * deceleration)
	var coast_time := maxf((target_distance - stopping_distance) / maxf(speed, 0.001), 0.0)
	planning_panel.apply_auto_brake(speed, deceleration, target_distance, coast_time)

func _on_prediction_submitted(guess: Vector2) -> void:
	if not planning_mode:
		return
	planning_panel.show_result(planning_challenge, guess)
	planning_markers.reveal(guess, planning_challenge.stopping_point)
	audio.pitch_scale = clampf(1.5 - planning_challenge.error_to(guess) * 0.25, 0.6, 1.5)
	audio.play()
	_spawn_particles(planning_challenge.stopping_point)

func _drive_from_plan() -> void:
	planning_mode = false
	_start_drive(planning_panel)

func _cancel_planning() -> void:
	planning_mode = false
	_transition_panels(planning_panel, editor_panel)
	planning_markers.clear()
	planning_trajectory.clear()
	_update_ghost()

func _start_drive(source: Control = null) -> void:
	var result := TrackValidator.validate(track)
	if not result.ok:
		_invalid_action(result.message)
		return
	if track.brake_zone_start >= track.brake_zone_end:
		_invalid_action("La zona de frenado debe tener inicio y final distintos.")
		return
	_clear_race_feedback()
	race_effects_root.visible = true
	planned_run = source == planning_panel
	plan_comparison_shown = false
	prediction_error_label.visible = false
	planned_duration = 0.0
	if planned_run:
		for block in planning_panel.blocks:
			planned_duration += float(maxi(1, roundi(float(block.duration) * 60.0))) / 60.0
		race_car.control_query = Callable(self, "_planned_controls_at")
	else:
		race_car.control_query = Callable()
		planning_trajectory.clear()
	car.visible = false
	race_mode = true
	_refresh_touch_controls()
	practice_mode = false
	last_checkpoint_snapshot.clear()
	_set_editor_floor_visible(false)
	for view in pieces_root.get_children():
		(view as TrackPieceView).land()
	decorations.rebuild(track)
	vector_arrows.visible = true
	_transition_panels(source if source != null else editor_panel, vector_panel)
	ghost.visible = false
	race_checkpoints = result.checkpoints
	race_surfaces.clear()
	for zone in track.surface_zones:
		var host := _piece_at_cell(zone.cell)
		if host != null:
			race_surfaces.append({"data": zone, "point": zone.anchor(host)})
	race_car.surface_query = Callable(self, "_surface_at_position")
	_load_best_splits()
	_begin_attempt(result.points)

func _begin_attempt(points: PackedVector2Array) -> void:
	closest_brake_gap = INF
	fall_outside_time = 0.0
	next_checkpoint_index = 0
	green_checkpoint_combo = 0
	pad_combo = 0
	last_brake_shake_msec = 0
	finish_label.visible = false
	near_miss_label.visible = false
	attempt = RaceAttempt.new()
	attempt.configure(points, track.brake_zone_start, track.brake_zone_end, track.medal_time_limit, track.target_finish_speed, track.finish_speed_tolerance)
	road_limits.configure(track)
	race_car.begin(points)
	if planned_run and planning_challenge != null:
		var direction := planning_challenge.initial_velocity.normalized()
		race_car.physics.reset(planning_challenge.initial_position, atan2(direction.x, -direction.y))
		race_car.physics.velocity = planning_challenge.initial_velocity
		race_car._update_pose()
		planning_trajectory.start_real(race_car.physics.position)
		plan_comparison_shown = false
		prediction_error_label.visible = false
	vector_arrows.show_state(race_car.physics)
	attempt.record_start(race_car.physics)
	ghost_car.replay(previous_positions, previous_headings)
	vector_panel.set_practice(practice_mode)
	vector_panel.show_attempt(attempt)

func _planned_controls_at(elapsed: float) -> Dictionary:
	var tick := floori(elapsed * 60.0 + 0.0001)
	var end_tick := 0
	for block in planning_panel.blocks:
		end_tick += maxi(1, roundi(float(block.duration) * 60.0))
		if tick < end_tick:
			var kind := int(block.kind)
			return {
				"throttle": clampf(float(block.acceleration) / CarPhysics.DRIVE_ACCEL, 0.0, 1.0) if kind == PlanningPanel.ControlKind.ACCELERATE else 0.0,
				"brake": kind == PlanningPanel.ControlKind.BRAKE,
				"brake_strength": clampf(float(block.acceleration) / CarPhysics.BRAKE_DECEL, 0.0, 1.0),
				"steering": 0.0,
				"drifting": false,
			}
	return {"throttle": 0.0, "brake": false, "brake_strength": 1.0, "steering": 0.0, "drifting": false}

func _surface_at_position(point: Vector2) -> SurfaceZoneData:
	var nearest: SurfaceZoneData
	var nearest_distance := INF
	for entry in race_surfaces:
		var data: SurfaceZoneData = entry.data
		var distance := point.distance_squared_to(entry.point)
		if distance <= data.radius * data.radius and distance < nearest_distance:
			nearest = data
			nearest_distance = distance
	return nearest

func _on_surface_entered(zone: SurfaceZoneData) -> void:
	if not race_mode or falling:
		return
	var point := race_car.physics.position
	match zone.kind:
		SurfaceZoneData.Kind.BOOST:
			pad_combo += 1
			race_car.surface_squash()
			_spawn_surface_particles(point, zone.direction(), UITheme.CYAN, 18)
			ShakeService.shake(0.045, 0.09)
			audio.pitch_scale = 0.92 + float(pad_combo) * 0.14
			audio.play()
		SurfaceZoneData.Kind.OIL:
			pad_combo = 0
			_spawn_wheel_surface_particles(UITheme.MAGENTA, 8)
		SurfaceZoneData.Kind.SAND:
			pad_combo = 0
			_spawn_wheel_surface_particles(UITheme.GOLD, 10)

func _spawn_wheel_surface_particles(color: Color, count_per_wheel: int) -> void:
	var trail_direction := -race_car.physics.velocity.normalized()
	for side in [-1.0, 1.0]:
		var wheel_position := race_car.to_global(Vector3(side * 0.17, 0.10, 0.20))
		_spawn_surface_particles(Vector2(wheel_position.x, wheel_position.z), trail_direction, color, count_per_wheel)

func _spawn_surface_particles(point: Vector2, planar_direction: Vector2, color: Color, count: int) -> void:
	var particles := CPUParticles3D.new()
	particles.amount = count
	particles.lifetime = 0.42
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.local_coords = false
	particles.direction = Vector3(planar_direction.x, 0.4, planar_direction.y).normalized()
	particles.spread = 30.0
	particles.initial_velocity_min = 0.5
	particles.initial_velocity_max = 1.6
	particles.gravity = Vector3(0.0, -1.0, 0.0)
	particles.position = Vector3(point.x, 0.12, point.y)
	var square := BoxMesh.new()
	square.size = Vector3(0.045, 0.025, 0.045)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	square.material = material
	particles.mesh = square
	race_effects_root.add_child(particles)
	particles.emitting = true
	get_tree().create_timer(0.7, true, false, true).timeout.connect(particles.queue_free)

func _on_car_advanced(state: CarPhysics, braking: bool) -> void:
	if not race_mode or attempt == null or falling:
		return
	var previous_progress := attempt.progress
	var tick_seconds := 1.0 / float(Engine.physics_ticks_per_second)
	attempt.observe(state, braking, tick_seconds, road_limits.distance_to_road(state.position))
	if road_limits.distance_for_road_rule(state.position) > TrackPieceData.ROAD_HALF_WIDTH + TrackRoadLimits.MARGIN:
		fall_outside_time += tick_seconds
	else:
		fall_outside_time = 0.0
	if planned_run:
		planning_trajectory.append_real(state.position, attempt.elapsed)
	while next_checkpoint_index < race_checkpoints.size():
		var checkpoint: Dictionary = race_checkpoints[next_checkpoint_index]
		if previous_progress >= checkpoint.progress or attempt.progress < checkpoint.progress or attempt.distance_to_road > TrackPieceData.ROAD_HALF_WIDTH:
			break
		_activate_checkpoint(checkpoint)
		next_checkpoint_index += 1
	if braking and state.velocity.length() > 0.4:
		closest_brake_gap = minf(closest_brake_gap, maxf(maxf(attempt.zone_start - attempt.progress, attempt.progress - attempt.zone_end), 0.0))
		var now := Time.get_ticks_msec()
		if state.acceleration.length() >= 4.3 and state.velocity.length() > 1.5 and now - last_brake_shake_msec > 280:
			ShakeService.shake(0.025, 0.08)
			last_brake_shake_msec = now
	ghost_car.advance()
	vector_panel.show_attempt(attempt)
	if fall_outside_time >= TrackRoadLimits.COYOTE_SECONDS:
		if planned_run:
			_show_plan_comparison()
		_start_fall()
		return
	if attempt.finished:
		race_car.end_drive()
		ghost_car.stop()
		if planned_run:
			_show_plan_comparison()
		_celebrate_finish(state.position)
	elif planned_run and attempt.elapsed >= planned_duration - 0.0001:
		race_car.end_drive()
		_show_plan_comparison()

func _show_plan_comparison() -> void:
	if plan_comparison_shown or predicted_result.is_empty():
		return
	plan_comparison_shown = true
	planning_trajectory.append_real(race_car.physics.position, attempt.elapsed, true)
	var maximum := planning_trajectory.maximum_error(predicted_result)
	prediction_error_label.text = "¡PREDICCIÓN PERFECTA!" if maximum < 0.1 else "ERROR MÁXIMO: %.2f CELDAS" % maximum
	prediction_error_label.visible = true
	prediction_error_label.pivot_offset = prediction_error_label.size * 0.5
	prediction_error_label.scale = Vector2.ONE * 0.65
	prediction_error_label.modulate.a = 0.0
	var pop := create_tween().set_parallel(true)
	pop.tween_property(prediction_error_label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(prediction_error_label, "modulate:a", 1.0, 0.18)

func _activate_checkpoint(checkpoint: Dictionary) -> void:
	var data: CheckpointData = checkpoint.data
	last_checkpoint_snapshot = {
		"position": race_car.physics.position,
		"heading": race_car.physics.heading,
		"progress": attempt.progress,
		"elapsed": attempt.elapsed,
		"time_limit": attempt.time_limit + data.bonus_seconds,
		"next_index": next_checkpoint_index + 1,
	}
	var key := "%d,%d" % [data.host_cell.x, data.host_cell.y]
	var previous_best := float(best_splits.get(key, INF))
	var better := attempt.elapsed < previous_best
	green_checkpoint_combo = green_checkpoint_combo + 1 if better else 0
	var split_text := "NUEVO MEJOR" if is_inf(previous_best) else "%+.2f s" % (attempt.elapsed - previous_best)
	vector_panel.show_checkpoint_split(split_text, better)
	audio.pitch_scale = 1.0 + 0.12 * float(green_checkpoint_combo) if better else 0.72
	audio.play()
	if better and not practice_mode:
		best_splits[key] = attempt.elapsed
		_save_best_splits()
	attempt.time_limit += data.bonus_seconds
	vector_panel.show_checkpoint_bonus(data.bonus_seconds)
	for view in checkpoints_root.get_children():
		if (view as CheckpointView).host_cell == data.host_cell:
			(view as CheckpointView).activate()
			break
	_spawn_confetti(checkpoint.point)
	ShakeService.shake(0.045, 0.09)
	checkpoint_hitstop_generation += 1
	var this_hitstop := checkpoint_hitstop_generation
	Engine.time_scale = 0.18
	get_tree().create_timer(0.05, true, false, true).timeout.connect(func() -> void:
		if this_hitstop == checkpoint_hitstop_generation:
			Engine.time_scale = 1.0
	)

func _split_track_key() -> String:
	var signature := track.title
	for piece in track.pieces:
		signature += ":%d,%d,%d,%d" % [piece.cell.x, piece.cell.y, piece.kind, piece.rotation]
	for checkpoint in track.checkpoints:
		signature += ":cp%d,%d" % [checkpoint.host_cell.x, checkpoint.host_cell.y]
	return signature.md5_text()

func _load_best_splits() -> void:
	best_splits.clear()
	var config := ConfigFile.new()
	if config.load("user://checkpoint_splits.cfg") != OK:
		return
	var section := _split_track_key()
	if not config.has_section(section):
		return
	for key in config.get_section_keys(section):
		best_splits[key] = config.get_value(section, key)

func _save_best_splits() -> void:
	var config := ConfigFile.new()
	config.load("user://checkpoint_splits.cfg")
	var section := _split_track_key()
	for key in best_splits:
		config.set_value(section, key, best_splits[key])
	config.save("user://checkpoint_splits.cfg")

func _start_fall() -> void:
	checkpoint_hitstop_generation += 1
	falling = true
	fall_generation += 1
	var this_fall := fall_generation
	var was_close := attempt.route_length - attempt.progress <= 1.5 or (best_progress > 0.0 and attempt.progress >= best_progress - 0.35)
	best_progress = maxf(best_progress, attempt.progress)
	fall_label.text = "¡TE CAÍSTE!\nCASI · nuevo récord" if was_close and attempt.progress >= best_progress else "¡TE CAÍSTE!\nCASI" if was_close else "¡TE CAÍSTE!"
	fall_label.visible = true
	fall_label.pivot_offset = fall_label.size * 0.5
	fall_label.scale = Vector2.ONE * 0.68
	fall_label.modulate.a = 0.0
	var pop := create_tween().set_parallel(true)
	pop.tween_property(fall_label, "scale", Vector2.ONE, UITheme.BOUNCE_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(fall_label, "modulate:a", 1.0, 0.08)
	race_car.start_fall()
	ghost_car.stop()
	vector_arrows.visible = false
	ShakeService.shake(0.18, 0.16)
	Engine.time_scale = 0.45
	get_tree().create_timer(0.30, true, false, true).timeout.connect(func() -> void:
		if this_fall == fall_generation:
			Engine.time_scale = 1.0
	)
	get_tree().create_timer(0.70, true, false, true).timeout.connect(func() -> void:
		if this_fall == fall_generation and race_mode and falling:
			_restart_attempt()
	)

func _celebrate_finish(point: Vector2) -> void:
	var awards := {"time": false, "road": false, "brake": false, "speed": false} if practice_mode else attempt.medals()
	var count := int(awards.time) + int(awards.road) + int(awards.brake) + int(awards.speed)
	audio.pitch_scale = 0.8 + 0.13 * count
	audio.play()
	_spawn_confetti(point)
	finish_label.text = "¡META! · PRÁCTICA" if practice_mode else "¡META!"
	finish_label.visible = true
	finish_label.pivot_offset = finish_label.size * 0.5
	finish_label.scale = Vector2.ONE * 0.55
	finish_label.modulate.a = 0.0
	var title_tween := create_tween().set_parallel(true)
	title_tween.tween_property(finish_label, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	title_tween.tween_property(finish_label, "modulate:a", 1.0, 0.08)
	var misses := PackedStringArray()
	if not practice_mode and not awards.time and attempt.elapsed - attempt.time_limit <= 1.0:
		misses.append("TIEMPO +%.2f s" % (attempt.elapsed - attempt.time_limit))
	if not practice_mode and not awards.brake and closest_brake_gap > 0.0 and closest_brake_gap <= 0.75:
		misses.append("FRENADA a %.1f celdas de la zona" % closest_brake_gap)
	if not practice_mode and not awards.speed:
		var speed_gap := absf(attempt.finish_speed - attempt.target_speed) - attempt.speed_tolerance
		if speed_gap <= 0.5:
			misses.append("VELOCIDAD a %.2f celdas/s del objetivo" % speed_gap)
	near_miss_label.text = "CASI · " + "  ·  ".join(misses) if not misses.is_empty() else ""
	near_miss_label.visible = not misses.is_empty()
	near_miss_label.modulate.a = 0.0
	if near_miss_label.visible:
		create_tween().tween_property(near_miss_label, "modulate:a", 1.0, 0.25)
	vector_panel.scale = Vector2(0.96, 1.04)
	create_tween().tween_property(vector_panel, "scale", Vector2.ONE, UITheme.BOUNCE_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ShakeService.shake(0.10, 0.12)
	var this_finish := fall_generation
	Engine.time_scale = 0.14
	get_tree().create_timer(0.08, true, false, true).timeout.connect(func() -> void:
		if this_finish == fall_generation:
			Engine.time_scale = 1.0
	)

func _spawn_confetti(point: Vector2) -> void:
	var colors := [UITheme.GOLD, UITheme.CYAN, UITheme.MAGENTA]
	for color in colors:
		var particles := CPUParticles3D.new()
		particles.amount = 10
		particles.lifetime = 0.7
		particles.one_shot = true
		particles.explosiveness = 1.0
		particles.direction = Vector3.UP
		particles.spread = 75.0
		particles.initial_velocity_min = 1.2
		particles.initial_velocity_max = 2.5
		particles.gravity = Vector3(0.0, -4.0, 0.0)
		particles.position = Vector3(point.x, 0.15, point.y)
		var square := BoxMesh.new()
		square.size = Vector3(0.045, 0.018, 0.09)
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		square.material = material
		particles.mesh = square
		race_effects_root.add_child(particles)
		particles.emitting = true
		get_tree().create_timer(1.0, true, false, true).timeout.connect(particles.queue_free)

func _archive_attempt() -> void:
	if attempt != null and attempt.positions.size() > 1:
		previous_positions = attempt.positions.duplicate()
		previous_headings = attempt.headings.duplicate()

func _restart_attempt(force_start: bool = false) -> void:
	if not race_mode:
		return
	if force_start:
		last_checkpoint_snapshot.clear()
	practice_mode = not last_checkpoint_snapshot.is_empty()
	checkpoint_hitstop_generation += 1
	falling = false
	fall_generation += 1
	Engine.time_scale = 1.0
	fall_label.visible = false
	vector_arrows.visible = true
	_archive_attempt()
	race_car.end_drive()
	var result := TrackValidator.validate(track)
	_begin_attempt(result.points)
	if practice_mode:
		_restore_checkpoint_snapshot()

func _restore_checkpoint_snapshot() -> void:
	var state := race_car.physics
	state.position = last_checkpoint_snapshot.position
	state.velocity = Vector2.ZERO
	state.acceleration = Vector2.ZERO
	state.heading = last_checkpoint_snapshot.heading
	state.lateral_speed = 0.0
	state.reverse_pause_remaining = 0.0
	state.reverse_engaged = false
	race_car.position = Vector3(state.position.x, 0.0, state.position.y)
	race_car.rotation.y = -state.heading
	attempt.progress = last_checkpoint_snapshot.progress
	attempt.elapsed = last_checkpoint_snapshot.elapsed
	attempt.time_limit = last_checkpoint_snapshot.time_limit
	next_checkpoint_index = last_checkpoint_snapshot.next_index
	attempt.positions.clear()
	attempt.headings.clear()
	attempt.record_start(state)
	vector_arrows.show_state(state)
	vector_panel.show_state(state)
	vector_panel.show_attempt(attempt)

func _forget_ghost() -> void:
	previous_positions.clear()
	previous_headings.clear()
	ghost_car.stop()
	planning_markers.clear()
	best_progress = 0.0

func _exit_drive() -> void:
	_clear_race_feedback()
	race_car.surface_query = Callable()
	race_car.control_query = Callable()
	planned_run = false
	prediction_error_label.visible = false
	planning_trajectory.clear()
	race_surfaces.clear()
	r_held = false
	practice_mode = false
	last_checkpoint_snapshot.clear()
	checkpoint_hitstop_generation += 1
	falling = false
	fall_generation += 1
	Engine.time_scale = 1.0
	fall_label.visible = false
	_archive_attempt()
	race_car.end_drive()
	ghost_car.stop()
	race_mode = false
	_refresh_touch_controls()
	_set_editor_floor_visible(true)
	vector_arrows.visible = false
	_transition_panels(vector_panel, editor_panel)
	planning_markers.clear()
	_update_ghost()
	_show_validation()

func _clear_race_feedback() -> void:
	for label in [finish_label, near_miss_label, fall_label, prediction_error_label]:
		label.visible = false
		label.text = ""
	vector_panel.clear_feedback()
	race_effects_root.visible = false
	for effect in race_effects_root.get_children():
		race_effects_root.remove_child(effect)
		effect.queue_free()

func _set_editor_floor_visible(show: bool) -> void:
	editor_ground.visible = show
	editor_platform.visible = show
	editor_grid.visible = show
