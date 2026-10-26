class_name CutPanel
extends PanelContainer

func _ready() -> void:
	var padding := StyleBoxEmpty.new()
	padding.content_margin_left = UITheme.PANEL_PADDING
	padding.content_margin_right = UITheme.PANEL_PADDING
	padding.content_margin_top = UITheme.PANEL_PADDING
	padding.content_margin_bottom = UITheme.PANEL_PADDING
	add_theme_stylebox_override("panel", padding)
	resized.connect(queue_redraw)

func _draw() -> void:
	var cut := minf(UITheme.PANEL_CUT, minf(size.x, size.y) * 0.2)
	var outline := PackedVector2Array([
		Vector2(0, 0), Vector2(size.x - cut, 0), Vector2(size.x, cut),
		Vector2(size.x, size.y), Vector2(cut, size.y), Vector2(0, size.y - cut)
	])
	draw_colored_polygon(outline, UITheme.panel_color())
	var edge := outline.duplicate()
	edge.append(outline[0])
	draw_polyline(edge, UITheme.CYAN.darkened(0.55), 2.0, true)
