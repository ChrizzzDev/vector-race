extends Node

enum Mode { NORMAL, REDUCED, OFF }
const SETTINGS_PATH := "user://settings.cfg"

var mode: Mode = Mode.NORMAL
var offset := Vector3.ZERO
var remaining := 0.0
var total_duration := 0.0
var strength := 0.0

func _ready() -> void:
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK:
		mode = clampi(int(settings.get_value("accessibility", "shake_mode", Mode.NORMAL)), Mode.NORMAL, Mode.OFF) as Mode

func set_mode(value: Mode) -> void:
	mode = value
	if mode == Mode.OFF:
		offset = Vector3.ZERO
		remaining = 0.0
	var settings := ConfigFile.new()
	settings.load(SETTINGS_PATH)
	settings.set_value("accessibility", "shake_mode", mode)
	settings.save(SETTINGS_PATH)

func shake(intensity: float, duration: float) -> void:
	if mode == Mode.OFF:
		return
	strength = maxf(strength, intensity * (0.3 if mode == Mode.REDUCED else 1.0))
	remaining = maxf(remaining, duration)
	total_duration = maxf(total_duration, duration)

func _process(delta: float) -> void:
	if remaining <= 0.0:
		offset = Vector3.ZERO
		strength = 0.0
		total_duration = 0.0
		return
	remaining = maxf(remaining - delta, 0.0)
	var fade := remaining / maxf(total_duration, 0.001)
	offset = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * strength * fade
