extends SceneTree

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	for resolution in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = resolution
		var scene := load("res://scenes/main.tscn") as PackedScene
		var editor := scene.instantiate()
		root.add_child(editor)
		await process_frame
		var camera := editor.get("camera") as Camera3D
		editor.call("_update_camera", 1.0)
		var free_rect := editor.call("_editor_free_rect") as Rect2
		var safe_rect := free_rect.grow(-12.0)
		var track := editor.get("track") as TrackData
		for x in [track.grid_origin.x, track.grid_origin.x + track.grid_width]:
			for z in [track.grid_origin.y, track.grid_origin.y + track.grid_height]:
				var screen := camera.unproject_position(Vector3(x, 0.0, z))
				if not safe_rect.has_point(screen):
					_fail("Plataforma fuera del área libre en %s: %s" % [resolution, screen])
					return
		root.remove_child(editor)
		editor.queue_free()
		await process_frame
	print("OK: plataforma dentro del área libre en 1280×720 y 1920×1080")
	quit(0)

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
