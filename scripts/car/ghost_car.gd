class_name GhostCar
extends Node3D

var positions := PackedVector2Array()
var headings := PackedFloat32Array()
var frame := 0

func _ready() -> void:
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.38, 0.22, 0.56)
	body.mesh = box
	body.position.y = 0.21
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.67, 0.88, 1.0, 0.35)
	body.material_override = material
	add_child(body)
	visible = false

func replay(recorded_positions: PackedVector2Array, recorded_headings: PackedFloat32Array) -> void:
	positions = recorded_positions.duplicate()
	headings = recorded_headings.duplicate()
	frame = 0
	visible = positions.size() > 1 and positions.size() == headings.size()
	if visible:
		_show_frame()

func advance() -> void:
	if not visible:
		return
	frame += 1
	if frame >= positions.size():
		visible = false
		return
	_show_frame()

func stop() -> void:
	visible = false

func _show_frame() -> void:
	var point := positions[frame]
	position = Vector3(point.x, 0.0, point.y)
	rotation.y = -headings[frame]
