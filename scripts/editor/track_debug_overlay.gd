class_name TrackDebugOverlay
extends Node3D

const PATH_COLOR := Color(0.1, 1.0, 0.95)
const WIDTH_COLOR := Color(1.0, 0.1, 0.75)
const CELL_COLOR := Color(1.0, 0.86, 0.15)
const ENTRY_COLOR := Color(0.2, 1.0, 0.25)
const EXIT_COLOR := Color(1.0, 0.32, 0.2)
const HEIGHT := 0.14

func rebuild(track: TrackData) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if track.pieces.is_empty():
		return
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for piece in track.pieces:
		_draw_piece(lines, piece)
	lines.surface_end()
	var view := MeshInstance3D.new()
	view.mesh = lines
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.no_depth_test = true
	view.material_override = material
	add_child(view)

func _draw_piece(lines: ImmediateMesh, piece: TrackPieceData) -> void:
	var size := piece.footprint_size()
	var x := float(piece.cell.x)
	var z := float(piece.cell.y)
	for dx in range(size.x):
		for dz in range(size.y):
			var corners := [Vector2(x + dx, z + dz), Vector2(x + dx + 1, z + dz), Vector2(x + dx + 1, z + dz + 1), Vector2(x + dx, z + dz + 1)]
			for edge in range(4):
				_line(lines, corners[edge], corners[(edge + 1) % 4], CELL_COLOR)
	var path := piece.curve()
	for i in range(1, path.point_count):
		var start := path.get_point_position(i - 1)
		var finish := path.get_point_position(i)
		_line(lines, start, finish, PATH_COLOR)
		var tangent := (finish - start).normalized()
		var normal := Vector2(-tangent.y, tangent.x)
		var start_widths := piece.half_widths_at(float(i - 1) / float(path.point_count - 1))
		var end_widths := piece.half_widths_at(float(i) / float(path.point_count - 1))
		_line(lines, start + normal * start_widths.x, finish + normal * end_widths.x, WIDTH_COLOR)
		_line(lines, start - normal * start_widths.y, finish - normal * end_widths.y, WIDTH_COLOR)
	var first := path.get_point_position(0)
	var last := path.get_point_position(path.point_count - 1)
	var first_direction := (path.get_point_position(1) - first).normalized()
	var last_direction := (last - path.get_point_position(path.point_count - 2)).normalized()
	_port(lines, first, first_direction, ENTRY_COLOR)
	_port(lines, last, last_direction, EXIT_COLOR)
	for point in piece.ports():
		for i in range(12):
			var angle := float(i) * TAU / 12.0
			var next_angle := float(i + 1) * TAU / 12.0
			_line(lines, point + Vector2.from_angle(angle) * 0.1, point + Vector2.from_angle(next_angle) * 0.1, ENTRY_COLOR)

func _port(lines: ImmediateMesh, point: Vector2, direction: Vector2, color: Color) -> void:
	_line(lines, point + Vector2(-0.07, 0), point + Vector2(0.07, 0), color)
	_line(lines, point + Vector2(0, -0.07), point + Vector2(0, 0.07), color)
	var tip := point + direction * 0.22
	_line(lines, point, tip, color)
	var side := Vector2(-direction.y, direction.x) * 0.06
	_line(lines, tip, tip - direction * 0.08 + side, color)
	_line(lines, tip, tip - direction * 0.08 - side, color)

func _line(lines: ImmediateMesh, start: Vector2, finish: Vector2, color: Color) -> void:
	lines.surface_set_color(color)
	lines.surface_add_vertex(Vector3(start.x, HEIGHT, start.y))
	lines.surface_set_color(color)
	lines.surface_add_vertex(Vector3(finish.x, HEIGHT, finish.y))
