class_name PlanningTrajectoryView
extends Node3D

var line: MeshInstance3D
var real_line: MeshInstance3D
var seconds_root: Node3D
var vectors_root: Node3D
var cards_root: Control
var label_area := Rect2()
var labels_result: Dictionary = {}
var change_cards: Array[PanelContainer] = []
var hover_card: PanelContainer
var hover_label: Label
var leaders: Array[PackedVector2Array] = []
var turn_root: Node3D
var normal_material: StandardMaterial3D
var final_ghost: Node3D
var ghost_vehicle := -1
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
	var card_layer := CanvasLayer.new()
	card_layer.layer = 0
	add_child(card_layer)
	cards_root = Control.new()
	cards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_layer.add_child(cards_root)
	cards_root.draw.connect(_draw_leaders)
	hover_card = _make_card("")
	hover_label = hover_card.get_child(0) as Label
	hover_card.hide()
	turn_root = Node3D.new()
	add_child(turn_root)
	final_ghost = Node3D.new()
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
	if turn_root != null:
		turn_root.visible = enabled

func show_prediction(result: Dictionary, vehicle_index: int) -> void:
	clear()
	var samples: PackedVector2Array = result.samples
	if samples.size() < 2:
		return
	visible = true
	labels_result = result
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
	for i in range(result.changes.size() - 1):
		var index := int(result.changes[i].index)
		var card := _make_card(_sample_text(index))
		card.set_meta("sample", index)
		change_cards.append(card)
	turn_root.visible = teacher_mode
	_show_final_ghost(result, vehicle_index)

func _show_final_ghost(result: Dictionary, vehicle_index: int) -> void:
	if ghost_vehicle != vehicle_index:
		for child in final_ghost.get_children():
			final_ghost.remove_child(child)
			child.queue_free()
		var model := CarCatalog.instantiate(vehicle_index)
		if model == null:
			ghost_vehicle = -1
			return
		model.scale = Vector3.ONE * CarCatalog.race_scale(vehicle_index)
		model.rotation.y = PI
		_fade_model(model)
		final_ghost.add_child(model)
		ghost_vehicle = vehicle_index
	var point: Vector2 = result.samples[-1]
	var velocity: Vector2 = result.velocities[-1]
	var heading: float = result.headings[-1]
	if velocity.length_squared() > 0.000001:
		heading = atan2(velocity.x, -velocity.y)
	final_ghost.position = Vector3(point.x, 0.0, point.y)
	final_ghost.rotation.y = -heading
	final_ghost.show()

func _fade_model(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in range(node.mesh.get_surface_count()):
			var material := node.get_active_material(i) as BaseMaterial3D
			var translucent := material.duplicate() as BaseMaterial3D if material != null else StandardMaterial3D.new()
			translucent.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			translucent.albedo_color = Color(translucent.albedo_color, translucent.albedo_color.a * 0.42)
			node.set_surface_override_material(i, translucent)
	for child in node.get_children():
		_fade_model(child)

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
		final_ghost.hide()
	if seconds_root != null:
		for child in seconds_root.get_children():
			seconds_root.remove_child(child)
			child.queue_free()
	labels_result = {}
	for card in change_cards:
		cards_root.remove_child(card)
		card.queue_free()
	change_cards.clear()
	if cards_root != null:
		cards_root.hide()
	for root in [vectors_root, turn_root]:
		if root != null:
			for child in root.get_children():
				root.remove_child(child)
				child.queue_free()

func set_label_area(area: Rect2) -> void:
	label_area = area

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	cards_root.visible = visible and teacher_mode and label_area.has_area() and camera != null and not labels_result.is_empty()
	if not cards_root.visible:
		return
	leaders.clear()
	var occupied: Array[Rect2] = []
	var samples: PackedVector2Array = labels_result.samples
	for card in change_cards:
		var index: int = card.get_meta("sample")
		_place_card(card, _screen_point(camera, samples[index]), occupied)
	hover_card.hide()
	var mouse := get_viewport().get_mouse_position()
	if label_area.has_point(mouse):
		var nearest := -1
		var distance := 15.0 * 15.0
		for i in range(samples.size()):
			var point := _screen_point(camera, samples[i])
			var distance_squared := point.distance_squared_to(mouse)
			if distance_squared < distance:
				nearest = i
				distance = distance_squared
		if nearest >= 0 and not _has_change_card(nearest):
			var caption := _sample_text(nearest)
			if hover_label.text != caption:
				hover_label.text = caption
			_place_card(hover_card, _screen_point(camera, samples[nearest]), occupied)
	cards_root.queue_redraw()

func _screen_point(camera: Camera3D, point: Vector2) -> Vector2:
	return camera.unproject_position(Vector3(point.x, 0.31, point.y))

func _has_change_card(index: int) -> bool:
	for card in change_cards:
		if card.visible and int(card.get_meta("sample")) == index:
			return true
	return false

func _make_card(text: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UITheme.make_inset_style())
	cards_root.add_child(panel)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", UITheme.INK)
	panel.add_child(label)
	return panel

func _sample_text(index: int) -> String:
	var v: Vector2 = labels_result.velocities[index]
	var a: Vector2 = labels_result.accelerations[index]
	var caption := "t = %.2f s\nv (%.2f, %.2f) celdas/s\na (%.2f, %.2f) celdas/s²" % [labels_result.times[index], v.x, v.y, a.x, a.y]
	if labels_result.turning[index] and v.length_squared() > 0.000001:
		var components := turn_components(v, a)
		caption += "\naₜ %+.2f · aₙ %.2f celdas/s²" % [components.signed_tangent, components.normal.length()]
		if is_finite(components.radius):
			caption += "\nr = %.2f celdas" % components.radius
	return caption

func _place_card(card: PanelContainer, point: Vector2, occupied: Array[Rect2]) -> void:
	card.hide()
	if not label_area.has_point(point):
		return
	var extent := card.get_combined_minimum_size()
	for offset in [
		Vector2(20, -extent.y - 16), Vector2(-extent.x - 20, -extent.y - 16),
		Vector2(20, 16), Vector2(-extent.x - 20, 16),
		Vector2(-extent.x * 0.5, -extent.y - 32), Vector2(-extent.x * 0.5, 32)
	]:
		var rect := Rect2(point + offset, extent)
		if not label_area.encloses(rect) or occupied.any(func(other: Rect2) -> bool: return other.intersects(rect.grow(6.0))):
			continue
		card.position = rect.position
		card.size = extent
		card.show()
		occupied.append(rect)
		leaders.append(PackedVector2Array([point, point.clamp(rect.position, rect.end)]))
		return

func _draw_leaders() -> void:
	for segment in leaders:
		cards_root.draw_line(segment[0], segment[1], UITheme.NEUTRAL, 1.5, true)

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
