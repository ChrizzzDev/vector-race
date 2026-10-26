class_name TrackDecorationView
extends Node3D

const KIT := "res://assets/track_kit/"
const EDGE_GAP := 0.42

func rebuild(track: TrackData) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var limits := TrackRoadLimits.new()
	limits.configure(track)
	for piece in track.pieces:
		var path := piece.curve()
		match piece.kind:
			TrackPieceData.Kind.START:
				_place(track, limits, path, 0.5, 1, "pitsGarage", 0.5, true)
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
					_place(track, limits, path, 0.5, -1, "tent", 0.5, true)

func _place(track: TrackData, limits: TrackRoadLimits, path: Curve2D, fraction: float, side: int, name: String, half_depth: float, building: bool = false) -> void:
	var length := path.get_baked_length()
	var distance := length * fraction
	var center := path.sample_baked(distance)
	var before := path.sample_baked(maxf(0.0, distance - 0.04))
	var after := path.sample_baked(minf(length, distance + 0.04))
	var tangent := (after - before).normalized()
	var normal := Vector2(-tangent.y, tangent.x) * float(side)
	var offset := TrackPieceData.ROAD_HALF_WIDTH + EDGE_GAP + half_depth
	var point := center + normal * offset
	if not _fits(track, limits, point, tangent, normal, _half_length(name), half_depth, building):
		return
	var scene := load(KIT + name + ".glb") as PackedScene
	if scene == null:
		return
	var holder := Node3D.new()
	holder.position = Vector3(point.x, 0.01, point.y)
	holder.rotation.y = -atan2(tangent.y, tangent.x)
	add_child(holder)
	var model := scene.instantiate() as Node3D
	model.position = _center_offset(name)
	holder.add_child(model)

func _fits(track: TrackData, limits: TrackRoadLimits, point: Vector2, tangent: Vector2, normal: Vector2, half_length: float, half_depth: float, building: bool) -> bool:
	# Comprueba todo el soporte, no solo el centro del accesorio.
	for along in [-1.0, 0.0, 1.0]:
		for across in [-1.0, 0.0, 1.0]:
			var sample: Vector2 = point + tangent * half_length * float(along) + normal * half_depth * float(across)
			if sample.x < 0.1 or sample.y < 0.1 or sample.x > TrackValidator.WIDTH - 0.1 or sample.y > TrackValidator.HEIGHT - 0.1:
				return false
			if limits.distance_to_road(sample) < TrackPieceData.ROAD_HALF_WIDTH + 0.16:
				return false
			if building:
				var cell := Vector2i(floori(sample.x), floori(sample.y))
				for piece in track.pieces:
					if cell.x >= piece.cell.x and cell.y >= piece.cell.y and cell.x < piece.cell.x + piece.footprint() and cell.y < piece.cell.y + piece.footprint():
						return false
	return true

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
