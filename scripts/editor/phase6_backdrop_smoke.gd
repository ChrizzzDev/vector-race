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
		if point.y >= -3.0:
			_fail("Una montaña puede tapar la cuadrícula")
			return
	var atmosphere := backdrop.get_child(0) as WorldEnvironment
	if atmosphere == null or not atmosphere.environment.fog_enabled or atmosphere.environment.sky == null:
		_fail("Faltan cielo degradado o niebla")
		return
	if atmosphere.environment.fog_density > 0.008:
		_fail("La niebla oculta el relieve")
		return
	var sides := [Vector2(-9.0, 4.5), Vector2(21.0, 4.5), Vector2(6.0, -9.0), Vector2(6.0, 18.0)]
	for point in sides:
		if float(backdrop.call("_height_at", point.x, point.y)) < -9.0:
			_fail("Falta cordillera visible en uno de los cuatro lados")
			return
	if backdrop.cloud_root.get_child_count() != 12:
		_fail("Faltan nubes móviles")
		return
	print("OK: cordilleras en cuatro lados, ", backdrop.triangle_count, " triángulos, cielo y niebla")
	quit(0)

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
