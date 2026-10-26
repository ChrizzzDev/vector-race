extends SceneTree

func _initialize() -> void:
	var checked := 0
	for directory in ["res://tracks", "user://tracks"]:
		for filename in DirAccess.get_files_at(directory):
			if not filename.ends_with(".tres"):
				continue
			var loaded := ResourceLoader.load(directory.path_join(filename)) as TrackData
			assert(loaded != null, "No se pudo cargar " + filename)
			var copy := loaded.duplicate_track()
			assert(copy.pieces.size() == loaded.pieces.size())
			print(directory.path_join(filename), ": ", copy.pieces.size(), " piezas")
			for piece in copy.pieces:
				assert(piece.escena_visual != null, "Falta visual en " + filename)
				assert(piece.curve().point_count >= 2, "Falta Curve2D en " + filename)
				if directory == "res://tracks":
					assert(piece.escena_visual.resource_path == TrackPieceData.default_visual_scene(piece.kind).resource_path)
			checked += copy.pieces.size()
	print("Piezas de pistas antiguas verificadas: ", checked)
	quit()
