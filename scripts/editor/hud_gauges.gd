class_name HudGauges
extends Control

var target_speed := 0.0
var target_acceleration := 0.0
var shown_speed := 0.0
var shown_acceleration := 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(340, 234)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_state(state: CarPhysics) -> void:
	target_speed = clampf(state.velocity.length() / CarPhysics.MAX_SPEED, 0.0, 1.0)
	target_acceleration = clampf(state.acceleration.length() / CarPhysics.TIRE_GRIP, 0.0, 1.0)

func _process(delta: float) -> void:
	var smoothing := 1.0 - exp(-12.0 * delta)
	shown_speed = lerpf(shown_speed, target_speed, smoothing)
	shown_acceleration = lerpf(shown_acceleration, target_acceleration, smoothing)
	queue_redraw()

func _draw() -> void:
	var center := Vector2(104, 112)
	var start := PI * 0.75
	var sweep := PI * 1.5
	var finish := start + sweep * shown_speed
	draw_arc(center, 72, start, start + sweep, 48, UITheme.muted_color().darkened(0.35), 15, true)
	var glow := UITheme.CYAN
	glow.a = 0.14
	draw_arc(center, 72, start, finish, 48, glow, 31, true)
	glow.a = 0.36
	draw_arc(center, 72, start, finish, 48, glow, 22, true)
	draw_arc(center, 72, start, finish, 48, UITheme.CYAN, 12, true)
	var jitter := sin(Time.get_ticks_msec() * 0.035) * 0.025 * inverse_lerp(0.9, 1.0, shown_speed) if shown_speed > 0.9 else 0.0
	var needle_angle := finish + jitter
	var tip := center + Vector2(cos(needle_angle), sin(needle_angle)) * 54
	draw_line(center, tip, UITheme.CYAN.darkened(0.2), 12, true)
	draw_line(center, tip, UITheme.INK, 3, true)
	draw_circle(center, 7, UITheme.MAGENTA)
	var bar := Rect2(224, 48, 22, 132)
	draw_rect(bar, UITheme.muted_color().darkened(0.35), false, 4)
	var fill_height := bar.size.y * shown_acceleration
	var fill := Rect2(bar.position.x, bar.end.y - fill_height, bar.size.x, fill_height)
	if fill_height > 1.0:
		var pink_glow := UITheme.MAGENTA
		pink_glow.a = 0.18
		draw_rect(fill.grow(7), pink_glow)
		draw_rect(fill.grow(3), UITheme.MAGENTA.darkened(0.3))
		draw_rect(fill, UITheme.MAGENTA)
	var font := get_theme_default_font()
	draw_string(font, Vector2(45, 220), "VELOCIDAD", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UITheme.CYAN)
	draw_string(font, Vector2(183, 220), "ACELERACIÓN", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UITheme.MAGENTA)
