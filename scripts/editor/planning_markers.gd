class_name PlanningMarkers
extends Node3D

var initial_marker: MeshInstance3D
var guess_marker: MeshInstance3D
var answer_marker: MeshInstance3D

func _ready() -> void:
	initial_marker = _make_marker(Color("67e5ff"))
	guess_marker = _make_marker(Color("ff68c7"))
	answer_marker = _make_marker(Color("a4f27a"))
	visible = false

func _make_marker(color: Color) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	marker.mesh = sphere
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	marker.material_override = material
	add_child(marker)
	marker.visible = false
	return marker

func show_initial(point: Vector2) -> void:
	visible = true
	initial_marker.position = Vector3(point.x, 0.17, point.y)
	initial_marker.visible = true
	guess_marker.visible = false
	answer_marker.visible = false

func reveal(guess: Vector2, answer: Vector2) -> void:
	guess_marker.position = Vector3(guess.x, 0.17, guess.y)
	answer_marker.position = Vector3(answer.x, 0.17, answer.y)
	for marker in [guess_marker, answer_marker]:
		marker.visible = true
		marker.scale = Vector3.ONE * 0.2
		create_tween().tween_property(marker, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func clear() -> void:
	visible = false
