class_name PreviewCar
extends Node3D

var route := PackedVector2Array()
var segment := 0
var distance_on_segment := 0.0
var speed := 2.2

func _ready() -> void:
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.34, 0.22, 0.52)
	body.mesh = box
	body.position.y = 0.18
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("ff667d")
	body.material_override = material
	add_child(body)
	var nose := MeshInstance3D.new()
	var nose_box := BoxMesh.new()
	nose_box.size = Vector3(0.18, 0.07, 0.1)
	nose.mesh = nose_box
	nose.position = Vector3(0.0, 0.2, -0.27)
	add_child(nose)
	visible = false

func follow(points: PackedVector2Array) -> void:
	route = points
	segment = 0
	distance_on_segment = 0.0
	visible = route.size() >= 2
	if visible:
		_update_pose()

func _process(delta: float) -> void:
	if not visible:
		return
	var remaining := speed * delta
	while remaining > 0.0 and segment < route.size() - 1:
		var length := route[segment].distance_to(route[segment + 1])
		var step := minf(remaining, length - distance_on_segment)
		distance_on_segment += step
		remaining -= step
		if distance_on_segment >= length - 0.0001:
			segment += 1
			distance_on_segment = 0.0
	if segment >= route.size() - 1:
		segment = 0
		distance_on_segment = 0.0
	_update_pose()

func _update_pose() -> void:
	var a := route[segment]
	var b := route[mini(segment + 1, route.size() - 1)]
	var length := a.distance_to(b)
	var point := a.lerp(b, distance_on_segment / length if length > 0.0 else 0.0)
	position = Vector3(point.x, 0.0, point.y)
	var direction := (b - a).normalized()
	rotation.y = atan2(-direction.x, -direction.y)
