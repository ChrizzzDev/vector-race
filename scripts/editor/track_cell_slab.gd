class_name TrackCellSlab
extends Node3D

# Una celda de plataforma, compartida por la pista y la decoración.
func setup(cell: Vector2i, roadside: bool) -> void:
	position = Vector3(float(cell.x) + 0.5, 0.0, float(cell.y) + 0.5)
	var edge := MeshInstance3D.new()
	var edge_mesh := BoxMesh.new()
	edge_mesh.size = Vector3(1.0, 0.28, 1.0)
	edge.mesh = edge_mesh
	edge.position.y = -0.155
	var edge_material := StandardMaterial3D.new()
	edge_material.albedo_color = Color("3d5262") if roadside else Color("38534f")
	edge.material_override = edge_material
	add_child(edge)
	var surface := MeshInstance3D.new()
	var surface_mesh := BoxMesh.new()
	surface_mesh.size = Vector3(0.96, 0.025, 0.96)
	surface.mesh = surface_mesh
	surface.position.y = -0.025
	var surface_material := StandardMaterial3D.new()
	surface_material.albedo_color = Color("202c39") if roadside else Color("20372f")
	surface.material_override = surface_material
	add_child(surface)
