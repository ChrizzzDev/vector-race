class_name PlanningTrajectoryView
extends Node3D

var line: MeshInstance3D
var seconds_root: Node3D
var final_ghost: GhostCar
var cyan_material: StandardMaterial3D
var red_material: StandardMaterial3D

func _ready() -> void:
	line = MeshInstance3D.new()
	add_child(line)
	seconds_root = Node3D.new()
	add_child(seconds_root)
	final_ghost = GhostCar.new()
	add_child(final_ghost)
	cyan_material = _line_material(UITheme.CYAN)
	red_material = _line_material(UITheme.error_color())
	visible = false

func show_prediction(result: Dictionary) -> void:
	clear()
	var samples: PackedVector2Array = result.samples
	if samples.size() < 2:
		return
	visible = true
	var mesh := ImmediateMesh.new()
	var offroad_index := int(result.offroad_index)
	if offroad_index < 0:
		_append_path(mesh, samples, 0, samples.size() - 1, cyan_material)
	else:
		_append_path(mesh, samples, 0, offroad_index, cyan_material)
		_append_path(mesh, samples, maxi(offroad_index - 1, 0), samples.size() - 1, red_material)
	line.mesh = mesh
	var times: PackedFloat32Array = result.times
	var next_second := 1
	for i in range(1, samples.size()):
		if times[i] + 0.001 < float(next_second):
			continue
		var marker := Label3D.new()
		marker.text = "%d s" % next_second
		marker.font_size = 24
		marker.pixel_size = 0.008
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.modulate = UITheme.CYAN
		marker.position = Vector3(samples[i].x, 0.43, samples[i].y)
		seconds_root.add_child(marker)
		next_second += 1
	var headings: PackedFloat32Array = result.headings
	final_ghost.replay(PackedVector2Array([samples[0], samples[samples.size() - 1]]), PackedFloat32Array([headings[0], headings[headings.size() - 1]]))
	final_ghost.advance()

func clear() -> void:
	visible = false
	if line != null:
		line.mesh = null
	if final_ghost != null:
		final_ghost.stop()
	if seconds_root != null:
		for child in seconds_root.get_children():
			seconds_root.remove_child(child)
			child.queue_free()

func _append_path(mesh: ImmediateMesh, samples: PackedVector2Array, from_index: int, to_index: int, material: Material) -> void:
	if to_index <= from_index:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material)
	for i in range(from_index, to_index + 1):
		mesh.surface_add_vertex(Vector3(samples[i].x, 0.24, samples[i].y))
	mesh.surface_end()

func _line_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	material.albedo_color = color
	return material
