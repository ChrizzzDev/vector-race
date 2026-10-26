class_name SurfaceZoneView
extends Node3D

var visual: Node3D
var zone: SurfaceZoneData
var arrow: MeshInstance3D

func setup(data: SurfaceZoneData, host: TrackPieceData, ghost := false) -> void:
	zone = data
	var point := data.anchor(host)
	position = Vector3(point.x, 0.0, point.y)
	rotation.y = -atan2(data.direction().x, -data.direction().y) if data.kind == SurfaceZoneData.Kind.BOOST else 0.0
	if visual != null:
		visual.queue_free()
	visual = Node3D.new()
	add_child(visual)
	var diameter := data.radius * 1.8
	match data.kind:
		SurfaceZoneData.Kind.BOOST:
			_build_pad(diameter, ghost)
		SurfaceZoneData.Kind.OIL:
			_build_oil(diameter, ghost)
		SurfaceZoneData.Kind.SAND:
			_build_sand(diameter, ghost)

func _build_pad(diameter: float, ghost: bool) -> void:
	_add_box(Vector3(0, 0.052, 0), Vector3(diameter, 0.016, diameter), UITheme.CYAN.darkened(0.62), ghost)
	_add_box(Vector3(0, 0.063, -diameter * 0.12), Vector3(diameter * 0.13, 0.012, diameter * 0.48), UITheme.CYAN, ghost, true)
	arrow = _add_box(Vector3(0, 0.064, -diameter * 0.34), Vector3(diameter * 0.48, 0.012, diameter * 0.16), UITheme.CYAN, ghost, true)
	if not ghost:
		var pulse := create_tween().set_loops()
		pulse.tween_property(arrow, "position:z", -diameter * 0.43, 0.32).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(arrow, "position:z", -diameter * 0.25, 0.32).set_trans(Tween.TRANS_SINE)

func _build_oil(diameter: float, ghost: bool) -> void:
	_add_disc(Vector3(-diameter * 0.13, 0.054, 0.02), diameter * 0.43, UITheme.MAGENTA.darkened(0.55), ghost)
	_add_disc(Vector3(diameter * 0.17, 0.056, -0.05), diameter * 0.32, UITheme.MAGENTA.darkened(0.62), ghost)
	_add_disc(Vector3(-diameter * 0.10, 0.061, -0.07), diameter * 0.16, UITheme.INK, ghost, true)

func _build_sand(diameter: float, ghost: bool) -> void:
	_add_box(Vector3(0, 0.052, 0), Vector3(diameter, 0.014, diameter), UITheme.GOLD.darkened(0.40), ghost)
	for x in range(5):
		for z in range(5):
			var offset := Vector3((float(x) - 2.0) * diameter * 0.16, 0.064, (float(z) - 2.0) * diameter * 0.16)
			_add_box(offset, Vector3(0.024, 0.007, 0.024), UITheme.GOLD.lightened(0.22) if (x + z) % 2 == 0 else UITheme.GOLD.darkened(0.12), ghost)

func _add_box(at: Vector3, dimensions: Vector3, color: Color, ghost: bool, emissive := false) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_node.mesh = mesh
	mesh_node.position = at
	mesh_node.material_override = _material(color, ghost, emissive)
	visual.add_child(mesh_node)
	return mesh_node

func _add_disc(at: Vector3, radius: float, color: Color, ghost: bool, emissive := false) -> void:
	var mesh_node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.008
	mesh.radial_segments = 20
	mesh_node.mesh = mesh
	mesh_node.position = at
	mesh_node.material_override = _material(color, ghost, emissive)
	visual.add_child(mesh_node)

func _material(color: Color, ghost: bool, emissive: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.08 if zone.kind == SurfaceZoneData.Kind.OIL else 0.7
	material.metallic = 0.65 if zone.kind == SurfaceZoneData.Kind.OIL else 0.0
	if ghost:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color.a = 0.48
	if emissive:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.1
	return material

func land() -> void:
	visual.position.y = 0.8
	visual.scale = Vector3(0.82, 1.15, 0.82)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(visual, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
