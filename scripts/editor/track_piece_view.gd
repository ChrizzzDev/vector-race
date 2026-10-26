class_name TrackPieceView
extends Node3D

var body: Node3D

func setup(piece: TrackPieceData, ghost: bool = false) -> void:
	body = Node3D.new()
	add_child(body)
	var road := MeshInstance3D.new()
	road.mesh = _road_mesh(piece)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	match piece.kind:
		TrackPieceData.Kind.START: material.albedo_color = Color("4db99b")
		TrackPieceData.Kind.FINISH: material.albedo_color = Color("dcad5f")
		TrackPieceData.Kind.WIDE_CORNER: material.albedo_color = Color("797fc0")
		TrackPieceData.Kind.CORNER: material.albedo_color = Color("7f91b8")
		_: material.albedo_color = Color("8999af")
	if ghost:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color.a = 0.48
	road.material_override = material
	body.add_child(road)
	if not ghost:
		_add_road_marks(piece)
	var marker := MeshInstance3D.new()
	var marker_mesh := SphereMesh.new()
	marker_mesh.radius = 0.095
	marker_mesh.height = 0.19
	marker.mesh = marker_mesh
	marker.position = Vector3(piece.curve().get_point_position(0).x, 0.12, piece.curve().get_point_position(0).y)
	var marker_material := StandardMaterial3D.new()
	marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_material.albedo_color = Color(1.0, 1.0, 1.0, 0.5 if ghost else 1.0)
	if ghost:
		marker_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker.material_override = marker_material
	body.add_child(marker)

func _add_road_marks(piece: TrackPieceData) -> void:
	var path := piece.curve()
	var marks := ImmediateMesh.new()
	marks.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var traveled := 0.0
	for i in range(1, path.point_count):
		var start := path.get_point_position(i - 1)
		var finish := path.get_point_position(i)
		var segment := finish - start
		var tangent := segment.normalized()
		var normal := Vector2(-tangent.y, tangent.x)
		if piece.kind == TrackPieceData.Kind.CORNER or piece.kind == TrackPieceData.Kind.WIDE_CORNER:
			var curb_color := Color("ef4150") if i % 2 == 0 else Color("f6f1e8")
			_add_mark_segment(marks, start + normal * TrackPieceData.ROAD_HALF_WIDTH, finish + normal * TrackPieceData.ROAD_HALF_WIDTH, 0.045, 0.075, curb_color)
			_add_mark_segment(marks, start - normal * TrackPieceData.ROAD_HALF_WIDTH, finish - normal * TrackPieceData.ROAD_HALF_WIDTH, 0.045, 0.075, curb_color)
		var slices := maxi(ceili(segment.length() / 0.07), 1)
		for slice in range(slices):
			var from := float(slice) / slices
			var to := float(slice + 1) / slices
			if fmod(traveled + segment.length() * (from + to) * 0.5, 0.28) < 0.15:
				_add_mark_segment(marks, start.lerp(finish, from), start.lerp(finish, to), 0.012, 0.078, Color("f7eacb"))
		traveled += segment.length()
	if piece.kind == TrackPieceData.Kind.FINISH:
		var end := path.get_point_position(path.point_count - 1)
		var tangent := (end - path.get_point_position(path.point_count - 2)).normalized()
		var normal := Vector2(-tangent.y, tangent.x)
		var tile_width := TrackPieceData.ROAD_HALF_WIDTH * 2.0 / 8.0
		for row in range(2):
			for column in range(8):
				var center := end - tangent * (0.10 + row * 0.12) + normal * (-TrackPieceData.ROAD_HALF_WIDTH + tile_width * (column + 0.5))
				var tile_color := Color("f7f6ee") if (row + column) % 2 == 0 else Color("1a2030")
				_add_mark_segment(marks, center - tangent * 0.06, center + tangent * 0.06, tile_width * 0.5, 0.08, tile_color)
	elif piece.kind == TrackPieceData.Kind.START:
		var start := path.get_point_position(0)
		var tangent := (path.get_point_position(1) - start).normalized()
		_add_mark_segment(marks, start + tangent * 0.10, start + tangent * 0.17, TrackPieceData.ROAD_HALF_WIDTH, 0.08, Color("5effbf"))
	marks.surface_end()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = marks
	var mark_material := StandardMaterial3D.new()
	mark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mark_material.vertex_color_use_as_albedo = true
	mesh_instance.material_override = mark_material
	body.add_child(mesh_instance)

func _add_mark_segment(mesh: ImmediateMesh, start: Vector2, finish: Vector2, half_width: float, height: float, color: Color) -> void:
	var direction := (finish - start).normalized()
	var side := Vector2(-direction.y, direction.x) * half_width
	for point in [start + side, start - side, finish - side, start + side, finish - side, finish + side]:
		mesh.surface_set_color(color)
		mesh.surface_add_vertex(Vector3(point.x, height, point.y))

func land() -> void:
	body.position.y = 1.2
	body.scale = Vector3(0.85, 1.15, 0.85)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(body, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(body, "scale", Vector3(1.12, 0.78, 1.12), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(body, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_SINE)

static func _road_mesh(piece: TrackPieceData) -> ArrayMesh:
	var path := piece.curve()
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(path.point_count):
		var point := path.get_point_position(i)
		var before := path.get_point_position(maxi(i - 1, 0))
		var after := path.get_point_position(mini(i + 1, path.point_count - 1))
		var tangent := (after - before).normalized()
		var side := Vector2(-tangent.y, tangent.x) * TrackPieceData.ROAD_HALF_WIDTH
		vertices.append(Vector3(point.x + side.x, 0.04, point.y + side.y))
		vertices.append(Vector3(point.x - side.x, 0.04, point.y - side.y))
		if i > 0:
			var base := i * 2
			indices.append_array(PackedInt32Array([base - 2, base - 1, base, base - 1, base + 1, base]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
