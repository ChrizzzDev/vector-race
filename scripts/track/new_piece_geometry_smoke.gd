extends SceneTree

const KINDS := [TrackPieceData.Kind.S_CURVE, TrackPieceData.Kind.LONG_STRAIGHT, TrackPieceData.Kind.WIDE_STRAIGHT, TrackPieceData.Kind.WIDTH_TRANSITION]

func _initialize() -> void:
	for kind in KINDS:
		for rotation in range(4):
			var piece := TrackPieceData.new(kind, Vector2i(5, 5), rotation)
			var start := _find_neighbor(piece, TrackPieceData.Kind.START, 0)
			var finish := _find_neighbor(piece, TrackPieceData.Kind.FINISH, 1)
			assert(start != null and finish != null, "Falta conexión en %d / %d" % [kind, rotation])
			var track := TrackData.new()
			track.pieces = [start, piece, finish]
			assert(TrackValidator.validate(track).ok, "Ruta inválida en %d / %d" % [kind, rotation])
			if kind == TrackPieceData.Kind.S_CURVE:
				_check_s_mesh(piece)
	_check_wide_to_transition()
	_check_width_rules()
	print("OK: 4 piezas × 4 rotaciones, límites de la S y ancho real de caída")
	quit()

func _find_neighbor(piece: TrackPieceData, kind: TrackPieceData.Kind, port_index: int) -> TrackPieceData:
	for rotation in range(4):
		for x in range(2, 11):
			for y in range(2, 11):
				var candidate := TrackPieceData.new(kind, Vector2i(x, y), rotation)
				if candidate.ports()[0].distance_to(piece.ports()[port_index]) < 0.001 and candidate.port_direction(0).dot(piece.port_direction(port_index)) < -0.95:
					return candidate
	return null

func _check_s_mesh(piece: TrackPieceData) -> void:
	var view := TrackPieceView.new()
	root.add_child(view)
	view.setup(piece)
	var mesh_view := view.body.get_child(4) as MeshInstance3D
	var vertices: PackedVector3Array = mesh_view.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var end := piece.cell + piece.footprint_size()
	for vertex in vertices:
		assert(vertex.x >= piece.cell.x - 0.001 and vertex.x <= end.x + 0.001)
		assert(vertex.z >= piece.cell.y - 0.001 and vertex.z <= end.y + 0.001)
	view.queue_free()

func _check_width_rules() -> void:
	var track := TrackData.new()
	track.pieces = [TrackPieceData.new(TrackPieceData.Kind.WIDE_STRAIGHT, Vector2i(5, 5))]
	var limits := TrackRoadLimits.new()
	limits.configure(track)
	assert(limits.distance_for_road_rule(Vector2(7.2, 6.0)) <= TrackPieceData.ROAD_HALF_WIDTH + TrackRoadLimits.MARGIN)
	assert(limits.distance_for_road_rule(Vector2(7.4, 6.0)) > TrackPieceData.ROAD_HALF_WIDTH + TrackRoadLimits.MARGIN)
	track.pieces = [TrackPieceData.new(TrackPieceData.Kind.STRAIGHT, Vector2i(6, 5))]
	limits.configure(track)
	assert(limits.distance_for_road_rule(Vector2(7.2, 5.5)) > TrackPieceData.ROAD_HALF_WIDTH + TrackRoadLimits.MARGIN)

func _check_wide_to_transition() -> void:
	for rotation in range(4):
		var transition := TrackPieceData.new(TrackPieceData.Kind.WIDTH_TRANSITION, Vector2i(5, 5), rotation)
		var offset := Vector2(0.0, 2.0).rotated(float(rotation) * PI * 0.5)
		var wide := TrackPieceData.new(TrackPieceData.Kind.WIDE_STRAIGHT, transition.cell + Vector2i(roundi(offset.x), roundi(offset.y)), rotation)
		assert(wide.ports()[1].distance_to(transition.ports()[0]) < 0.001)
		assert(wide.port_direction(1).dot(transition.port_direction(0)) < -0.95)
		assert(wide.half_widths_at(1.0).distance_to(transition.half_widths_at(0.0)) < 0.001)
		var wide_edges := _surface_end_edges(wide, true)
		var transition_edges := _surface_end_edges(transition, false)
		assert(wide_edges[0].distance_to(transition_edges[0]) < 0.001)
		assert(wide_edges[1].distance_to(transition_edges[1]) < 0.001)

func _surface_end_edges(piece: TrackPieceData, at_end: bool) -> Array[Vector2]:
	var view := TrackPieceView.new()
	root.add_child(view)
	view.setup(piece)
	var points: Array[Vector2] = []
	for child in view.body.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh is ArrayMesh:
			var vertices: PackedVector3Array = (child as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var index := vertices.size() - 2 if at_end else 0
			points = [Vector2(vertices[index].x, vertices[index].z), Vector2(vertices[index + 1].x, vertices[index + 1].z)]
			break
	view.queue_free()
	return points
