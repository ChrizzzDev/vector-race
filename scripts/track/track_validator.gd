class_name TrackValidator
extends RefCounted

const WIDTH := 12
const HEIGHT := 9
const EPSILON := 0.001

static func validate(track: TrackData) -> Dictionary:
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
		for dx in range(piece.footprint()):
			for dy in range(piece.footprint()):
				var cell := piece.cell + Vector2i(dx, dy)
				if cell.x < 0 or cell.y < 0 or cell.x >= WIDTH or cell.y >= HEIGHT:
					return _failure("Hay una pieza fuera de la cuadrícula.")
				if occupied.has(cell):
					return _failure("Hay piezas superpuestas.")
				occupied[cell] = index
	if start_index == -1 or finish_index == -1:
		return _failure("Coloca un inicio y una meta.")

	var visited := {}
	var route := PackedVector2Array()
	var current := start_index
	var entry_port := -1
	while true:
		if visited.has(current):
			return _failure("La ruta forma un bucle.")
		visited[current] = true
		var piece := track.pieces[current]
		var points := piece.curve().get_baked_points()
		if entry_port == 1 and piece.kind != TrackPieceData.Kind.START:
			points.reverse()
		for point in points:
			if route.is_empty() or route[route.size() - 1].distance_to(point) > EPSILON:
				route.append(point)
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
	return {"ok": true, "message": "Circuito conectado de inicio a meta.", "points": route}

static func _failure(message: String, cell: Vector2i = Vector2i(-1, -1), size: int = 1, point: Vector2 = Vector2.ZERO) -> Dictionary:
	return {"ok": false, "message": message, "points": PackedVector2Array(), "cut_cell": cell, "cut_size": size, "cut_point": point}
