extends SceneTree

func _initialize() -> void:
	var editor := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(editor)
	call_deferred("_check", editor)

func _check(editor: Node) -> void:
	editor.call("_load_track", "res://tracks/01_facil.tres")
	editor.call("_select_tool", TrackEditorTools.BOOST)
	editor.call("_place_surface", Vector2i(5, 6))
	var track := editor.get("track") as TrackData
	assert(track.surface_zones.size() == 1)
	assert((editor.get("surfaces_root") as Node3D).get_child_count() == 1)
	editor.call("_start_drive")
	var zone := track.surface_zones[0]
	var point := zone.anchor(track.pieces[1])
	assert(editor.call("_surface_at_position", point) == zone)
	var car := editor.get("race_car") as VectorCar
	car.physics.position = point
	car._physics_process(0.1)
	assert(car.physics.surface_pad_acceleration.is_equal_approx(zone.direction() * zone.pad_acceleration))
	editor.call("_exit_drive")
	editor.call("_erase_piece", zone.cell)
	assert(track.surface_zones.is_empty())
	await create_timer(1.2, true, false, true).timeout
	editor.queue_free()
	await process_frame
	print("OK: editor, visual, activación y borrado de superficie")
	quit(0)
