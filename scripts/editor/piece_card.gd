class_name PieceCard
extends Button

var piece_kind := TrackPieceData.Kind.STRAIGHT
var hotkey := 1
var title := "Recta"
var selected_visual := false
var hovering := false

func _ready() -> void:
	custom_minimum_size = Vector2(116, 98)
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(func() -> void: hovering = true; queue_redraw())
	mouse_exited.connect(func() -> void: hovering = false; queue_redraw())

func set_selected_visual(value: bool) -> void:
	selected_visual = value
	queue_redraw()

func _draw() -> void:
	var border := UITheme.GOLD if selected_visual else UITheme.CYAN if hovering else UITheme.CYAN.darkened(0.55)
	var fill := UITheme.BACKGROUND.lightened(0.08 if selected_visual else 0.04)
	var outline := PackedVector2Array([
		Vector2(0, 0), Vector2(size.x - 12, 0), Vector2(size.x, 12),
		Vector2(size.x, size.y), Vector2(0, size.y)
	])
	draw_colored_polygon(outline, fill)
	var edge := outline.duplicate()
	edge.append(outline[0])
	draw_polyline(edge, border, 3.0 if selected_visual else 2.0, true)
	var font := get_theme_default_font()
	draw_string(font, Vector2(9, 19), str(hotkey), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UITheme.GOLD)
	if piece_kind < 0:
		draw_line(Vector2(42, 35), Vector2(76, 65), UITheme.MAGENTA, 8, true)
		draw_line(Vector2(76, 35), Vector2(42, 65), UITheme.MAGENTA, 8, true)
	else:
		_draw_path_icon()
	draw_string(font, Vector2(8, 89), title, HORIZONTAL_ALIGNMENT_CENTER, int(size.x - 16), 13, UITheme.INK)

func _draw_path_icon() -> void:
	var path := TrackPieceData.new(piece_kind, Vector2i.ZERO).curve()
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for i in range(path.point_count):
		var point := path.get_point_position(i)
		minimum = minimum.min(point)
		maximum = maximum.max(point)
	var midpoint := (minimum + maximum) * 0.5
	var span := maximum - minimum
	var factor := minf(70.0 / maxf(span.x, 0.2), 38.0 / maxf(span.y, 0.2))
	var points := PackedVector2Array()
	for i in range(path.point_count):
		points.append(Vector2(58, 51) + (path.get_point_position(i) - midpoint) * factor)
	draw_polyline(points, UITheme.muted_color(), 13, true)
	draw_polyline(points, UITheme.CYAN if piece_kind != TrackPieceData.Kind.FINISH else UITheme.GOLD, 4, true)
	draw_circle(points[0], 4, UITheme.MAGENTA)
