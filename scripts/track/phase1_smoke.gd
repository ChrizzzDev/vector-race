extends SceneTree

# Ejecutar con: Godot --headless --path . --script res://scripts/track/phase1_smoke.gd
func _initialize() -> void:
	for name in ["primer_tramo", "curva_amplia"]:
		var path: String = "res://tracks/%s.tres" % name
		var track := load(path) as TrackData
		if track == null:
			_fail("No se pudo cargar " + path)
			return
		var result := TrackValidator.validate(track)
		if not result.ok or result.points.size() < 2:
			_fail("Ruta inválida en " + name + ": " + result.message)
			return
		print("OK: ", name, " (", result.points.size(), " puntos)")
	var broken := (load("res://tracks/primer_tramo.tres") as TrackData).duplicate_track()
	broken.pieces.remove_at(1)
	if TrackValidator.validate(broken).ok:
		_fail("La validación aceptó una ruta cortada")
		return
	var directory := ProjectSettings.globalize_path("user://tracks")
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("No se pudo crear el directorio de guardado")
		return
	var save_path := "user://tracks/phase1_smoke.tres"
	var original := (load("res://tracks/curva_amplia.tres") as TrackData).duplicate_track()
	if ResourceSaver.save(original, save_path) != OK:
		_fail("No se pudo guardar la pista")
		return
	var reloaded := load(save_path) as TrackData
	if reloaded == null or not TrackValidator.validate(reloaded).ok:
		_fail("La pista guardada no cargó correctamente")
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("OK: validación y guardado/carga de Resource")
	quit(0)

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
