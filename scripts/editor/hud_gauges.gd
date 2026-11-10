class_name HudGauges
extends Control

var target_speed := 0.0
var target_acceleration := 0.0
var shown_speed := 0.0
var shown_acceleration := 0.0
var speed_value := 0.0
var panel_style := UITheme.make_panel_style(0, UITheme.PAPER)
var well_style := _acceleration_well()
var fill_style := _acceleration_fill()

func _acceleration_well() -> StyleBoxFlat:
	var style := UITheme.button_plate(UITheme.NEUTRAL)
	style.set_border_width_all(3)
	return style

func _acceleration_fill() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("9c51d2")
	style.set_corner_radius_all(8)
	return style

func _ready() -> void:
	custom_minimum_size = Vector2(340, 234)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_state(state: CarPhysics) -> void:
	speed_value = state.velocity.length()
	target_speed = clampf(speed_value / CarPhysics.MAX_SPEED, 0.0, 1.0)
	target_acceleration = clampf(state.acceleration.length() / CarPhysics.TIRE_GRIP, 0.0, 1.0)

func _process(delta: float) -> void:
	var smoothing := 1.0 - exp(-12.0 * delta)
	shown_speed = lerpf(shown_speed, target_speed, smoothing)
	shown_acceleration = lerpf(shown_acceleration, target_acceleration, smoothing)
	queue_redraw()

func _draw() -> void:
	draw_style_box(panel_style, Rect2(3, 3, 331, 224))
	var center := Vector2(109, 106)
	var start := PI * 0.75
	var sweep := PI * 1.5
	var finish := start + sweep * shown_speed
	draw_arc(center, 61, start, start + sweep, 48, UITheme.OUTLINE, 20, true)
	draw_arc(center, 61, start, start + sweep, 48, Color("b2a5c6"), 12, true)
	if shown_speed > 0.01:
		draw_arc(center, 61, start, finish, 48, Color("238bd0"), 12, true)
	var tip := center + Vector2(cos(finish), sin(finish)) * 49.0
	draw_line(center, tip, UITheme.OUTLINE, 10, true)
	draw_line(center, tip, UITheme.CORAL, 5, true)
	draw_circle(center, 11, UITheme.OUTLINE, true, -1.0, true)
	draw_circle(center, 6, UITheme.GOLD, true, -1.0, true)
	var bar := Rect2(238, 38, 33, 115)
	draw_style_box(well_style, bar)
	var inner := bar.grow(-6)
	var fill_height := inner.size.y * clampf(shown_acceleration, 0.0, 1.0)
	if fill_height > 1.0:
		var fill := Rect2(Vector2(inner.position.x, inner.end.y - fill_height), Vector2(inner.size.x, fill_height))
		draw_style_box(fill_style, fill)
	var font := UITheme.DISPLAY_FONT
	draw_string(font, Vector2(44, 177), "%.1f" % speed_value, HORIZONTAL_ALIGNMENT_CENTER, 130, 39, UITheme.OUTLINE)
	draw_string(font, Vector2(34, 204), "CELDAS/S", HORIZONTAL_ALIGNMENT_CENTER, 150, 18, UITheme.OUTLINE)
	draw_string(font, Vector2(186, 190), "ACELERACIÓN", HORIZONTAL_ALIGNMENT_CENTER, 137, 17, UITheme.OUTLINE)
