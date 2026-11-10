class_name PlanningTrajectoryView
extends Node3D

var line: MeshInstance3D
var real_line: MeshInstance3D
var seconds_root: Node3D
var vectors_root: Node3D
var numbers_root: Node3D
var turn_root: Node3D
var normal_material: StandardMaterial3D
var final_ghost: GhostCar
var cyan_material: StandardMaterial3D
var red_material: StandardMaterial3D
var cyan_glow: StandardMaterial3D
var red_glow: StandardMaterial3D
var gold_material: StandardMaterial3D
var magenta_material: StandardMaterial3D
var teacher_mode := false
var real_samples := PackedVector2Array()
var real_times := PackedFloat32Array()
var next_real_sample := 0.1

func _ready() -> void:
	line = MeshInstance3D.new()
	add_child(line)
	real_line = MeshInstance3D.new()
	add_child(real_line)
	seconds_root = Node3D.new()
	add_child(seconds_root)
	vectors_root = Node3D.new()
	add_child(vectors_root)
	numbers_root = Node3D.new()
	add_child(numbers_root)
	turn_root = Node3D.new()
	add_child(turn_root)
	final_ghost = GhostCar.new()
	add_child(final_ghost)
	cyan_material = _line_material(UITheme.CYAN)
	red_material = _line_material(UITheme.error_color())
	cyan_glow = _glow_material(UITheme.CYAN)
	red_glow = _glow_material(UITheme.error_color())
	gold_material = _line_material(UITheme.GOLD)
	normal_material = _line_material(UITheme.LILAC)
	magenta_material = _line_material(UITheme.MAGENTA)
	visible = false

func set_teacher_mode(enabled: bool) -> void:
	teacher_mode = enabled
	if numbers_root != null:
		numbers_root.visible = enabled
		turn_root.visible = enabled

func show_prediction(result: Dictionary) -> void:
	clear()
	var samples: PackedVector2Array = result.samples
	if samples.size() < 2:
		return
	visible = true
	var mesh := ImmediateMesh.new()
	var offroad_index := int(result.offroad_index)
	if offroad_index < 0:
		_trace(mesh, samples, cyan_material, cyan_glow, 0.24)
	else:
		var inside := samples.slice(0, offroad_index)
		inside.append(result.exit_point)
		var outside := PackedVector2Array([result.exit_point])
		outside.append_array(samples.slice(offroad_index))
		_trace(mesh, inside, cyan_material, cyan_glow, 0.24)
		_trace(mesh, outside, red_material, red_glow, 0.24)
		_mark_exit(result)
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
	var last_arrow_time := -INF
	for i in range(1, samples.size()):
		if not result.turning[i] or times[i] - last_arrow_time < 0.28:
			continue
		last_arrow_time = times[i]
		var components := turn_components(result.velocities[i], result.accelerations[i])
		_draw_vector(samples[i], components.tangent, UITheme.GOLD, gold_material, "aₜ", 0.13, turn_root)
		_draw_vector(samples[i], components.normal, UITheme.LILAC, normal_material, "aₙ", 0.13, turn_root)
	for change in result.changes:
		var index := int(change.index)
		if index < 0 or index >= samples.size():
			continue
		var point := samples[index]
		_draw_vector(point, change.velocity, UITheme.CYAN, cyan_material, "v", 0.16)
		if not result.turning[index]:
			_draw_vector(point, change.acceleration, UITheme.GOLD, gold_material, "a", 0.12)
		var numbers := Label3D.new()
		var velocity: Vector2 = change.velocity
		var acceleration: Vector2 = change.acceleration
		numbers.text = "v=(%.2f, %.2f)  a=(%.2f, %.2f)" % [velocity.x, velocity.y, acceleration.x, acceleration.y]
		if result.turning[index] and velocity.length_squared() > 0.000001:
			var components := turn_components(velocity, acceleration)
			numbers.text += "\naₜ %+.2f · aₙ %.2f celdas/s²" % [components.signed_tangent, components.normal.length()]
			if is_finite(components.radius):
				numbers.text += " · r %.2f celdas" % components.radius
		numbers.font_size = 22
		numbers.pixel_size = 0.006
		numbers.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		numbers.modulate = UITheme.INK
		numbers.position = Vector3(point.x, 0.67, point.y)
		numbers_root.add_child(numbers)
	numbers_root.visible = teacher_mode
	turn_root.visible = teacher_mode
	var headings: PackedFloat32Array = result.headings
	final_ghost.replay(PackedVector2Array([samples[0], samples[samples.size() - 1]]), PackedFloat32Array([headings[0], headings[headings.size() - 1]]))
	final_ghost.advance()

func clear() -> void:
	visible = false
	if line != null:
		line.mesh = null
	if real_line != null:
		real_line.mesh = null
	real_samples.clear()
	real_times.clear()
	next_real_sample = 0.1
	if final_ghost != null:
		final_ghost.stop()
	if seconds_root != null:
		for child in seconds_root.get_children():
			seconds_root.remove_child(child)
			child.queue_free()
	for root in [vectors_root, numbers_root, turn_root]:
		if root != null:
			for child in root.get_children():
				root.remove_child(child)
				child.queue_free()

