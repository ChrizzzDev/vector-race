extends SceneTree

func _initialize() -> void:
	var track := (load("res://tracks/01_facil.tres") as TrackData).duplicate_track()
	track.checkpoints.append(CheckpointData.new(Vector2i(5, 6)))
	track.checkpoints.append(CheckpointData.new(Vector2i(5, 5), 4.5))
	var valid := TrackValidator.validate(track)
	assert(valid.ok, valid.message)
	assert(valid.checkpoints.size() == 2)
	assert(valid.checkpoints[0].progress < valid.checkpoints[1].progress)
	assert(track.duplicate_track().checkpoints[1].bonus_seconds == 4.5)
	var path := "user://checkpoint_smoke.tres"
	assert(ResourceSaver.save(track, path) == OK)
	var loaded := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as TrackData
	assert(loaded != null and loaded.checkpoints.size() == 2)
	assert(loaded.checkpoints[1].bonus_seconds == 4.5)
	assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK)
	track.checkpoints.reverse()
	assert(not TrackValidator.validate(track).ok)
	print("OK: checkpoint ordenado, duplicación y guardado .tres")
	quit(0)
