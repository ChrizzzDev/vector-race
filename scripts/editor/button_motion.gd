class_name ButtonMotion
extends Node

var button: BaseButton
var selected := false
var hovered := false
var held := false
var motion: Tween
var sound: AudioStreamPlayer
var hover_lift := 0.0
var selected_drop := 0.0
var base_y := 0.0

func _ready() -> void:
	button = get_parent() as BaseButton
	if button == null:
		return
	button.pivot_offset = button.size * 0.5
	button.resized.connect(func() -> void: button.pivot_offset = button.size * 0.5)
	call_deferred("_capture_base_y")
	button.mouse_entered.connect(_on_enter)
	button.mouse_exited.connect(_on_exit)
	button.button_down.connect(_on_down)
	button.button_up.connect(_on_up)
	sound = AudioStreamPlayer.new()
	sound.stream = _make_click()
	button.add_child(sound)

func set_selected(value: bool) -> void:
	selected = value
	button.self_modulate = UITheme.CYAN if selected else UITheme.INK
	_animate(0.94 if selected else 1.06 if hovered else 1.0, false)

func _capture_base_y() -> void:
	base_y = button.position.y
	if selected and selected_drop > 0.0:
		button.position.y = base_y + selected_drop

func _on_enter() -> void:
	hovered = true
	if not held:
		_animate(0.94 if selected else 1.06, false)

func _on_exit() -> void:
	hovered = false
	if not held:
		_animate(0.94 if selected else 1.0, false)

func _on_down() -> void:
	held = true
	_animate(0.92, false)
	sound.pitch_scale = randf_range(0.9, 1.18)
	sound.play()

func _on_up() -> void:
	held = false
	_animate(0.94 if selected else 1.06 if hovered else 1.0, true)

func _animate(target: float, bounce: bool) -> void:
	if button == null:
		return
	if motion != null and motion.is_running():
		motion.kill()
	motion = create_tween()
	motion.tween_property(button, "scale", Vector2.ONE * target, UITheme.BOUNCE_DURATION if bounce else UITheme.HOVER_DURATION).set_trans(Tween.TRANS_BACK if bounce else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if hover_lift > 0.0 or selected_drop > 0.0:
		var wanted_y := base_y + (selected_drop if selected else -hover_lift if hovered else 0.0)
		motion.parallel().tween_property(button, "position:y", wanted_y, UITheme.BOUNCE_DURATION if bounce else UITheme.HOVER_DURATION).set_trans(Tween.TRANS_BACK if bounce else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _make_click() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var samples := 1100
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t := float(i) / 22050.0
		var envelope := pow(1.0 - float(i) / samples, 2.0)
		data.encode_s16(i * 2, int(sin(TAU * 660.0 * t) * envelope * 5000.0))
	stream.data = data
	return stream