func start_real(point: Vector2) -> void:
	real_samples = PackedVector2Array([point])
	real_times = PackedFloat32Array([0.0])
	next_real_sample = 0.1
	if real_line != null:
		real_line.mesh = null
	visible = true

func append_real(point: Vector2, elapsed: float, force: bool = false) -> void:
	if not force and elapsed + 0.0001 < next_real_sample:
		return
	if real_samples.is_empty():
		start_real(point)
	if real_times[real_times.size() - 1] < elapsed - 0.0001:
		real_samples.append(point)
		real_times.append(elapsed)
	next_real_sample = floorf(elapsed * 10.0 + 0.0001) * 0.1 + 0.1
	var mesh := ImmediateMesh.new()
	_append_path(mesh, real_samples, 0, real_samples.size() - 1, magenta_material)
	real_line.mesh = mesh

func maximum_error(prediction: Dictionary) -> float:
	var samples: PackedVector2Array = prediction.samples
	var times: PackedFloat32Array = prediction.times
	if samples.is_empty() or real_samples.is_empty():
		return INF
	var maximum := 0.0
	var cursor := 0
	for i in range(real_samples.size()):
		var elapsed := real_times[i]
		while cursor + 1 < times.size() and times[cursor + 1] < elapsed:
			cursor += 1
		var expected := samples[cursor]
		if cursor + 1 < times.size():
			var duration := times[cursor + 1] - times[cursor]
			expected = samples[cursor].lerp(samples[cursor + 1], clampf((elapsed - times[cursor]) / maxf(duration, 0.0001), 0.0, 1.0))
		maximum = maxf(maximum, real_samples[i].distance_to(expected))
	return maximum

static func turn_components(velocity: Vector2, acceleration: Vector2) -> Dictionary:
	var direction := velocity.normalized()
	var signed_tangent := acceleration.dot(direction)
	var tangent := direction * signed_tangent
	var normal := acceleration - tangent if not direction.is_zero_approx() else Vector2.ZERO
	var normal_magnitude := normal.length()
	var radius := velocity.length_squared() / normal_magnitude if normal_magnitude > 0.0001 else INF
	return {"tangent": tangent, "signed_tangent": signed_tangent, "normal": normal, "radius": radius}

func _draw_vector(point: Vector2, vector: Vector2, color: Color, material: Material, letter: String, factor: float, root: Node3D = null) -> void:
	var parent := root if root != null else vectors_root
	if vector.length() < 0.01:
		return
	var length := minf(vector.length() * factor, 0.85)
	var direction := vector.normalized()
	var start := Vector3(point.x, 0.32, point.y)
	var finish := start + Vector3(direction.x, 0.0, direction.y) * length
	var side := Vector3(-direction.y, 0.0, direction.x) * 0.06
	var back := Vector3(direction.x, 0.0, direction.y) * 0.11
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
	for pair in [[start, finish], [finish, finish - back + side], [finish, finish - back - side]]:
		mesh.surface_add_vertex(pair[0])
		mesh.surface_add_vertex(pair[1])
	mesh.surface_end()
	var arrow := MeshInstance3D.new()
	arrow.mesh = mesh
	parent.add_child(arrow)
	var label := Label3D.new()
	label.text = letter
	label.font_size = 26
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	label.position = finish + Vector3(0.0, 0.1, 0.0)
	parent.add_child(label)

func _mark_exit(result: Dictionary) -> void:
	var point: Vector2 = result.exit_point
	var marker := Label3D.new()
	marker.text = "X"
	marker.font = UITheme.DISPLAY_FONT
	marker.font_size = 40
	marker.pixel_size = 0.008
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	marker.modulate = UITheme.error_color()
	marker.position = Vector3(point.x, 0.34, point.y)
	seconds_root.add_child(marker)
	var caption := Label3D.new()
	caption.text = "Sales en t = %.1f s\nHasta %.2f celdas del borde" % [result.exit_time, result.outside_distance]
	caption.font_size = 28
	caption.pixel_size = 0.008
	caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	caption.no_depth_test = true
	caption.modulate = UITheme.INK
	caption.position = marker.position + Vector3.UP * 0.38
	seconds_root.add_child(caption)

func _trace(mesh: ImmediateMesh, points: PackedVector2Array, color: Material, glow: Material, height: float) -> void:
	_ribbon(mesh, points, glow, height - 0.006, 0.108)
	_ribbon(mesh, points, color, height, 0.036)

func _ribbon(mesh: ImmediateMesh, points: PackedVector2Array, material: Material, height: float, width: float) -> void:
	if points.size() < 2:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, material)
	for i in range(points.size()):
		var tangent := points[mini(i + 1, points.size() - 1)] - points[maxi(0, i - 1)]
		var side := tangent.normalized().orthogonal() * width
		mesh.surface_add_vertex(Vector3(points[i].x + side.x, height, points[i].y + side.y))
		mesh.surface_add_vertex(Vector3(points[i].x - side.x, height, points[i].y - side.y))
	mesh.surface_end()

func _glow_material(color: Color) -> StandardMaterial3D:
	var material := _line_material(Color(color, 0.24))
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = -1
	return material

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
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material
