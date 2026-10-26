extends SceneTree

func _initialize() -> void:
	var previous_length := 0.0
	for filename in ["01_facil", "02_media", "03_dificil"]:
		var track := load("res://tracks/%s.tres" % filename) as TrackData
		assert(track != null)
		var result := TrackValidator.validate(track)
		assert(result.ok, "%s: %s" % [filename, result.message])
		var length := 0.0
		for i in range(1, result.points.size()):
			length += result.points[i - 1].distance_to(result.points[i])
		assert(length > previous_length, "La dificultad no aumenta con la distancia")
		previous_length = length
		print(filename, ": ", track.pieces.size(), " piezas, ", snappedf(length, 0.01), " celdas")
	quit()
