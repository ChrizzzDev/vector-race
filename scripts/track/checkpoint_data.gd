class_name CheckpointData
extends Resource

@export var host_cell := Vector2i.ZERO
@export_range(0.1, 30.0, 0.1) var bonus_seconds := 3.0

func _init(cell: Vector2i = Vector2i.ZERO, bonus: float = 3.0) -> void:
	host_cell = cell
	bonus_seconds = bonus
