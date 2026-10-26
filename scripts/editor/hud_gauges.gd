class_name HudGauges
extends Control

var speed_fraction := 0.0
var acceleration_fraction := 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(290, 142)

func show_state(state: CarPhysics) -> void:
	speed_fraction = clampf(state.velocity.length() / CarPhysics.MAX_SPEED, 0.0, 1.0)
	acceleration_fraction = clampf(state.acceleration.length() / CarPhysics.TIRE_GRIP, 0.0, 1.0)
	queue_redraw()

func _draw() -> void:
	var center := Vector2(70, 70)
	var start := PI * 0.75
	var sweep := PI * 1.5
	draw_arc(center, 48, start, start + sweep, 40, UITheme.muted_color(), 10, true)
	draw_arc(center, 48, start, start + sweep * speed_fraction, 40, UITheme.CYAN, 10, true)
	var needle_angle := start + sweep * speed_fraction
	draw_line(center, center + Vector2(cos(needle_angle), sin(needle_angle)) * 34, UITheme.INK, 3, true)
	draw_circle(center, 5, UITheme.MAGENTA)
	var bar := Rect2(160, 22, 24, 94)
	draw_rect(bar, UITheme.BACKGROUND)
	var fill_height := bar.size.y * acceleration_fraction
	draw_rect(Rect2(bar.position.x, bar.end.y - fill_height, bar.size.x, fill_height), UITheme.MAGENTA)
	draw_rect(bar, UITheme.muted_color(), false, 2)
	var font := get_theme_default_font()
	draw_string(font, Vector2(11, 139), "VELOCIDAD", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UITheme.CYAN)
	draw_string(font, Vector2(142, 139), "ACELERACIÓN", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UITheme.MAGENTA)
