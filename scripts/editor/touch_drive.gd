class_name TouchDrive
extends Node2D

const PAD_SIZE := Vector2(110, 80)
const GAP := 10.0

var left: TouchScreenButton
var right: TouchScreenButton
var accelerate: TouchScreenButton
var brake: TouchScreenButton
var drift: TouchScreenButton

func _ready() -> void:
	left = _add_pad("◀", UITheme.CYAN)
	right = _add_pad("▶", UITheme.CYAN)
	accelerate = _add_pad("Acelerar", UITheme.GOLD)
	brake = _add_pad("Freno", UITheme.MAGENTA)
	drift = _add_pad("Derrape", UITheme.CYAN)
	get_viewport().size_changed.connect(_layout)
	_layout()
	hide()

func pressed(button: TouchScreenButton) -> bool:
	return visible and button.is_pressed()

func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	var margin := Vector2(28, 22)
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.screen_get_size()
	var scale_to_view := view / Vector2(screen.max(Vector2i.ONE))
	var leading := margin + Vector2(safe.position) * scale_to_view if OS.has_feature("mobile") else margin
	var trailing := margin + Vector2(screen - safe.end).max(Vector2.ZERO) * scale_to_view if OS.has_feature("mobile") else margin
	var y := view.y - trailing.y - PAD_SIZE.y * 0.5
	var step := PAD_SIZE.x + GAP
	left.position = Vector2(leading.x + PAD_SIZE.x * 0.5, y)
	right.position = left.position + Vector2(step, 0.0)
	accelerate.position = Vector2(view.x - trailing.x - PAD_SIZE.x * 0.5, y)
	brake.position = accelerate.position - Vector2(step, 0.0)
	drift.position = brake.position - Vector2(step, 0.0)

func _add_pad(title: String, accent: Color) -> TouchScreenButton:
	var pad := TouchScreenButton.new()
	var hit := RectangleShape2D.new()
	hit.size = PAD_SIZE
	pad.shape = hit
	add_child(pad)
	var plate := Panel.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.position = -PAD_SIZE * 0.5
	plate.size = PAD_SIZE
	var resting := UITheme._button_style(UITheme.BACKGROUND.lerp(accent, 0.22), accent)
	var held := UITheme._button_style(accent, UITheme.INK)
	plate.add_theme_stylebox_override("panel", resting)
	pad.add_child(plate)
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", UITheme.INK)
	label.add_theme_font_size_override("font_size", 18)
	plate.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.pressed.connect(func() -> void:
		plate.add_theme_stylebox_override("panel", held)
		label.add_theme_color_override("font_color", UITheme.BACKGROUND)
	)
	pad.released.connect(func() -> void:
		plate.add_theme_stylebox_override("panel", resting)
		label.add_theme_color_override("font_color", UITheme.INK)
	)
	return pad
