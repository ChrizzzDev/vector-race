class_name TrackValidator
extends RefCounted

const WIDTH := TrackData.BASE_WIDTH
const HEIGHT := TrackData.BASE_HEIGHT
const EPSILON := 0.001

static func validate(track: TrackData) -> Dictionary:
	if track.grid_width < WIDTH or track.grid_height < HEIGHT or track.grid_width > TrackData.MAX_WIDTH or track.grid_height > TrackData.MAX_HEIGHT:
		return _failure("La cuadrícula supera el límite de 24 × 18 celdas.")
	var grid_end := track.grid_origin + Vector2i(track.grid_width, track.grid_height)
	var occupied := {}
	var start_index := -1
	var finish_index := -1
	for index in range(track.pieces.size()):
		var piece := track.pieces[index]
		if piece.kind == TrackPieceData.Kind.START:
			if start_index != -1:
				return _failure("Solo puede haber un inicio.")
			start_index = index
		if piece.kind == TrackPieceData.Kind.FINISH:
			if finish_index != -1:
				return _failure("Solo puede haber una meta.")
			finish_index = index
		var size := piece.footprint_size()
		for dx in range(size.x):
			for dy in range(size.y):
				var cell := piece.cell + Vector2i(dx, dy)
				if cell.x < track.grid_origin.x or cell.y < track.grid_origin.y or cell.x >= grid_end.x or cell.y >= grid_end.y:
					return _failure("Hay una pieza fuera de la cuadrícula.")
				if occupied.has(cell):
					return _failure("Hay piezas superpuestas.")
				occupied[cell] = index
	if start_index == -1 or finish_index == -1:
		return _failure("Coloca un inicio y una meta.")

	var visited := {}
	var route := PackedVector2Array()
	var checkpoint_locations := {}
	var route_distance := 0.0
	var current := start_index
	var entry_port := -1
	while true:
		if visited.has(current):
			return _failure("La ruta forma un bucle.")
		visited[current] = true
		var piece := track.pieces[current]
		var points := piece.curve().get_baked_points()
		var piece_start_distance := route_distance
		if entry_port == 1 and piece.kind != TrackPieceData.Kind.START:
			points.reverse()
		for point in points:
			if route.is_empty() or route[route.size() - 1].distance_to(point) > EPSILON:
				if not route.is_empty():
					route_distance += route[route.size() - 1].distance_to(point)
				route.append(point)
		checkpoint_locations[piece.cell] = {"piece": piece, "progress": (piece_start_distance + route_distance) * 0.5, "point": piece.curve().sample_baked(piece.curve().get_baked_length() * 0.5)}
		if current == finish_index:
			break
		var ports := piece.ports()
		var exit_port := 0 if entry_port == 1 else ports.size() - 1
		var exit_point := ports[exit_port]
		var exit_direction := piece.port_direction(exit_port)
		var next_index := -1
		var next_entry := -1
		var touching_wrong_way := false
		for candidate_index in range(track.pieces.size()):
			if candidate_index == current or visited.has(candidate_index):
				continue
			var candidate := track.pieces[candidate_index]
			if candidate.kind == TrackPieceData.Kind.START:
				continue
			var candidate_ports := candidate.ports()
			for port_index in range(candidate_ports.size()):
				if candidate_ports[port_index].distance_to(exit_point) < EPSILON:
					if exit_direction.dot(candidate.port_direction(port_index)) > -0.95:
						touching_wrong_way = true
						continue
					if next_index != -1:
						return _failure("Hay una bifurcación en la ruta.")
					next_index = candidate_index
					next_entry = port_index
		if next_index == -1:
			var reason := "Las piezas se tocan pero apuntan en direcciones incompatibles" if touching_wrong_way else "La ruta se corta antes de la meta"
			return _failure("%s en la celda (%d, %d)." % [reason, piece.cell.x, piece.cell.y], piece.cell, piece.footprint(), exit_point)
		current = next_index
		entry_port = next_entry
	if visited.size() != track.pieces.size():
		return _failure("Hay piezas sin conectar a la ruta.")
	var ordered_checkpoints: Array[Dictionary] = []
	var last_progress := -1.0
	var used_cells := {}
	for checkpoint in track.checkpoints:
		if used_cells.has(checkpoint.host_cell) or not checkpoint_locations.has(checkpoint.host_cell):
			return _failure("Checkpoint duplicado o sin carretera en (%d, %d)." % [checkpoint.host_cell.x, checkpoint.host_cell.y], checkpoint.host_cell)
		used_cells[checkpoint.host_cell] = true
		var location: Dictionary = checkpoint_locations[checkpoint.host_cell]
		var host: TrackPieceData = location.piece
		if host.kind not in [TrackPieceData.Kind.STRAIGHT, TrackPieceData.Kind.CORNER, TrackPieceData.Kind.WIDE_CORNER, TrackPieceData.Kind.S_CURVE, TrackPieceData.Kind.LONG_STRAIGHT, TrackPieceData.Kind.WIDE_STRAIGHT]:
			return _failure("El checkpoint debe estar sobre una recta o curva.", checkpoint.host_cell)
		if location.progress <= last_progress + EPSILON:
			return _failure("Los checkpoints no siguen el orden de la ruta en (%d, %d)." % [checkpoint.host_cell.x, checkpoint.host_cell.y], checkpoint.host_cell)
		last_progress = location.progress
		ordered_checkpoints.append({"data": checkpoint, "progress": location.progress, "point": location.point})
	var surface_cells := {}
	for zone in track.surface_zones:
		if surface_cells.has(zone.cell):
			return _failure("Solo puede haber una superficie por celda (%d, %d)." % [zone.cell.x, zone.cell.y], zone.cell)
		surface_cells[zone.cell] = true
		if not occupied.has(zone.cell):
			return _failure("La superficie necesita carretera en (%d, %d)." % [zone.cell.x, zone.cell.y], zone.cell)
	return {"ok": true, "message": "Circuito conectado de inicio a meta.", "points": route, "checkpoints": ordered_checkpoints}

static func _failure(message: String, cell: Vector2i = Vector2i(-1, -1), size: int = 1, point: Vector2 = Vector2.ZERO) -> Dictionary:
	return {"ok": false, "message": message, "points": PackedVector2Array(), "cut_cell": cell, "cut_size": size, "cut_point": point}
