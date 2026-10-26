class_name TrackRoadLimits
extends RefCounted

const MARGIN := 0.06
const COYOTE_SECONDS := 0.15
const HALF_WIDTH := TrackPieceData.ROAD_HALF_WIDTH

var segments: Array[Vector2] = []

func configure(track: TrackData) -> void:
	segments.clear()
	for piece in track.pieces:
		var path := piece.curve()
		for i in range(1, path.point_count):
			segments.append(path.get_point_position(i - 1))
			segments.append(path.get_point_position(i))

func distance_to_road(point: Vector2) -> float:
	var nearest := INF
	for i in range(0, segments.size(), 2):
		var start := segments[i]
		var edge := segments[i + 1] - start
		var fraction := clampf((point - start).dot(edge) / maxf(edge.length_squared(), 0.000001), 0.0, 1.0)
		nearest = minf(nearest, point.distance_to(start + edge * fraction))
	return nearest
