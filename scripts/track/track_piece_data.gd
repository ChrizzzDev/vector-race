class_name TrackPieceData
extends Resource

enum Kind { STRAIGHT, CORNER, WIDE_CORNER, START, FINISH, S_CURVE, LONG_STRAIGHT, WIDE_STRAIGHT, WIDTH_TRANSITION }
const ROAD_HALF_WIDTH := 0.45
const WIDE_HALF_WIDTH := 0.75

@export var kind: Kind = Kind.STRAIGHT
@export var cell := Vector2i.ZERO
@export_range(0, 3) var rotation: int = 0
var _visual_override: PackedScene
@export var escena_visual: PackedScene:
	get:
		return _visual_override if _visual_override != null else default_visual_scene(kind)
	set(value):
		_visual_override = value

func _init(p_kind: Kind = Kind.STRAIGHT, p_cell: Vector2i = Vector2i.ZERO, p_rotation: int = 0) -> void:
	kind = p_kind
	cell = p_cell
	rotation = posmod(p_rotation, 4)

static func default_visual_scene(piece_kind: Kind) -> PackedScene:
	var path := "res://assets/track_kit/roadStraight.glb"
	match piece_kind:
		Kind.CORNER: path = "res://assets/track_kit/roadCornerSmall.glb"
		Kind.WIDE_CORNER: path = "res://assets/track_kit/roadCornerLarge.glb"
		Kind.START: path = "res://assets/track_kit/roadStraightArrow.glb"
		Kind.S_CURVE: path = "res://assets/track_kit/roadCurved.glb"
		Kind.LONG_STRAIGHT: path = "res://assets/track_kit/roadStraightLong.glb"
		Kind.WIDE_STRAIGHT: path = "res://assets/track_kit/roadStraightLong.glb"
		Kind.WIDTH_TRANSITION: return null
	return load(path) as PackedScene

func footprint() -> int:
	var size := footprint_size()
	return maxi(size.x, size.y)

func footprint_size() -> Vector2i:
	if kind == Kind.LONG_STRAIGHT:
		return Vector2i(2, 1) if rotation % 2 == 1 else Vector2i(1, 2)
	if kind == Kind.WIDTH_TRANSITION:
		return Vector2i(2, 3) if rotation % 2 == 1 else Vector2i(3, 2)
	if kind == Kind.WIDE_STRAIGHT:
		return Vector2i(2, 3) if rotation % 2 == 1 else Vector2i(3, 2)
	return Vector2i(2, 2) if kind in [Kind.WIDE_CORNER, Kind.S_CURVE] else Vector2i.ONE

func center() -> Vector2:
	return Vector2(cell) + Vector2(footprint_size()) * 0.5

func half_widths_at(fraction: float) -> Vector2:
	if kind == Kind.WIDTH_TRANSITION:
		var width := lerpf(WIDE_HALF_WIDTH, ROAD_HALF_WIDTH, clampf(fraction, 0.0, 1.0))
		return Vector2(width, width)
	if kind == Kind.WIDE_STRAIGHT:
		return Vector2(WIDE_HALF_WIDTH, WIDE_HALF_WIDTH)
	return Vector2(ROAD_HALF_WIDTH, ROAD_HALF_WIDTH)

func curve() -> Curve2D:
	# La física futura usará estos puntos 2D; la vista usa (x, 0, y).
	var result := Curve2D.new()
	result.bake_interval = 0.05
	var local_points: Array[Vector2] = []
	match kind:
		Kind.STRAIGHT:
			local_points = [Vector2(0.0, 0.5), Vector2(0.0, -0.5)]
		Kind.LONG_STRAIGHT:
			local_points = [Vector2(0.0, 1.0), Vector2(0.0, -1.0)]
		Kind.WIDE_STRAIGHT:
			local_points = [Vector2(0.0, 1.0), Vector2(0.0, -1.0)]
		Kind.WIDTH_TRANSITION:
			local_points = [Vector2(0.0, 1.0), Vector2(0.0, -1.0)]
		Kind.START:
			local_points = [Vector2.ZERO, Vector2(0.0, -0.5)]
		Kind.FINISH:
			local_points = [Vector2(0.0, 0.5), Vector2.ZERO]
		Kind.S_CURVE:
			# Cambio lateral de una celda en dos celdas de avance, con tangentes casi verticales en ambos puertos.
			for i in range(17):
				var t := float(i) / 16.0
				var shift := t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
				local_points.append(Vector2(-0.5 + shift, 1.0 - 2.0 * t))
		Kind.CORNER, Kind.WIDE_CORNER:
			# La curva 2×2 entra y sale por el centro de una celda del borde.
			var radius := 1.5 if kind == Kind.WIDE_CORNER else 0.5
			var arc_center := Vector2(1.0, -1.0) if kind == Kind.WIDE_CORNER else Vector2(0.5, -0.5)
			for i in range(17):
				var angle := PI - float(i) * PI / 32.0
				local_points.append(arc_center + Vector2(cos(angle), sin(angle)) * radius)
	for point in local_points:
		result.add_point(center() + point.rotated(float(rotation) * PI * 0.5))
	return result

func ports() -> Array[Vector2]:
	var path := curve()
	if kind == Kind.START:
		return [path.get_point_position(1)]
	if kind == Kind.FINISH:
		return [path.get_point_position(0)]
	return [path.get_point_position(0), path.get_point_position(path.point_count - 1)]

func port_direction(index: int) -> Vector2:
	# Dirección hacia fuera de la pieza en cada puerto.
	var path := curve()
	if kind == Kind.START:
		return (path.get_point_position(1) - path.get_point_position(0)).normalized()
	if kind == Kind.FINISH or index == 0:
		return (path.get_point_position(0) - path.get_point_position(1)).normalized()
	var last := path.point_count - 1
	return (path.get_point_position(last) - path.get_point_position(last - 1)).normalized()
