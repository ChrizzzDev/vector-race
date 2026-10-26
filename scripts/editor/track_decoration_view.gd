class_name TrackDecorationView
extends Node3D

const KIT := "res://assets/track_kit/"

func rebuild(track: TrackData) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var limits := TrackRoadLimits.new()
	limits.configure(track)
	for piece in track.pieces:
		var path := piece.curve()
		var middle := _point_on_path(path, 0.5)
		var tangent := (path.get_point_position(path.point_count - 1) - path.get_point_position(0)).normalized()
		var normal := Vector2(-tangent.y, tangent.x)
		match piece.kind:
			TrackPieceData.Kind.START:
				_place_near(limits, "pitsGarage", middle, normal, 1.25, tangent)
				_place_near(limits, "flagGreen", middle, normal, 0.7, tangent)
			TrackPieceData.Kind.FINISH:
				_place_near(limits, "flagCheckersSmall", middle, normal, 0.68, tangent)
			TrackPieceData.Kind.CORNER, TrackPieceData.Kind.WIDE_CORNER:
				_place_near(limits, "barrierRed", middle, normal, 0.68, tangent)
				_place_near(limits, "barrierWhite", middle, -normal, 0.68, tangent)
			TrackPieceData.Kind.STRAIGHT:
				if (piece.cell.x + piece.cell.y) % 3 == 0:
					_place_near(limits, "fenceStraight", middle, normal, 0.72, tangent)
				if (piece.cell.x + piece.cell.y) % 5 == 0:
					_place_near(limits, "tent", middle, -normal, 1.35, tangent)

func _point_on_path(path: Curve2D, fraction: float) -> Vector2:
	return path.sample_baked(path.get_baked_length() * fraction)

func _place_near(limits: TrackRoadLimits, name: String, center: Vector2, normal: Vector2, offset: float, tangent: Vector2) -> void:
	for side in [1.0, -1.0]:
		var point: Vector2 = center + normal * offset * float(side)
		if point.x < 0.25 or point.y < 0.25 or point.x > TrackValidator.WIDTH - 0.25 or point.y > TrackValidator.HEIGHT - 0.25:
			continue
		if limits.distance_to_road(point) < 0.57:
			continue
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
		return

func _center_offset(name: String) -> Vector3:
	# Compensa el pivote común de los GLB y centra cada accesorio en su soporte.
	match name:
		"barrierRed", "barrierWhite": return Vector3(0.225, 0.0, 0.7115)
		"fenceStraight": return Vector3(-0.15, 0.0, 0.66725)
		"flagCheckersSmall": return Vector3(0.255, 0.0, 0.66)
		"flagGreen": return Vector3(0.238, 0.0, 0.668)
		"pitsGarage": return Vector3(-0.15, 0.0, 1.105)
		"tent": return Vector3(-0.15, 0.0, 1.15)
	return Vector3.ZERO
