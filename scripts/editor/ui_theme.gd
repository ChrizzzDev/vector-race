class_name UITheme
extends RefCounted

# Cinco colores base para toda la interfaz.
const BACKGROUND := Color("17142d")
const INK := Color("fff6e7")
const CYAN := Color("67e9ef")
const MAGENTA := Color("ff78ac")
const GOLD := Color("ffcf62")

const BUTTON_RADIUS := 13
const PANEL_PADDING := 15.0
const HOVER_DURATION := 0.10
const BOUNCE_DURATION := 0.18
const PANEL_DURATION := 0.24
const TIMER_FONT_SIZE := 38
const SMALL_FONT_SIZE := 12

static func panel_color() -> Color:
	return Color("30264a")

static func muted_color() -> Color:
	return INK.darkened(0.38)

static func error_color() -> Color:
	return MAGENTA.lerp(Color.RED, 0.55)

static func success_color() -> Color:
	return CYAN.lerp(Color.GREEN, 0.38)

static func numeric_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["DejaVu Sans Mono", "Noto Sans Mono", "monospace"])
	return font

static func make_inset_style() -> StyleBoxFlat:
	var style := _button_style(BACKGROUND, CYAN.darkened(0.55))
	style.set_corner_radius_all(9)
	return style

static func make_panel_style(padding: float = PANEL_PADDING) -> StyleBoxFlat:
	var style := _button_style(panel_color(), Color("7966a5"))
	style.set_corner_radius_all(17)
	style.border_width_bottom = 4
	style.shadow_color = Color(0.06, 0.03, 0.12, 0.55)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 3)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style

static func make_theme() -> Theme:
	var result := Theme.new()
	var body := SystemFont.new()
	body.font_names = PackedStringArray(["Noto Sans", "DejaVu Sans", "Arial"])
	var numbers := numeric_font()
	result.default_font = body
	result.default_font_size = 15
	result.set_font("font", "Label", body)
	result.set_font("font", "Button", body)
	result.set_font("font", "OptionButton", body)
	result.set_font("font", "LineEdit", numbers)
	result.set_font("font", "SpinBox", numbers)
	for type_name in ["Label", "Button", "OptionButton", "LineEdit", "SpinBox"]:
		result.set_color("font_color", type_name, INK)
	result.set_color("font_hover_color", "Button", INK)
	result.set_color("font_pressed_color", "Button", BACKGROUND)
	result.set_color("font_hover_color", "OptionButton", INK)
	result.set_color("font_pressed_color", "OptionButton", BACKGROUND)
	result.set_stylebox("normal", "Button", _button_style(panel_color(), CYAN.darkened(0.4)))
	result.set_stylebox("hover", "Button", _button_style(panel_color().lightened(0.12), CYAN))
	result.set_stylebox("pressed", "Button", _button_style(CYAN, CYAN))
	result.set_stylebox("disabled", "Button", _button_style(BACKGROUND.lightened(0.1), muted_color()))
	var focus := _button_style(Color.TRANSPARENT, INK)
	focus.draw_center = false
	focus.set_border_width_all(3)
	focus.set_expand_margin_all(3.0)
	result.set_stylebox("focus", "Button", focus)
	for type_name in ["PanelContainer", "AcceptDialog", "PopupMenu"]:
		result.set_stylebox("panel", type_name, make_panel_style())
	result.set_stylebox("hover", "PopupMenu", _button_style(Color("4c3b6b"), CYAN))
	result.set_color("font_color", "PopupMenu", INK)
	result.set_color("font_hover_color", "PopupMenu", INK)
	result.set_constant("v_separation", "PopupMenu", 10)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		result.set_stylebox(state, "OptionButton", result.get_stylebox(state, "Button"))
	result.set_stylebox("normal", "LineEdit", _button_style(BACKGROUND, CYAN.darkened(0.45)))
	result.set_stylebox("focus", "LineEdit", _button_style(BACKGROUND, CYAN))
	result.set_stylebox("normal", "SpinBox", _button_style(BACKGROUND, CYAN.darkened(0.45)))
	result.set_stylebox("focus", "SpinBox", _button_style(BACKGROUND, CYAN))
	return result

static func _button_style(fill: Color, outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(2)
	style.border_width_bottom = 4
	style.set_corner_radius_all(BUTTON_RADIUS)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style
