extends SceneTree

func _initialize() -> void:
	var track := (load("res://tracks/01_facil.tres") as TrackData).duplicate_track()
	var boost := SurfaceZoneData.new(SurfaceZoneData.Kind.BOOST, Vector2i(5, 6), 1)
	boost.pad_acceleration = 4.2
	boost.pad_duration = 0.75
	track.surface_zones.append(boost)
	track.surface_zones.append(SurfaceZoneData.new(SurfaceZoneData.Kind.SAND, Vector2i(5, 5)))
	assert(TrackValidator.validate(track).ok)
	assert(boost.direction().is_equal_approx(Vector2.RIGHT))
	var copy := track.duplicate_track()
	assert(copy.surface_zones[0].pad_acceleration == 4.2)
	assert(copy.surface_zones[0].pad_duration == 0.75)
	var path := "user://surface_zone_smoke.tres"
	assert(ResourceSaver.save(copy, path) == OK)
	var loaded := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as TrackData
	assert(loaded != null and loaded.surface_zones.size() == 2)
	assert(loaded.surface_zones[0].rotation == 1)
	assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK)
	track.surface_zones.append(SurfaceZoneData.new(SurfaceZoneData.Kind.OIL, Vector2i(5, 5)))
	assert(not TrackValidator.validate(track).ok)
	print("OK: superficies, parámetros, validación y .tres")
	quit(0)
