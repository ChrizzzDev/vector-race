class_name TrackKitAlignment
extends RefCounted

# Los GLB del kit miden 1 unidad por celda y traen este desplazamiento interno.
const SOURCE_OFFSET := Vector2(-0.35, -0.65)
const ASPHALT_WIDTH := 0.69
const VISUAL_ROAD_WIDTH := TrackPieceData.ROAD_HALF_WIDTH * 2.0
const ROAD_SURFACE_Y := 0.011

static func model_angle(piece: TrackPieceData) -> float:
	var quarter_turn := -1 if piece.kind == TrackPieceData.Kind.CORNER or piece.kind == TrackPieceData.Kind.WIDE_CORNER else 0
	return float(piece.rotation + quarter_turn) * PI * 0.5

static func model_yaw(piece: TrackPieceData) -> float:
	# Vector2 gira hacia +Y; en el mundo 3D eso corresponde a -Y.
	return -model_angle(piece)

static func model_position(piece: TrackPieceData) -> Vector3:
	if piece.kind == TrackPieceData.Kind.S_CURVE:
		var source_center := (Vector2(0.25, -1.0) + SOURCE_OFFSET).rotated(model_angle(piece))
		var aligned := piece.center() - source_center
		return Vector3(aligned.x, 0.0, aligned.y)
	if piece.kind == TrackPieceData.Kind.LONG_STRAIGHT:
		var source_center := (Vector2(0.5, -1.0) + SOURCE_OFFSET).rotated(model_angle(piece))
		var aligned := piece.center() - source_center
		return Vector3(aligned.x, 0.0, aligned.y)
	if piece.kind == TrackPieceData.Kind.WIDE_STRAIGHT:
		var source_center := (Vector2(1.0, -1.0) + SOURCE_OFFSET).rotated(model_angle(piece))
		var aligned := piece.center() - source_center
		return Vector3(aligned.x, 0.0, aligned.y)
	var half := float(piece.footprint()) * 0.5
	var source_center := Vector2(half, -half) + SOURCE_OFFSET
	var rotated_center := source_center.rotated(model_angle(piece))
	var target := piece.center() - rotated_center
	return Vector3(target.x, 0.0, target.y)
