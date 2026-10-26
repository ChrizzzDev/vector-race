class_name TrackData
extends Resource

const BASE_WIDTH := 12
const BASE_HEIGHT := 9
const MAX_WIDTH := 24
const MAX_HEIGHT := 18

@export var title: String = "Pista nueva"
@export var pieces: Array[TrackPieceData] = []
@export var checkpoints: Array[CheckpointData] = []
@export var surface_zones: Array[SurfaceZoneData] = []
@export_group("Cuadrícula")
@export var grid_origin := Vector2i.ZERO
@export_range(12, 24, 1) var grid_width := BASE_WIDTH
@export_range(9, 18, 1) var grid_height := BASE_HEIGHT

func can_fit_piece(piece: TrackPieceData) -> bool:
	var minimum := Vector2i(mini(grid_origin.x, piece.cell.x), mini(grid_origin.y, piece.cell.y))
	var current_end := grid_origin + Vector2i(grid_width, grid_height)
	var piece_end := piece.cell + Vector2i.ONE * piece.footprint()
	var maximum := Vector2i(maxi(current_end.x, piece_end.x), maxi(current_end.y, piece_end.y))
	return maximum.x - minimum.x <= MAX_WIDTH and maximum.y - minimum.y <= MAX_HEIGHT

func expand_for_piece(piece: TrackPieceData) -> void:
	var left := mini(grid_origin.x, piece.cell.x)
	var top := mini(grid_origin.y, piece.cell.y)
	var right := maxi(grid_origin.x + grid_width, piece.cell.x + piece.footprint())
	var bottom := maxi(grid_origin.y + grid_height, piece.cell.y + piece.footprint())
	if piece.cell.x == left and right - left < MAX_WIDTH:
		left -= 1
	if piece.cell.y == top and bottom - top < MAX_HEIGHT:
		top -= 1
	if piece.cell.x + piece.footprint() == right and right - left < MAX_WIDTH:
		right += 1
	if piece.cell.y + piece.footprint() == bottom and bottom - top < MAX_HEIGHT:
		bottom += 1
	grid_origin = Vector2i(left, top)
	grid_width = right - left
	grid_height = bottom - top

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
	copy.grid_origin = grid_origin
	copy.grid_width = grid_width
	copy.grid_height = grid_height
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
	for checkpoint in checkpoints:
		copy.checkpoints.append(CheckpointData.new(checkpoint.host_cell, checkpoint.bonus_seconds))
	for zone in surface_zones:
		var zone_copy := SurfaceZoneData.new(zone.kind, zone.cell, zone.rotation)
		zone_copy.pad_acceleration = zone.pad_acceleration
		zone_copy.radius = zone.radius
		zone_copy.pad_duration = zone.pad_duration
		zone_copy.lateral_friction_factor = zone.lateral_friction_factor
		zone_copy.brake_friction_factor = zone.brake_friction_factor
		zone_copy.sand_deceleration = zone.sand_deceleration
		copy.surface_zones.append(zone_copy)
	return copy
