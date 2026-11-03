extends SceneTree

func _initialize() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	var editor := scene.instantiate()
	root.add_child(editor)
	call_deferred("_check", editor)

func _check(editor: Node) -> void:
	var backdrop := editor.get("backdrop") as MountainBackdrop
	var terrain := backdrop.get_node("Montañas") as MeshInstance3D
	var vertices := terrain.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	if vertices.size() / 3 != backdrop.triangle_count or backdrop.triangle_count > 20000:
		_fail("El terreno no cumple el presupuesto de triángulos")
		return
	for point in vertices:
		if point.x >= backdrop.platform_origin.x and point.x <= backdrop.platform_origin.x + backdrop.platform_width and point.z >= backdrop.platform_origin.y and point.z <= backdrop.platform_origin.y + backdrop.platform_height and point.y > -3.9:
			_fail("Una montaña puede tapar la cuadrícula")
			return
	var atmosphere := backdrop.get_child(0) as WorldEnvironment
	if atmosphere == null or not atmosphere.environment.fog_enabled or atmosphere.environment.sky == null:
		_fail("Faltan cielo degradado o niebla")
		return
	if atmosphere.environment.fog_density > 0.008:
		_fail("La niebla oculta el relieve")
		return
	var left_peak := float(backdrop.call("_height_at", -7.0, 3.0))
	var back_peak := float(backdrop.call("_height_at", 3.0, -7.0))
	var front_height := float(backdrop.call("_height_at", 14.0, 3.0))
	if left_peak < 3.0 or back_peak < 3.0 or front_height > -3.9:
		_fail("Las crestas deben crecer detrás y dejar libre el frente")
		return
	if backdrop.panorama_root == null or backdrop.panorama_root.get_child_count() != 2:
		_fail("Faltan cordilleras en el encuadre de la cámara")
		return
	var camera := editor.get("camera") as Camera3D
	var ridge := backdrop.panorama_root.get_child(0) as MeshInstance3D
	var ridge_vertices := ridge.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var ridge_screen := camera.unproject_position(ridge.to_global(ridge_vertices[48]))
	var screen_size := camera.get_viewport().get_visible_rect().size
	if ridge_screen.x < 0.0 or ridge_screen.x > screen_size.x or ridge_screen.y < 0.0 or ridge_screen.y > screen_size.y:
		_fail("La cordillera queda fuera del encuadre normal")
		return
	var track_depth := camera.to_local(Vector3(3.5, 0.0, 3.0)).z
	if camera.to_local(ridge.to_global(ridge_vertices[48])).z >= track_depth:
		_fail("La cordillera puede tapar la pista")
		return
	if backdrop.cloud_root.get_child_count() != 12:
		_fail("Faltan nubes móviles")
		return
	print("OK: cordilleras detrás y a los lados, ", backdrop.triangle_count, " triángulos, cielo y niebla")
	quit(0)

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
