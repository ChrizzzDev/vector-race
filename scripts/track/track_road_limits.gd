class_name TrackRoadLimits
extends RefCounted

const MARGIN := 0.06
const COYOTE_SECONDS := 0.15
const HALF_WIDTH := TrackPieceData.ROAD_HALF_WIDTH

var segments: Array[Vector2] = []
var segment_widths: Array[Vector2] = []

func configure(track: TrackData) -> void:
	segments.clear()
	segment_widths.clear()
	for piece in track.pieces:
		var path := piece.curve()
		for i in range(1, path.point_count):
			segments.append(path.get_point_position(i - 1))
			segments.append(path.get_point_position(i))
			segment_widths.append(piece.half_widths_at(float(i - 1) / float(path.point_count - 1)))
			segment_widths.append(piece.half_widths_at(float(i) / float(path.point_count - 1)))

func distance_to_road(point: Vector2) -> float:
	var nearest := INF
	for i in range(0, segments.size(), 2):
		var start := segments[i]
		var edge := segments[i + 1] - start
		var fraction := clampf((point - start).dot(edge) / maxf(edge.length_squared(), 0.000001), 0.0, 1.0)
		nearest = minf(nearest, point.distance_to(start + edge * fraction))
	return nearest

func distance_for_road_rule(point: Vector2) -> float:
	# Mantiene el umbral anterior para la carretera estándar y usa el semiancho real de cada pieza.
	var nearest := INF
	for i in range(0, segments.size(), 2):
		var start := segments[i]
		var edge := segments[i + 1] - start
		var fraction := clampf((point - start).dot(edge) / maxf(edge.length_squared(), 0.000001), 0.0, 1.0)
		var width := lerpf(segment_widths[i].x, segment_widths[i + 1].x, fraction)
		var distance := point.distance_to(start + edge * fraction)
		nearest = minf(nearest, maxf(0.0, distance - width + HALF_WIDTH))
	return nearest

func clearance_to_road(point: Vector2) -> float:
	var clearance := INF
	for i in range(0, segments.size(), 2):
		var start := segments[i]
		var edge := segments[i + 1] - start
		var fraction := clampf((point - start).dot(edge) / maxf(edge.length_squared(), 0.000001), 0.0, 1.0)
		var half_width := lerpf(segment_widths[i].x, segment_widths[i + 1].x, fraction)
		clearance = minf(clearance, point.distance_to(start + edge * fraction) - half_width)
	return clearance
