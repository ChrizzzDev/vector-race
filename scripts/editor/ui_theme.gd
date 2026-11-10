class_name UITheme
extends RefCounted

const DISPLAY_FONT := preload("res://assets/ui/LilitaOne-Regular.ttf")
const BACKGROUND := Color("20153c")
const OUTLINE := Color("1b122d")
const INK := Color("fff8e9")
const PAPER := Color("fff0cc")
const CYAN := Color("67e9ef")
const MAGENTA := Color("ff78ac")
const GOLD := Color("ffcf62")
const BLUE := Color("5cccff")
const LIME := Color("a7e554")
const LILAC := Color("d6a7ff")
const CORAL := Color("ff8395")
const NEUTRAL := Color("e5dcfa")

const PANEL_PADDING := 15.0
const HOVER_DURATION := 0.10
const BOUNCE_DURATION := 0.18
const PANEL_DURATION := 0.24
const TIMER_FONT_SIZE := 46
const SMALL_FONT_SIZE := 12

static func muted_color() -> Color:
	return Color("dbcaee")

static func error_color() -> Color:
	return CORAL

static func success_color() -> Color:
	return LIME

static func numeric_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["DejaVu Sans Mono", "Noto Sans Mono", "monospace"])
	return font

static func badge(caption: String, fill: Color, font_size: int = 20) -> PanelContainer:
	var plate := PanelContainer.new()
	var style := button_plate(fill)
	style.set_corner_radius_all(10)
	style.content_margin_top = 3.0
	style.content_margin_bottom = 6.0
	plate.add_theme_stylebox_override("panel", style)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", DISPLAY_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", OUTLINE)
	plate.add_child(label)
	return plate

static func make_inset_style() -> StyleBoxFlat:
	var style := _button_style(BACKGROUND, Color("7959b2"))
	style.set_corner_radius_all(9)
	style.border_width_bottom = 3
	return style

static func make_panel_style(padding: float = PANEL_PADDING, fill: Color = Color("452e76")) -> StyleBoxFlat:
	var style := _button_style(fill, OUTLINE)
	style.set_corner_radius_all(19)
	style.set_border_width_all(4)
	style.border_width_bottom = 7
	style.shadow_color = Color(0.08, 0.04, 0.16, 0.55)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 4)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style

static func focus_ring() -> StyleBoxFlat:
	var focus := _button_style(Color.TRANSPARENT, Color.WHITE)
	focus.draw_center = false
	focus.set_border_width_all(3)
	focus.set_expand_margin_all(3.0)
	return focus

static func button_plate(fill: Color, pressed: bool = false) -> StyleBoxFlat:
	var style := _button_style(fill, OUTLINE)
	style.border_width_bottom = 3 if pressed else 6
	style.content_margin_top = 7.0 if pressed else 5.0
	style.content_margin_bottom = 5.0 if pressed else 7.0
	return style

static func accent_button(button: Button, fill: Color) -> void:
	button.add_theme_stylebox_override("normal", button_plate(fill))
	button.add_theme_stylebox_override("hover", button_plate(fill.lightened(0.19)))
	button.add_theme_stylebox_override("pressed", button_plate(fill.darkened(0.12), true))
	button.add_theme_stylebox_override("focus", focus_ring())

static func make_theme() -> Theme:
	var result := Theme.new()
	var body := SystemFont.new()
	body.font_names = PackedStringArray(["Noto Sans", "DejaVu Sans", "Arial"])
	var numbers := numeric_font()
	result.default_font = body
	result.default_font_size = 15
	result.set_font("font", "Button", DISPLAY_FONT)
	result.set_font("font", "MenuButton", DISPLAY_FONT)
	result.set_font("font", "OptionButton", DISPLAY_FONT)
	result.set_font("font", "LineEdit", numbers)
	result.set_font("font", "SpinBox", numbers)
	for type_name in ["Label", "LineEdit", "SpinBox"]:
		result.set_color("font_color", type_name, INK)
	for type_name in ["Button", "OptionButton", "MenuButton", "CheckButton"]:
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			result.set_color(state, type_name, OUTLINE)
		result.set_color("font_disabled_color", type_name, INK)
		result.set_stylebox("normal", type_name, button_plate(NEUTRAL))
		result.set_stylebox("hover", type_name, button_plate(NEUTRAL.lightened(0.45)))
		result.set_stylebox("pressed", type_name, button_plate(NEUTRAL.darkened(0.12), true))
		result.set_stylebox("disabled", type_name, button_plate(Color("61527e")))
		result.set_stylebox("focus", type_name, focus_ring())
	for type_name in ["PanelContainer", "AcceptDialog", "PopupMenu"]:
		result.set_stylebox("panel", type_name, make_panel_style())
	result.set_stylebox("hover", "PopupMenu", _button_style(Color("684a96"), LILAC))
	result.set_color("font_color", "PopupMenu", INK)
	result.set_color("font_hover_color", "PopupMenu", INK)
	result.set_color("font_outline_color", "PopupMenu", OUTLINE)
	result.set_constant("v_separation", "PopupMenu", 10)
	result.set_constant("modulate_arrow", "OptionButton", 1)
	result.set_stylebox("normal", "LineEdit", make_inset_style())
	result.set_stylebox("focus", "LineEdit", focus_ring())
	result.set_stylebox("read_only", "LineEdit", make_inset_style())
	return result

static func _button_style(fill: Color, outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(3)
	style.set_corner_radius_all(13)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 5
	style.content_margin_bottom = 7
	return style
