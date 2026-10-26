class_name TrackData
extends Resource

@export var title: String = "Pista nueva"
@export var pieces: Array[TrackPieceData] = []

@export_group("Medallas")
@export_range(1.0, 120.0, 0.1) var medal_time_limit := 6.0
# Fracciones de la distancia total de inicio a meta (0.0 a 1.0).
@export_range(0.0, 1.0, 0.01) var brake_zone_start := 0.35
@export_range(0.0, 1.0, 0.01) var brake_zone_end := 0.65
@export_range(0.0, 8.0, 0.1) var target_finish_speed := 2.0
@export_range(0.05, 2.0, 0.05) var finish_speed_tolerance := 0.25

@export_group("Planeación")
@export_range(0.5, 8.0, 0.1) var planning_speed := 2.5

func duplicate_track() -> TrackData:
	var copy := TrackData.new()
	copy.title = title
	copy.medal_time_limit = medal_time_limit
	copy.brake_zone_start = brake_zone_start
	copy.brake_zone_end = brake_zone_end
	copy.target_finish_speed = target_finish_speed
	copy.finish_speed_tolerance = finish_speed_tolerance
	copy.planning_speed = planning_speed
	for piece in pieces:
		var piece_copy := TrackPieceData.new(piece.kind, piece.cell, piece.rotation)
		piece_copy.escena_visual = piece.escena_visual
		copy.pieces.append(piece_copy)
	return copy
