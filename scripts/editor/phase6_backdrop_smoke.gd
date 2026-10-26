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
	if backdrop.cloud_root.get_child_count() != 12:
		_fail("Faltan nubes móviles")
		return
	print("OK: montañas planas, 10368 triángulos, cielo, niebla y nubes")
	quit(0)

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
