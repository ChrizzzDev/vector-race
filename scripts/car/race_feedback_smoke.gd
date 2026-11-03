extends SceneTree

# Ejecutar con: Godot --headless --path . --script res://scripts/car/race_feedback_smoke.gd
func _initialize() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	var editor := scene.instantiate()
	root.add_child(editor)
	call_deferred("_check_feedback", editor)

func _check_feedback(editor: Node) -> void:
	var attempt := RaceAttempt.new()
	attempt.configure(PackedVector2Array([Vector2.ZERO, Vector2(4, 0)]), 0.3, 0.6, 3.0, 2.0, 0.2)
	attempt.finished = true
	attempt.elapsed = 3.12
	attempt.finish_speed = 2.3
	attempt.braked_in_zone = false
	editor.set("attempt", attempt)
	editor.set("closest_brake_gap", 0.3)
	var panel := editor.get("vector_panel") as VectorPanel
	panel.show_attempt(attempt)
	editor.call("_celebrate_finish", Vector2(2, 0))
	var title := editor.get("finish_label") as Label
	var miss := editor.get("near_miss_label") as Label
	if not title.visible or title.text != "¡META!" or not miss.visible or not miss.text.contains("+0.12 s") or not miss.text.contains("0.3 celdas"):
		_fail("Faltan la celebración o los datos de un fallo cercano")
		return
	await create_timer(0.15, true, false, true).timeout
	if Engine.time_scale != 1.0:
		_fail("El hit-stop no terminó")
		return
	panel.show_checkpoint_bonus(3.0)
	panel.set_practice(true)
	editor.call("_exit_drive")
	var effects := editor.get("race_effects_root") as Node3D
	if title.visible or miss.visible or panel.bonus_label.visible or panel.practice_label.visible or effects.get_child_count() != 0:
		_fail("Quedan textos o partículas de carrera en el editor")
		return
	await process_frame
	print("OK: meta, medallas, casi y limpieza al volver al editor")
	quit(0)

func _fail(message: String) -> void:
	Engine.time_scale = 1.0
	printerr("FALLO: ", message)
	quit(1)
