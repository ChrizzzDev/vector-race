class_name TrackKitAlignment
extends RefCounted

# Los GLB del kit miden 1 unidad por celda y traen este desplazamiento interno.
const SOURCE_OFFSET := Vector2(-0.35, -0.65)
const ASPHALT_WIDTH := 0.69
const VISUAL_ROAD_WIDTH := TrackPieceData.ROAD_HALF_WIDTH * 2.0
const ROAD_SURFACE_Y := 0.032

static func model_yaw(piece: TrackPieceData) -> float:
	# Vector2 gira hacia +Y; en el mundo 3D eso corresponde a -Y.
	return -float(piece.rotation) * PI * 0.5

static func model_position(piece: TrackPieceData) -> Vector3:
	var half := float(piece.footprint()) * 0.5
	var source_center := Vector2(half, -half) + SOURCE_OFFSET
	var rotated_center := source_center.rotated(float(piece.rotation) * PI * 0.5)
	var target := piece.center() - rotated_center
	return Vector3(target.x, 0.0, target.y)
