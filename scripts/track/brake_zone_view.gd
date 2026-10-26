class_name BrakeZoneView
extends Node3D

var overlay: MeshInstance3D

func _ready() -> void:
	overlay = MeshInstance3D.new()
	add_child(overlay)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.75, 0.18, 0.72)
	overlay.material_override = material
	visible = false

func show_zone(points: PackedVector2Array, from_fraction: float, to_fraction: float) -> void:
	if points.size() < 2 or from_fraction >= to_fraction:
		visible = false
		return
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	var start_distance := total * clampf(from_fraction, 0.0, 1.0)
	var end_distance := total * clampf(to_fraction, 0.0, 1.0)
	var samples := PackedVector2Array()
	var traveled := 0.0
	for i in range(1, points.size()):
		var a := points[i - 1]
		var b := points[i]
		var segment := b - a
		var length := segment.length()
		if length < 0.0001:
			continue
		var enter := maxf(start_distance, traveled)
		var leave := minf(end_distance, traveled + length)
		if leave > enter:
			var p := a + segment * ((enter - traveled) / length)
			var q := a + segment * ((leave - traveled) / length)
			if samples.is_empty() or samples[samples.size() - 1].distance_to(p) > 0.0001:
				samples.append(p)
			if samples[samples.size() - 1].distance_to(q) > 0.0001:
				samples.append(q)
		traveled += length
	if samples.size() < 2:
		visible = false
		return
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(samples.size()):
		var before := samples[maxi(0, i - 1)]
		var after := samples[mini(samples.size() - 1, i + 1)]
		var tangent := (after - before).normalized()
		var side := Vector2(-tangent.y, tangent.x) * TrackPieceData.ROAD_HALF_WIDTH * 0.75
		var point := samples[i]
		vertices.append(Vector3(point.x + side.x, 0.065, point.y + side.y))
		vertices.append(Vector3(point.x - side.x, 0.065, point.y - side.y))
		if i > 0:
			var base := i * 2
			indices.append_array(PackedInt32Array([base - 2, base - 1, base, base - 1, base + 1, base]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	overlay.mesh = mesh
	visible = true
