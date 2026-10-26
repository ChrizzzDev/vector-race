class_name WorldVectorArrows
extends Node3D

const VELOCITY_SCALE := 0.32
const ACCELERATION_SCALE := 0.24

var velocity_mesh := ImmediateMesh.new()
var acceleration_mesh := ImmediateMesh.new()

func _ready() -> void:
	_add_arrow(velocity_mesh, UITheme.CYAN)
	_add_arrow(acceleration_mesh, UITheme.MAGENTA)
	visible = false

func show_state(state: CarPhysics) -> void:
	_draw_arrow(velocity_mesh, state.position, state.velocity * VELOCITY_SCALE, 0.58)
	_draw_arrow(acceleration_mesh, state.position, state.acceleration * ACCELERATION_SCALE, 0.64)

func _add_arrow(mesh: ImmediateMesh, color: Color) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true
	material.albedo_color = color
	instance.material_override = material
	add_child(instance)

func _draw_arrow(mesh: ImmediateMesh, start: Vector2, vector: Vector2, height: float) -> void:
	mesh.clear_surfaces()
	var length := vector.length()
	if length < 0.04:
		return
	var direction := vector / length
	var normal := Vector2(-direction.y, direction.x)
	var head_length := minf(0.20, length * 0.36)
	var shaft_end := start + direction * (length - head_length)
	var tip := start + vector
	var half_width := 0.022
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_vertex(mesh, start + normal * half_width, height)
	_vertex(mesh, start - normal * half_width, height)
	_vertex(mesh, shaft_end - normal * half_width, height)
	_vertex(mesh, start + normal * half_width, height)
	_vertex(mesh, shaft_end - normal * half_width, height)
	_vertex(mesh, shaft_end + normal * half_width, height)
	_vertex(mesh, shaft_end + normal * 0.11, height)
	_vertex(mesh, shaft_end - normal * 0.11, height)
	_vertex(mesh, tip, height)
	mesh.surface_end()

func _vertex(mesh: ImmediateMesh, point: Vector2, height: float) -> void:
	mesh.surface_add_vertex(Vector3(point.x, height, point.y))
