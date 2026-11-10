class_name TrackPieceView
extends Node3D

const STYLED_SURFACE_Y := 0.032
const MARK_Y := 0.043
const KERB_SUBDIVISIONS := 4
const KERB_RED := Color("e95360")
const PAINT_CREAM := Color("fff0d3")

static var asphalt_material := _make_asphalt()
static var kit_base_material := _make_kit_base()

static func _make_asphalt() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/editor/asphalt.gdshader")
	return material

static func _make_kit_base() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = TrackCellSlab.ROADSIDE_TOP
	material.roughness = 1.0
	return material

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
	var scene := piece.escena_visual
	if scene != null:
		var model := scene.instantiate() as Node3D
		model.position = TrackKitAlignment.model_position(piece)
		model.rotation.y = TrackKitAlignment.model_yaw(piece)
		body.add_child(model)
		if scene == TrackPieceData.default_visual_scene(piece.kind):
			_apply_kit_base(model)
	_add_width_surface(piece)
	if piece.kind == TrackPieceData.Kind.FINISH:
		_add_finish_marks(piece.curve())
	if ghost:
		var ghost_material := StandardMaterial3D.new()
		ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost_material.albedo_color = Color(0.35, 0.95, 1.0, 0.45)
		_tint_ghost(body, ghost_material)

func _apply_kit_base(node: Node) -> void:
	if node is MeshInstance3D:
		node.material_override = kit_base_material
	for child in node.get_children():
		_apply_kit_base(child)

func _add_width_surface(piece: TrackPieceData) -> void:
	var path := _visual_path(piece)
	var length := path.get_baked_length()
	var kerb_count := maxi(2, 2 * roundi(length / 0.32))
	var sections := _road_sections(piece, path, length, kerb_count * KERB_SUBDIVISIONS)
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(sections.size()):
		var section := sections[i]
		vertices.append(Vector3(section[0].x, STYLED_SURFACE_Y, section[0].y))
		vertices.append(Vector3(section[1].x, STYLED_SURFACE_Y, section[1].y))
		if i > 0:
			var base := i * 2
			indices.append_array(PackedInt32Array([base - 2, base, base - 1, base - 1, base, base + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = asphalt_material
	body.add_child(view)
	_add_width_marks(piece, path, length, sections)

func _road_sections(piece: TrackPieceData, path: Curve2D, length: float, steps: int) -> Array[PackedVector2Array]:
	var sections: Array[PackedVector2Array] = []
	var minimum := Vector2(piece.cell)
	var maximum := minimum + Vector2(piece.footprint_size())
	for i in range(steps + 1):
		var fraction := float(i) / float(steps)
		var distance := length * fraction
		var center := path.sample_baked(distance)
		var before := path.sample_baked(maxf(0.0, distance - 0.035))
		var after := path.sample_baked(minf(length, distance + 0.035))
		var tangent := (after - before).normalized()
		if i == 0 or i == steps:
			# Empata la sección con la pieza vecina en el puerto de la cuadrícula.
			tangent = Vector2(signf(tangent.x), 0) if absf(tangent.x) > absf(tangent.y) else Vector2(0, signf(tangent.y))
		var normal := tangent.orthogonal()
		var widths := piece.half_widths_at(fraction)
		var left := center + normal * widths.x
		var right := center - normal * widths.y
		sections.append(PackedVector2Array([
			left.clamp(minimum, maximum), right.clamp(minimum, maximum),
			(left - normal * 0.08).clamp(minimum, maximum),
			(right + normal * 0.08).clamp(minimum, maximum)
		]))
	return sections

func _add_width_marks(piece: TrackPieceData, path: Curve2D, length: float, sections: Array[PackedVector2Array]) -> void:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := sections.size() - 1
	for i in range(steps):
		var start := sections[i]
		var finish := sections[i + 1]
		var stripe := floori(float(i) / KERB_SUBDIVISIONS)
		var color := KERB_RED if stripe % 2 == 0 else PAINT_CREAM
		for side in range(2):
			_add_mark_quad(mesh, start[side], start[side + 2], finish[side + 2], finish[side], color)
		if i % (KERB_SUBDIVISIONS * 2) == 0:
			var start_distance := length * (float(i) + 0.6) / float(steps)
			var finish_distance := length * (float(i) + 3.4) / float(steps)
			_add_mark_segment(mesh, path.sample_baked(start_distance), path.sample_baked(finish_distance), 0.012, PAINT_CREAM)
	if piece.kind == TrackPieceData.Kind.START:
		var middle := path.sample_baked(length * 0.5)
		var forward := (path.get_point_position(path.point_count - 1) - path.get_point_position(0)).normalized()
		_add_mark_segment(mesh, middle - forward * 0.15, middle + forward * 0.15, 0.025, Color("f5c64a"))
		_add_mark_segment(mesh, middle + forward * 0.15, middle + forward * 0.03 + forward.orthogonal() * 0.10, 0.02, Color("f5c64a"))
		_add_mark_segment(mesh, middle + forward * 0.15, middle + forward * 0.03 - forward.orthogonal() * 0.10, 0.02, Color("f5c64a"))
	mesh.surface_end()
	var marks := MeshInstance3D.new()
	marks.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	marks.material_override = material
	body.add_child(marks)

func _visual_path(piece: TrackPieceData) -> Curve2D:
	var path := piece.curve()
	if piece.kind not in [TrackPieceData.Kind.START, TrackPieceData.Kind.FINISH]:
		return path
	var full := Curve2D.new()
	var first := path.get_point_position(0)
	var last := path.get_point_position(path.point_count - 1)
	if piece.kind == TrackPieceData.Kind.START:
		full.add_point(first - (last - first))
		full.add_point(last)
	else:
		full.add_point(first)
		full.add_point(last + (last - first))
	return full

func _tint_ghost(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = material
	for child in node.get_children():
		_tint_ghost(child, material)

func _add_finish_marks(path: Curve2D) -> void:
	var finish := path.get_point_position(path.point_count - 1)
	var tangent := (finish - path.get_point_position(path.point_count - 2)).normalized()
	var normal := Vector2(-tangent.y, tangent.x)
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_width := TrackPieceData.ROAD_HALF_WIDTH - 0.09
	var tile_width := half_width * 2.0 / 8.0
	for row in range(2):
		for column in range(8):
				var center := finish - tangent * (0.10 + row * 0.12) + normal * (-half_width + tile_width * (column + 0.5))
				var color := PAINT_CREAM if (row + column) % 2 == 0 else Color("1a2030")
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
	_add_mark_quad(mesh, start + side, start - side, finish - side, finish + side, color)

func _add_mark_quad(mesh: ImmediateMesh, a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	for point in [a, b, c, a, c, d]:
		mesh.surface_set_color(color)
		mesh.surface_add_vertex(Vector3(point.x, MARK_Y, point.y))

func land() -> void:
	body.position.y = 1.2
	body.scale = Vector3(0.85, 1.15, 0.85)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(body, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(body, "scale", Vector3(1.12, 0.78, 1.12), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(body, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_SINE)
