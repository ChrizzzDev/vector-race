extends SceneTree

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	for resolution in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = resolution
		var editor := (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(editor)
		await process_frame
		editor.call("_load_track", "res://tracks/01_facil.tres")
		editor.call("_update_camera", 1.0)
		if not _clear_view(editor, "editor"):
			return
		var actions := editor.get("editor_actions") as Control
		var bar := editor.get("bottom_bar") as Control
		if not actions.get_parent() is CanvasLayer or not bar.get_parent() is CanvasLayer:
			_fail("Los botones del editor no están delante del mundo 3D")
			return
		editor.call("_start_drive")
		if not editor.get("race_mode"):
			_fail("No empezó la carrera de prueba")
			return
		editor.call("_update_camera", 1.0)
		if not _clear_view(editor, "carrera"):
			return
		var race_panel := editor.get("vector_panel") as Control
		if not race_panel.get_parent() is CanvasLayer:
			_fail("Los controles de carrera no están delante del mundo 3D")
			return
		editor.call("_exit_drive")
		root.remove_child(editor)
		editor.queue_free()
		await process_frame
	print("OK: montañas bajo la pista y botones en primer plano en ambas cámaras y resoluciones")
	quit(0)

func _clear_view(editor: Node, mode: String) -> bool:
	var camera := editor.get("camera") as Camera3D
	if camera.global_transform.basis.z.y <= 0.0:
		_fail("La cámara de %s no mira desde arriba" % mode)
		return false
	var backdrop := editor.get("backdrop") as MountainBackdrop
	var terrain := backdrop.get_node("Montañas") as MeshInstance3D
	var vertices := terrain.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	for point in vertices:
		if point.y > -2.0 + 0.001:
			_fail("Una montaña puede tapar la pista en %s" % mode)
			return false
	return true

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
