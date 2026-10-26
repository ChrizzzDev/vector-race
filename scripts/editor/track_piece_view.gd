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
		TrackPieceData.Kind.START: material.albedo_color = Color("50c7a7")
		TrackPieceData.Kind.FINISH: material.albedo_color = Color("f3ba61")
		TrackPieceData.Kind.WIDE_CORNER: material.albedo_color = Color("858fda")
		_: material.albedo_color = Color("8d9bb5")
	if ghost:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color.a = 0.48
	road.material_override = material
	body.add_child(road)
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
