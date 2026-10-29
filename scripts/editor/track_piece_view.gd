class_name TrackPieceView
extends Node3D

var body: Node3D

func setup(piece: TrackPieceData, ghost: bool = false) -> void:
	body = Node3D.new()
	add_child(body)
	var size := piece.footprint_size()
	for x in range(piece.cell.x, piece.cell.x + size.x):
		for y in range(piece.cell.y, piece.cell.y + size.y):
			var slab := TrackCellSlab.new()
			body.add_child(slab)
			slab.setup(Vector2i(x, y), true)
	if piece.kind not in [TrackPieceData.Kind.WIDTH_TRANSITION, TrackPieceData.Kind.S_CURVE]:
		var scene := piece.escena_visual if piece.escena_visual != null else TrackPieceData.default_visual_scene(piece.kind)
		if scene != null:
			var model := scene.instantiate() as Node3D
			model.position = TrackKitAlignment.model_position(piece)
			model.rotation.y = TrackKitAlignment.model_yaw(piece)
			body.add_child(model)
	if piece.kind in [TrackPieceData.Kind.WIDTH_TRANSITION, TrackPieceData.Kind.WIDE_STRAIGHT, TrackPieceData.Kind.S_CURVE]:
		_add_width_surface(piece)
	else:
		var extensions := MeshInstance3D.new()
		extensions.mesh = _road_extensions(piece.curve())
		var asphalt := StandardMaterial3D.new()
		asphalt.albedo_color = Color(0.267, 0.267, 0.267)
		asphalt.cull_mode = BaseMaterial3D.CULL_DISABLED
		extensions.material_override = asphalt
		body.add_child(extensions)
	if piece.kind == TrackPieceData.Kind.FINISH:
		_add_finish_marks(piece.curve())
	if ghost:
		var ghost_material := StandardMaterial3D.new()
		ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost_material.albedo_color = Color(0.35, 0.95, 1.0, 0.45)
		_tint_ghost(body, ghost_material)

func _add_width_surface(piece: TrackPieceData) -> void:
	var path := piece.curve()
	var length := path.get_baked_length()
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(17):
		var fraction := float(i) / 16.0
		var center := path.sample_baked(length * fraction)
		var before := path.sample_baked(length * maxf(0.0, fraction - 0.01))
		var after := path.sample_baked(length * minf(1.0, fraction + 0.01))
		var normal := (after - before).normalized().orthogonal()
		var half_width := piece.half_widths_at(fraction).x
		for side in [1.0, -1.0]:
			var edge: Vector2 = center + normal * half_width * side
			if piece.kind == TrackPieceData.Kind.S_CURVE:
				var end := piece.cell + piece.footprint_size()
				edge.x = clampf(edge.x, float(piece.cell.x), float(end.x))
				edge.y = clampf(edge.y, float(piece.cell.y), float(end.y))
			vertices.append(Vector3(edge.x, 0.03 if piece.kind == TrackPieceData.Kind.WIDE_STRAIGHT else TrackKitAlignment.ROAD_SURFACE_Y, edge.y))
		if i > 0:
			var base := i * 2
			indices.append_array(PackedInt32Array([base - 2, base - 1, base, base - 1, base + 1, base]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var view := MeshInstance3D.new()
	view.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.267, 0.267, 0.267)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	view.material_override = material
	body.add_child(view)
	_add_width_marks(piece)

func _add_width_marks(piece: TrackPieceData) -> void:
	var path := piece.curve()
	var length := path.get_baked_length()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(8):
		var start_fraction := float(i) / 8.0
		var end_fraction := float(i + 1) / 8.0
		var segment_start := path.sample_baked(length * start_fraction)
		var segment_finish := path.sample_baked(length * end_fraction)
		var normal := (segment_finish - segment_start).normalized().orthogonal()
		var start_width := piece.half_widths_at(start_fraction)
		var end_width := piece.half_widths_at(end_fraction)
		var color := Color("e13a3a") if i % 2 == 0 else Color("f5f0df")
		_add_mark_segment(mesh, segment_start + normal * (start_width.x - 0.04), segment_finish + normal * (end_width.x - 0.04), 0.035, color)
		_add_mark_segment(mesh, segment_start - normal * (start_width.y - 0.04), segment_finish - normal * (end_width.y - 0.04), 0.035, color)
		if i % 2 == 0:
			_add_mark_segment(mesh, segment_start.lerp(segment_finish, 0.15), segment_start.lerp(segment_finish, 0.85), 0.012, Color("f5f0df"))
	mesh.surface_end()
	var marks := MeshInstance3D.new()
	marks.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	marks.material_override = material
	body.add_child(marks)

func _tint_ghost(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = material
	for child in node.get_children():
		_tint_ghost(child, material)

# Solo se ensanchan los hombros: el centro, sus marcas y el resto del GLB se conservan.
func _road_extensions(path: Curve2D) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var inner := TrackKitAlignment.ASPHALT_WIDTH * 0.5
	var outer := TrackKitAlignment.VISUAL_ROAD_WIDTH * 0.5
	for i in range(path.point_count):
		var point := path.get_point_position(i)
		var before := path.get_point_position(maxi(i - 1, 0))
		var after := path.get_point_position(mini(i + 1, path.point_count - 1))
		var tangent := (after - before).normalized()
		var normal := Vector2(-tangent.y, tangent.x)
		for distance in [inner, outer, -inner, -outer]:
			var edge: Vector2 = point + normal * float(distance)
			vertices.append(Vector3(edge.x, TrackKitAlignment.ROAD_SURFACE_Y, edge.y))
		if i > 0:
			var base := i * 4
			for side in [0, 2]:
				indices.append_array(PackedInt32Array([base - 4 + side, base - 3 + side, base + side, base - 3 + side, base + 1 + side, base + side]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _add_finish_marks(path: Curve2D) -> void:
	var finish := path.get_point_position(path.point_count - 1)
	var tangent := (finish - path.get_point_position(path.point_count - 2)).normalized()
	var normal := Vector2(-tangent.y, tangent.x)
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var tile_width := TrackKitAlignment.VISUAL_ROAD_WIDTH / 8.0
	for row in range(2):
		for column in range(8):
				var center := finish - tangent * (0.10 + row * 0.12) + normal * (-TrackPieceData.ROAD_HALF_WIDTH + tile_width * (column + 0.5))
				var color := Color("f7f6ee") if (row + column) % 2 == 0 else Color("1a2030")
				_add_mark_segment(mesh, center - tangent * 0.06, center + tangent * 0.06, tile_width * 0.5, color)
	mesh.surface_end()
	var marks := MeshInstance3D.new()
	marks.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	marks.material_override = material
	body.add_child(marks)

func _add_mark_segment(mesh: ImmediateMesh, start: Vector2, finish: Vector2, half_width: float, color: Color) -> void:
	var direction := (finish - start).normalized()
	var side := Vector2(-direction.y, direction.x) * half_width
	for point in [start + side, start - side, finish - side, start + side, finish - side, finish + side]:
		mesh.surface_set_color(color)
		mesh.surface_add_vertex(Vector3(point.x, 0.055, point.y))

func land() -> void:
	body.position.y = 1.2
	body.scale = Vector3(0.85, 1.15, 0.85)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(body, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(body, "scale", Vector3(1.12, 0.78, 1.12), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(body, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_SINE)
