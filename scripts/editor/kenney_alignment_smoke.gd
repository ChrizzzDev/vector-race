extends SceneTree

func _initialize() -> void:
	var checked := 0
	for kind in range(TrackPieceData.Kind.FINISH + 1):
		for rotation in range(4):
			var piece := TrackPieceData.new(kind, Vector2i(3, 3), rotation)
			var source_ports: Array[Vector2] = []
			if kind == TrackPieceData.Kind.CORNER or kind == TrackPieceData.Kind.WIDE_CORNER:
				var size := float(piece.footprint())
				source_ports = [Vector2(0.5, 0.0), Vector2(size, -size + 0.5)]
			else:
				source_ports = [Vector2(0.5, 0.0), Vector2(0.5, -1.0)]
			var origin := TrackKitAlignment.model_position(piece)
			var actual: Array[Vector2] = []
			for source in source_ports:
				actual.append(Vector2(origin.x, origin.z) + (source + TrackKitAlignment.SOURCE_OFFSET).rotated(TrackKitAlignment.model_angle(piece)))
			var logical := piece.ports()
			for port in logical:
				assert(minf(port.distance_to(actual[0]), port.distance_to(actual[1])) < 0.001, "Puerto desalineado: %s, rotación %s" % [kind, rotation])
			checked += 1
	assert(is_equal_approx(TrackKitAlignment.VISUAL_ROAD_WIDTH, TrackPieceData.ROAD_HALF_WIDTH * 2.0))
	print("Alineaciones verificadas: ", checked)
	quit()
