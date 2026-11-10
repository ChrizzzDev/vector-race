class_name PieceCard
extends Button

var piece_kind := TrackPieceData.Kind.STRAIGHT
var shortcut_label := ""
var title := ""
var selected_visual := false
var hovering := false

func _ready() -> void:
	custom_minimum_size = Vector2(116, 98)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(func() -> void: hovering = true; queue_redraw())
	mouse_exited.connect(func() -> void: hovering = false; queue_redraw())

func set_selected_visual(value: bool) -> void:
	selected_visual = value
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size.x / 116.0, size.y / 98.0))
	var fill := UITheme.NEUTRAL
	if TrackEditorTools.SURFACE_KINDS.has(piece_kind):
		fill = UITheme.BLUE if piece_kind == TrackEditorTools.BOOST else UITheme.LILAC if piece_kind == TrackEditorTools.OIL else UITheme.PAPER
	elif piece_kind == TrackEditorTools.ERASE or piece_kind == TrackEditorTools.CHECKPOINT:
		fill = UITheme.CORAL if piece_kind == TrackEditorTools.ERASE else UITheme.LILAC
	if selected_visual:
		fill = UITheme.GOLD
	elif hovering:
		fill = fill.lightened(0.28)
	var plate := UITheme.button_plate(fill)
	plate.border_width_bottom = 8
	draw_style_box(plate, Rect2(0, 0, 116, 98))
	if has_focus():
		draw_style_box(UITheme.focus_ring(), Rect2(0, 0, 116, 98))
	var font := UITheme.DISPLAY_FONT
	if not shortcut_label.is_empty():
		draw_circle(Vector2(15, 15), 10, UITheme.OUTLINE, true, -1.0, true)
		draw_string(font, Vector2(5, 20), shortcut_label, HORIZONTAL_ALIGNMENT_CENTER, 20, 14, UITheme.INK)
	if TrackEditorTools.SURFACE_KINDS.has(piece_kind):
		_draw_surface_icon()
	elif piece_kind == TrackEditorTools.CHECKPOINT:
		draw_line(Vector2(36, 70), Vector2(36, 37), UITheme.OUTLINE, 5, true)
		draw_line(Vector2(80, 70), Vector2(80, 37), UITheme.OUTLINE, 5, true)
		draw_line(Vector2(36, 37), Vector2(80, 37), UITheme.OUTLINE, 5, true)
		draw_circle(Vector2(58, 37), 6, UITheme.MAGENTA)
	elif piece_kind == TrackEditorTools.ERASE:
		draw_line(Vector2(42, 35), Vector2(76, 65), UITheme.OUTLINE, 8, true)
		draw_line(Vector2(76, 35), Vector2(42, 65), UITheme.OUTLINE, 8, true)
	else:
		_draw_path_icon()
	var title_size := 13 if title.length() > 13 else 16
	draw_string(font, Vector2(6, 89), title, HORIZONTAL_ALIGNMENT_CENTER, 104, title_size, UITheme.OUTLINE)

func _draw_surface_icon() -> void:
	var center := Vector2(58, 51)
	var color := Color("216292") if piece_kind == TrackEditorTools.BOOST else Color("6a367f") if piece_kind == TrackEditorTools.OIL else Color("935b2d")
	draw_circle(center, 22, UITheme.INK, true, -1.0, true)
	if piece_kind == TrackEditorTools.BOOST:
		draw_line(center + Vector2(0, 12), center + Vector2(0, -9), color, 5, true)
		draw_colored_polygon(PackedVector2Array([center + Vector2(0, -17), center + Vector2(-10, -5), center + Vector2(10, -5)]), color)
	elif piece_kind == TrackEditorTools.OIL:
		draw_circle(center, 14, color)
		draw_arc(center - Vector2(4, 4), 7, PI, TAU, 16, UITheme.INK, 3, true)
	else:
		for x in range(4):
			for y in range(3):
				draw_circle(center + Vector2((x - 1.5) * 10, (y - 1) * 10), 2.2, color)

func _draw_path_icon() -> void:
	var piece := TrackPieceData.new(piece_kind, Vector2i.ZERO)
	var path := piece.curve()
	var wide := piece_kind == TrackPieceData.Kind.WIDE_CORNER
	var box_size := 46.0 if wide else 36.0
	var cell_scale := box_size / float(piece.footprint())
	var origin := Vector2(58.0 - box_size * 0.5, 52.0 - box_size * 0.5)
	draw_rect(Rect2(origin, Vector2.ONE * box_size), UITheme.OUTLINE.lightened(0.42), false, 1.0)
	if wide:
		draw_line(origin + Vector2(cell_scale, 0), origin + Vector2(cell_scale, box_size), UITheme.OUTLINE.lightened(0.48), 1.0)
		draw_line(origin + Vector2(0, cell_scale), origin + Vector2(box_size, cell_scale), UITheme.OUTLINE.lightened(0.48), 1.0)
	var points := PackedVector2Array()
	for i in range(path.point_count):
		points.append(origin + path.get_point_position(i) * cell_scale)
	draw_polyline(points, UITheme.OUTLINE, 13.0 if wide else 15.0, true)
	draw_polyline(points, UITheme.PAPER if piece_kind != TrackPieceData.Kind.FINISH else UITheme.GOLD, 3.0, true)
	if piece_kind == TrackPieceData.Kind.START:
		var center := origin + Vector2(0.5, 0.5) * cell_scale
		draw_line(center + Vector2(0, 7), center + Vector2(0, -5), UITheme.GOLD, 3.0, true)
		draw_colored_polygon(PackedVector2Array([center + Vector2(0, -10), center + Vector2(-6, -3), center + Vector2(6, -3)]), UITheme.GOLD)
	elif piece_kind == TrackPieceData.Kind.FINISH:
		var finish := origin + Vector2(0.5, 0.5) * cell_scale
		for row in range(2):
			for column in range(4):
				var tile := Rect2(finish + Vector2((column - 2) * 4.0, (row - 1) * 4.0), Vector2(4, 4))
				draw_rect(tile, Color.WHITE if (row + column) % 2 == 0 else UITheme.BACKGROUND)
