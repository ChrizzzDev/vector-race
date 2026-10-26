extends SceneTree

func _initialize() -> void:
	var track := load("res://tracks/01_facil.tres") as TrackData
	var host := track.pieces[1]
	for kind in [SurfaceZoneData.Kind.BOOST, SurfaceZoneData.Kind.OIL, SurfaceZoneData.Kind.SAND]:
		var zone := SurfaceZoneData.new(kind, host.cell)
		var view := SurfaceZoneView.new()
		root.add_child(view)
		view.setup(zone, host)
		assert(view.visual.get_child_count() >= 3)
		assert(view.position.y == 0.0)
		if kind == SurfaceZoneData.Kind.BOOST:
			assert(view.arrow != null)
		view.queue_free()
	await process_frame
	print("OK: tres superficies visibles sobre la trayectoria")
	quit(0)
