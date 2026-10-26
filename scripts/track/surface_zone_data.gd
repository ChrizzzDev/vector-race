class_name SurfaceZoneData
extends Resource

enum Kind { BOOST, OIL, SAND }

@export var kind: Kind = Kind.BOOST
@export var cell := Vector2i.ZERO
@export_range(0, 3) var rotation := 0
@export_range(0.2, 0.5, 0.05) var radius := 0.42 # celdas desde el centro visual

@export_group("Pad de impulso")
@export_range(0.1, 12.0, 0.1) var pad_acceleration := 3.0 # celdas/s²
@export_range(0.05, 3.0, 0.05) var pad_duration := 0.6 # segundos

@export_group("Aceite/hielo")
@export_range(0.1, 1.0, 0.05) var lateral_friction_factor := 0.45
@export_range(0.1, 1.0, 0.05) var brake_friction_factor := 0.55

@export_group("Arena")
@export_range(0.1, 8.0, 0.1) var sand_deceleration := 2.0 # celdas/s²

func _init(p_kind: Kind = Kind.BOOST, p_cell: Vector2i = Vector2i.ZERO, p_rotation: int = 0) -> void:
	kind = p_kind
	cell = p_cell
	rotation = posmod(p_rotation, 4)

func direction() -> Vector2:
	return Vector2.UP.rotated(float(rotation) * PI * 0.5)

func anchor(host: TrackPieceData) -> Vector2:
	return host.curve().get_closest_point(Vector2(cell) + Vector2.ONE * 0.5)
