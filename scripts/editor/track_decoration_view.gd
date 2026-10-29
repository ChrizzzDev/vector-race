class_name TrackDecorationView
extends Node3D

const KIT := "res://assets/track_kit/"
const EDGE_GAP := 0.42
var occupied_cells: Dictionary = {}

func rebuild(track: TrackData) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	occupied_cells.clear()
	var limits := TrackRoadLimits.new()
	limits.configure(track)
	for piece in track.pieces:
		var path := piece.curve()
		match piece.kind:
			TrackPieceData.Kind.START:
				_place(track, limits, path, 0.5, 1, "pitsGarage", 0.5)
				_place(track, limits, path, 0.5, -1, "flagCheckersSmall", 0.08)
			TrackPieceData.Kind.FINISH:
				_place(track, limits, path, 0.5, 1, "flagCheckersSmall", 0.08)
			TrackPieceData.Kind.CORNER, TrackPieceData.Kind.WIDE_CORNER:
				for fraction in [0.25, 0.5, 0.75]:
					_place(track, limits, path, fraction, 1, "barrierRed", 0.07)
					_place(track, limits, path, fraction, -1, "barrierWhite", 0.07)
			TrackPieceData.Kind.STRAIGHT:
				if (piece.cell.x + piece.cell.y) % 3 == 0:
					_place(track, limits, path, 0.5, 1, "fenceStraight", 0.04)
				if (piece.cell.x + piece.cell.y) % 5 == 0:
					_place(track, limits, path, 0.5, -1, "lightPostLarge", 0.10)
				if (piece.cell.x + piece.cell.y) % 7 == 0:
					_place(track, limits, path, 0.5, -1, "tent", 0.5)

func _place(track: TrackData, limits: TrackRoadLimits, path: Curve2D, fraction: float, side: int, name: String, half_depth: float) -> void:
	var length := path.get_baked_length()
	var distance := length * fraction
	var center := path.sample_baked(distance)
	var before := path.sample_baked(maxf(0.0, distance - 0.04))
	var after := path.sample_baked(minf(length, distance + 0.04))
	var tangent := (after - before).normalized()
	var normal := Vector2(-tangent.y, tangent.x) * float(side)
	var offset := TrackPieceData.ROAD_HALF_WIDTH + EDGE_GAP + half_depth
	var point := center + normal * offset
	var cells := _support_cells(track, limits, point, tangent, normal, _half_length(name), half_depth)
	if cells.is_empty():
		return
	var scene := load(KIT + name + ".glb") as PackedScene
	if scene == null:
		return
	var holder := Node3D.new()
	add_child(holder)
	for cell in cells:
		occupied_cells[cell] = true
		var slab := TrackCellSlab.new()
		holder.add_child(slab)
		slab.setup(cell, false)
	var model_root := Node3D.new()
	model_root.position = Vector3(point.x, 0.01, point.y)
	model_root.rotation.y = -atan2(tangent.y, tangent.x)
	holder.add_child(model_root)
	var model := scene.instantiate() as Node3D
	model.position = _center_offset(name)
	model_root.add_child(model)
	_land(holder)

func _support_cells(track: TrackData, limits: TrackRoadLimits, point: Vector2, tangent: Vector2, normal: Vector2, half_length: float, half_depth: float) -> Array[Vector2i]:
	# La decoración y su losa deben caber fuera de las celdas de pista.
	var cells: Array[Vector2i] = []
	for along in [-1.0, 0.0, 1.0]:
		for across in [-1.0, 0.0, 1.0]:
			var sample: Vector2 = point + tangent * half_length * float(along) + normal * half_depth * float(across)
			if sample.x < track.grid_origin.x + 0.1 or sample.y < track.grid_origin.y + 0.1 or sample.x > track.grid_origin.x + track.grid_width - 0.1 or sample.y > track.grid_origin.y + track.grid_height - 0.1:
				return []
			if limits.distance_to_road(sample) < TrackPieceData.ROAD_HALF_WIDTH + 0.16:
				return []
			var cell := Vector2i(floori(sample.x), floori(sample.y))
			if occupied_cells.has(cell):
				return []
			for piece in track.pieces:
				var size := piece.footprint_size()
				if cell.x >= piece.cell.x and cell.y >= piece.cell.y and cell.x < piece.cell.x + size.x and cell.y < piece.cell.y + size.y:
					return []
			if not cells.has(cell):
				cells.append(cell)
	return cells

func _land(holder: Node3D) -> void:
	holder.position.y = 1.2
	holder.scale = Vector3(0.85, 1.15, 0.85)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(holder, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(holder, "scale", Vector3(1.12, 0.78, 1.12), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(holder, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_SINE)

func _half_length(name: String) -> float:
	match name:
		"barrierRed", "barrierWhite": return 0.125
		"flagCheckersSmall": return 0.095
		"lightPostLarge": return 0.19
	return 0.5

func _center_offset(name: String) -> Vector3:
	# Compensa el pivote común del kit y centra cada accesorio en el suelo.
	match name:
		"barrierRed", "barrierWhite": return Vector3(0.225, 0.0, 0.7115)
		"fenceStraight": return Vector3(-0.15, 0.0, 0.66725)
		"flagCheckersSmall": return Vector3(0.255, 0.0, 0.66)
		"lightPostLarge": return Vector3(0.35, 0.0, 0.619)
		"pitsGarage": return Vector3(-0.15, 0.0, 1.105)
		"tent": return Vector3(-0.15, 0.0, 1.15)
	return Vector3.ZERO
