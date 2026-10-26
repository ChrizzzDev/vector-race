class_name CheckpointView
extends Node3D

var host_cell := Vector2i.ZERO
var visual: Node3D

func setup(host: TrackPieceData, ghost := false) -> void:
	host_cell = host.cell
	var curve := host.curve()
	var middle := curve.get_baked_length() * 0.5
	var point := curve.sample_baked(middle)
	var tangent := (curve.sample_baked(minf(middle + 0.05, curve.get_baked_length())) - curve.sample_baked(maxf(middle - 0.05, 0.0))).normalized()
	position = Vector3(point.x, 0.0, point.y)
	rotation.y = atan2(tangent.x, tangent.y)
	if visual != null:
		visual.queue_free()
	visual = Node3D.new()
	add_child(visual)
	var color := UITheme.CYAN if ghost else UITheme.GOLD
	for side in [-1.0, 1.0]:
		_add_box(Vector3(side * 0.52, 0.47, 0), Vector3(0.07, 0.94, 0.07), color)
	_add_box(Vector3(0, 0.95, 0), Vector3(1.10, 0.09, 0.08), color)
	_add_box(Vector3(0, 1.02, 0), Vector3(0.27, 0.10, 0.08), UITheme.MAGENTA)
	if ghost:
		for child in visual.get_children():
			(child as MeshInstance3D).transparency = 0.45

func _add_box(at: Vector3, dimensions: Vector3, color: Color) -> void:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	box.mesh = mesh
	box.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.5
	box.material_override = material
	visual.add_child(box)

func activate() -> void:
	visual.scale = Vector3.ONE * 0.65
	var tween := create_tween()
	tween.tween_property(visual, "scale", Vector3.ONE * 1.22, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
