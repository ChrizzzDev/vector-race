extends SceneTree

func _initialize() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	var editor := scene.instantiate()
	root.add_child(editor)
	call_deferred("_check", editor)

func _check(editor: Node) -> void:
	var backdrop := editor.get("backdrop") as MountainBackdrop
	var terrain := backdrop.get_node("Montañas") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var vertices := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var colors := arrays[Mesh.ARRAY_COLOR] as PackedColorArray
	if vertices.size() / 3 != backdrop.triangle_count or backdrop.triangle_count > 20000:
		_fail("El terreno no cumple el presupuesto de triángulos")
		return
	for point in vertices:
		if point.y > MountainBackdrop.PEAK_LIMIT + 0.001:
			_fail("Una montaña supera el nivel máximo bajo la pista")
			return
		if point.x >= backdrop.platform_origin.x and point.x <= backdrop.platform_origin.x + backdrop.platform_width and point.z >= backdrop.platform_origin.y and point.z <= backdrop.platform_origin.y + backdrop.platform_height and point.y > -3.9:
			_fail("Una montaña puede tapar la cuadrícula")
			return
	for color in colors:
		if color.r < 0.30 or color.g < 0.40 or color.b < 0.50:
			_fail("Una ladera vuelve a ser casi negra")
			return
	if (terrain.material_override as StandardMaterial3D).shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
		_fail("La iluminación vuelve a crear arcos oscuros")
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
	if left_peak < -5.0 or back_peak < -5.0 or front_height > -5.9:
		_fail("Las crestas deben crecer detrás y dejar libre el frente")
		return
	var camera := editor.get("camera") as Camera3D
	if camera.get_node_or_null("Cordilleras de fondo") != null:
		_fail("Sigue habiendo montañas pegadas a la cámara")
		return
	if backdrop.cloud_root.get_child_count() != 12:
		_fail("Faltan nubes móviles")
		return
	print("OK: cordilleras detrás y a los lados, ", backdrop.triangle_count, " triángulos, cielo y niebla")
	quit(0)

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
