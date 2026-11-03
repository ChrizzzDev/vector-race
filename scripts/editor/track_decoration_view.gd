class_name TrackDecorationView
extends Node3D

const KIT := "res://assets/track_kit/"
const EDGE_GAP := 0.42
const ROAD_CLEARANCE := 0.20
const SAMPLE_STEP := 0.10
var occupied_cells: Dictionary = {}

func rebuild(track: TrackData) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	occupied_cells.clear()
	var limits := TrackRoadLimits.new()
	limits.configure(track)
	for piece in track.pieces:
		match piece.kind:
			TrackPieceData.Kind.START:
				_place(track, limits, piece, 0.5, 1, "pitsGarage", 0.5)
				_place(track, limits, piece, 0.5, -1, "flagCheckersSmall", 0.08)
			TrackPieceData.Kind.FINISH:
				_place(track, limits, piece, 0.5, 1, "flagCheckersSmall", 0.08)
			TrackPieceData.Kind.CORNER, TrackPieceData.Kind.WIDE_CORNER:
				for fraction in [0.25, 0.5, 0.75]:
					_place(track, limits, piece, fraction, 1, "barrierRed", 0.07)
					_place(track, limits, piece, fraction, -1, "barrierWhite", 0.07)
			TrackPieceData.Kind.STRAIGHT:
				if (piece.cell.x + piece.cell.y) % 3 == 0:
					_place(track, limits, piece, 0.5, 1, "fenceStraight", 0.04)
				if (piece.cell.x + piece.cell.y) % 5 == 0:
					_place(track, limits, piece, 0.5, -1, "lightPostLarge", 0.10)
				if (piece.cell.x + piece.cell.y) % 7 == 0:
					_place(track, limits, piece, 0.5, -1, "tent", 0.5)

func _place(track: TrackData, limits: TrackRoadLimits, piece: TrackPieceData, fraction: float, side: int, name: String, half_depth: float) -> void:
	var path := piece.curve()
	var length := path.get_baked_length()
	var distance := length * fraction
	var center := path.sample_baked(distance)
	var before := path.sample_baked(maxf(0.0, distance - 0.04))
	var after := path.sample_baked(minf(length, distance + 0.04))
	var tangent := (after - before).normalized()
	var normal := Vector2(-tangent.y, tangent.x) * float(side)
	var offset := piece.half_widths_at(fraction).x + EDGE_GAP + half_depth
	var point := center + normal * offset
	var scene := load(KIT + name + ".glb") as PackedScene
	if scene == null:
		return
	var holder := Node3D.new()
	add_child(holder)
	var model_root := Node3D.new()
	model_root.position = Vector3(point.x, 0.01, point.y)
	model_root.rotation.y = -atan2(tangent.y, tangent.x)
	holder.add_child(model_root)
	var model := scene.instantiate() as Node3D
	model.position = _center_offset(name)
	model_root.add_child(model)
	var cells := _support_cells(track, limits, _footprint_bounds(model))
	if cells.is_empty():
		holder.queue_free()
		return
	for cell in cells:
		occupied_cells[cell] = true
		var slab := TrackCellSlab.new()
		holder.add_child(slab)
		slab.setup(cell, false)
	_land(holder)

func _support_cells(track: TrackData, limits: TrackRoadLimits, bounds: Rect2) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if bounds.position.x < track.grid_origin.x or bounds.position.y < track.grid_origin.y or bounds.end.x > track.grid_origin.x + track.grid_width or bounds.end.y > track.grid_origin.y + track.grid_height:
		return []
	for x in range(floori(bounds.position.x), ceili(bounds.end.x)):
		for y in range(floori(bounds.position.y), ceili(bounds.end.y)):
			var cell := Vector2i(x, y)
			if occupied_cells.has(cell):
				return []
			for piece in track.pieces:
				var size := piece.footprint_size()
				if cell.x >= piece.cell.x and cell.y >= piece.cell.y and cell.x < piece.cell.x + size.x and cell.y < piece.cell.y + size.y:
					return []
			cells.append(cell)
	var x_steps := maxi(1, ceili(bounds.size.x / SAMPLE_STEP))
	var y_steps := maxi(1, ceili(bounds.size.y / SAMPLE_STEP))
	for x_step in range(x_steps + 1):
		for y_step in range(y_steps + 1):
			var sample := bounds.position + Vector2(bounds.size.x * float(x_step) / float(x_steps), bounds.size.y * float(y_step) / float(y_steps))
			if limits.clearance_to_road(sample) < ROAD_CLEARANCE:
				return []
	return cells

func _footprint_bounds(model: Node3D) -> Rect2:
	var points: Array[Vector2] = []
	_collect_mesh_corners(model, points)
	if points.is_empty():
		return Rect2(Vector2(-INF, -INF), Vector2.ZERO)
	var minimum := points[0]
	var maximum := points[0]
	for point in points:
		minimum = minimum.min(point)
		maximum = maximum.max(point)
	return Rect2(minimum, maximum - minimum)

func _collect_mesh_corners(node: Node3D, points: Array[Vector2]) -> void:
	if node is MeshInstance3D:
		var mesh_bounds := (node as MeshInstance3D).get_aabb()
		for x in [0.0, 1.0]:
			for z in [0.0, 1.0]:
				var corner := mesh_bounds.position + mesh_bounds.size * Vector3(x, 0.0, z)
				var world := node.global_transform * corner
				points.append(Vector2(world.x, world.z))
	for child in node.get_children():
		if child is Node3D:
			_collect_mesh_corners(child, points)

func _land(holder: Node3D) -> void:
	holder.position.y = 1.2
	holder.scale = Vector3(0.85, 1.15, 0.85)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(holder, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(holder, "scale", Vector3(1.12, 0.78, 1.12), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(holder, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_SINE)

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
